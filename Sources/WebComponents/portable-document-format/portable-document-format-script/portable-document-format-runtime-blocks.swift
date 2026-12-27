/// Blocks to rows: every kind of content is measured here, before anything has
/// a place on a page.
///
/// A row is the smallest thing a page break can fall between:
///   height        what it occupies
///   before/after  space around it; `before` is dropped at the top of a page
///   keep          glue to the next row: WHOLE yields when the block does not
///                 fit a page, BOUND (a heading and its text, the last two
///                 lines of a paragraph) only when nothing else is possible
///   frame         the panel it stands in, drawn once per page it reaches
///   repeat        rows set again when this row opens a page (a table's head)
///   discardable   meaningless at the edge of a page (a rule, a spacer)
///   draw          (page, top)
enum PortableDocumentFormatRuntimeBlocks {
    static let source = #"""
        const LOOSE = 0;
        const WHOLE = 1;
        const BOUND = 2;

        class Composer {
            constructor(theme, style, document) {
                this.theme = theme;
                this.style = style;
                this.document = document;
                this.x = theme.margin;
                this.width = theme.page.width - theme.margin * 2;
            }

            get accent() {
                return colorComponents(this.style.accent)
                    ? this.style.accent
                    : clamp(numberOr(this.style.textGray, 0) + 0.18, 0.18, 0.32);
            }

            measure(value, options = {}) {
                return measureText(
                    value,
                    options.size || this.theme.bodySize,
                    options.width ?? this.width,
                    {
                        color: this.style.textGray,
                        lineHeight: this.theme.lineHeight,
                        ...options
                    }
                );
            }

            textRows(measurement, { x = this.x, before = 0, after = 0, keep = LOOSE, next = keep } = {}) {
                const last = measurement.lines.length - 1;

                return measurement.lines.map((line, index) => ({
                    height: measurement.lineHeight,
                    before: index === 0 ? before : 0,
                    after: index === last ? after : 0,
                    keep: index === last
                        ? next
                        : index === 0 || index === last - 1 ? BOUND : keep,
                    draw: (page, top) => drawTextLine(page, x, top, measurement, index)
                }));
            }

            ruleRow({ before = 0, after = 0, width = 0.55, discardable = false }) {
                return {
                    height: width,
                    before,
                    after,
                    keep: LOOSE,
                    discardable,
                    draw: (page, top) => {
                        const y = top + width / 2;

                        page.line(this.x, y, this.x + this.width, y, {
                            color: this.style.ruleGray,
                            width
                        });
                    }
                };
            }

            // Title, with the kicker and lead of a sheet around it.
            opening({ kicker, title, lead }) {
                const rows = [];

                if (!textIsEmpty(kicker)) {
                    rows.push(...this.textRows(
                        this.measure(kicker, {
                            size: this.theme.smallSize,
                            lineHeight: this.theme.smallSize * 1.35,
                            bold: true,
                            color: this.style.mutedGray
                        }),
                        { keep: BOUND, after: 6 }
                    ));
                }

                rows.push(...this.textRows(
                    this.measure(title, {
                        size: this.theme.titleSize,
                        lineHeight: this.theme.titleSize * 1.28,
                        bold: true,
                        balance: true
                    }),
                    { keep: BOUND }
                ));

                if (!textIsEmpty(lead)) {
                    rows.push(...this.textRows(
                        this.measure(lead, {
                            size: this.theme.subtitleSize,
                            color: this.style.mutedGray
                        }),
                        { before: 6, keep: BOUND }
                    ));
                }

                rows.push(this.ruleRow({ before: 10, after: 18, width: 0.7 }));

                return rows;
            }

            block(block) {
                switch (block?.kind) {
                case "heading":
                    return this.heading(block);
                case "paragraph":
                    return this.paragraph(block);
                case "list":
                    return this.list(block);
                case "checklist":
                    return this.checklist(block);
                case "callout":
                    return this.callout(block);
                case "facts":
                    return this.facts(block);
                case "meters":
                    return this.meters(block);
                case "table":
                    return this.table(block);
                case "image":
                    return this.image(block);
                case "rule":
                    return [this.ruleRow({ before: 5, after: 15, discardable: true })];
                case "spacer":
                    return [{
                        height: Math.max(numberOr(block.amount, 10), 0),
                        keep: LOOSE,
                        discardable: true,
                        draw: () => {}
                    }];
                case "page_break":
                    return [{ breaksPage: true }];
                default:
                    console.warn("[PortableDocumentFormatRuntime] unknown block:", block?.kind);
                    return [];
                }
            }

            heading(block) {
                const level = numberOr(block.level, 2);
                const size = level <= 1
                    ? this.theme.headingSize + 1.5
                    : level === 2
                        ? this.theme.headingSize
                        : Math.max(this.theme.headingSize - 1.5, this.theme.bodySize);

                return this.textRows(
                    this.measure(block.text, {
                        size,
                        lineHeight: size * 1.25,
                        bold: true,
                        balance: true,
                        align: block.align
                    }),
                    {
                        before: level <= 2 ? 9 : 6,
                        after: level <= 1 ? 8 : level === 2 ? 6 : 3,
                        keep: BOUND
                    }
                );
            }

            paragraph(block) {
                return this.textRows(
                    this.measure(block.text, { align: block.align }),
                    { after: 4 }
                );
            }

            // Items beside a marker column; `marker` draws on the first line.
            markedRows(items, indent, marker) {
                const filled = items.filter(item => !textIsEmpty(item));

                return filled.flatMap((item, index) => {
                    const measurement = this.measure(item, {
                        width: this.width - indent
                    });
                    const rows = this.textRows(measurement, {
                        x: this.x + indent,
                        after: index === filled.length - 1 ? 6 : 3
                    });
                    const drawText = rows[0].draw;

                    rows[0].draw = (page, top) => {
                        marker(page, top, index, top + baselineIn(measurement.lineHeight, measurement.size));
                        drawText(page, top);
                    };

                    return rows;
                });
            }

            list(block) {
                const items = block.items || [];

                if (!block.ordered) {
                    const radius = 1.3;

                    return this.markedRows(items, 12, (page, top, index, baseline) => {
                        page.box(
                            this.x + 2,
                            baseline - this.theme.bodySize * capHeight / 2 - radius,
                            radius * 2,
                            radius * 2,
                            { radius, fill: this.style.textGray }
                        );
                    });
                }

                const column = this.measure(String(items.length) + ".").lines[0].width
                    * this.theme.bodySize / 1000;

                return this.markedRows(items, column + 6, (page, top, index) => {
                    drawTextLine(
                        page,
                        this.x,
                        top,
                        this.measure(String(index + 1) + ".", { width: column, align: "right" }),
                        0
                    );
                });
            }

            checklist(block) {
                const size = 7;

                return this.markedRows(block.items || [], 15, (page, top, index, baseline) => {
                    page.box(
                        this.x + 0.5,
                        baseline - this.theme.bodySize * capHeight / 2 - size / 2,
                        size,
                        size,
                        { radius: 1.6, stroke: this.style.borderGray, lineWidth: 0.7 }
                    );
                });
            }

            panel(fill, decorate = () => {}) {
                return {
                    before: 4,
                    paddingTop: 13,
                    paddingBottom: 13,
                    after: 10,
                    draw: (page, top, height) => {
                        page.box(this.x, top, this.width, height, {
                            radius: numberOr(this.style.cornerRadius, 0),
                            fill,
                            stroke: this.style.borderGray,
                            lineWidth: 0.75
                        });
                        decorate(page, top, height);
                    }
                };
            }

            framed(frame, rows) {
                return rows.map((row, index) => ({
                    ...row,
                    frame,
                    keep: index === rows.length - 1 ? LOOSE : Math.max(row.keep, WHOLE)
                }));
            }

            callout(block) {
                const x = this.x + 22;
                const width = this.width - 40;
                const rows = [];

                if (!textIsEmpty(block.title)) {
                    rows.push(...this.textRows(
                        this.measure(block.title, { width, bold: true }),
                        { x, keep: BOUND, after: textIsEmpty(block.text) ? 0 : 4 }
                    ));
                }

                if (!textIsEmpty(block.text)) {
                    rows.push(...this.textRows(
                        this.measure(block.text, { width }),
                        { x }
                    ));
                }

                return this.framed(
                    this.panel(this.style.calloutGray, (page, top, height) => {
                        page.box(this.x + 9, top + 11, 2.4, height - 22, {
                            radius: 1.2,
                            fill: this.accent
                        });
                    }),
                    rows
                );
            }

            // A titled panel of lines to write on.
            field(field) {
                const inset = 12;
                const lineGap = Math.max(numberOr(field.lineGap, 16), 4);
                const rows = this.textRows(
                    this.measure(field.title, { width: this.width - inset * 2, bold: true }),
                    { x: this.x + inset, keep: BOUND, after: 5 }
                );

                for (let line = 0; line < Math.max(numberOr(field.lines, 3), 1); line += 1) {
                    rows.push({
                        height: lineGap,
                        keep: WHOLE,
                        draw: (page, top) => {
                            const y = top + lineGap - 0.25;

                            page.line(this.x + inset, y, this.x + this.width - inset, y, {
                                color: 0.74,
                                width: 0.45
                            });
                        }
                    });
                }

                return this.framed(this.panel(this.style.softGray), rows);
            }

            // Table rows, one per text line, so that a cell taller than a page
            // still breaks. `cells` holds a text and its options per column.
            gridRows(cells, columns, { paddingTop, paddingBottom, rule = null, keep = WHOLE, next = LOOSE }) {
                const measured = cells.map((cell, index) => this.measure(cell.text, {
                    width: columns[index].width,
                    align: columns[index].align,
                    ...cell.options
                }));
                const count = Math.max(1, ...measured.map(cell => cell.lines.length));
                const lineHeight = Math.max(...measured.map(cell => cell.lineHeight));

                return Array.from({ length: count }, (_, line) => {
                    const above = line === 0 ? paddingTop : 0;
                    const below = line === count - 1 ? paddingBottom : 0;

                    return {
                        height: above + lineHeight + below,
                        keep: line === count - 1 ? next : keep,
                        draw: (page, top) => {
                            measured.forEach((cell, index) => {
                                if (line < cell.lines.length) {
                                    drawTextLine(page, columns[index].x, top + above, cell, line);
                                }
                            });

                            if (rule && line === count - 1) {
                                const y = top + above + lineHeight + below;

                                page.line(this.x, y, this.x + this.width, y, rule);
                            }
                        }
                    };
                });
            }

            // A column narrower than an even share keeps its text on one line;
            // the others get their longest word and divide what is left.
            sharedWidths(extents, available) {
                const sum = (list, key) => list.reduce((total, extent) => total + extent[key], 0);
                const natural = sum(extents, "natural");
                const minimum = sum(extents, "minimum");

                if (natural <= available) {
                    return extents.map(extent => available * extent.natural / natural);
                }

                if (minimum >= available) {
                    return extents.map(extent => available * extent.minimum / minimum);
                }

                let wide = extents;
                let left = available;

                for (;;) {
                    const share = left / wide.length;
                    const rest = wide.filter(extent => extent.natural > share);
                    const remaining = available - sum(extents.filter(extent => !rest.includes(extent)), "natural");

                    if (rest.length === wide.length || sum(rest, "minimum") > remaining) {
                        break;
                    }

                    wide = rest;
                    left = remaining;
                }

                const spare = left - sum(wide, "minimum");
                const wanted = sum(wide, "natural") - sum(wide, "minimum");

                return extents.map(extent => wide.includes(extent)
                    ? extent.minimum + spare * (extent.natural - extent.minimum) / wanted
                    : extent.natural);
            }

            // Column widths from the given proportions, or from the text.
            columnsFor(columns, rows, gutter = 14) {
                const available = this.width - gutter * (columns.length - 1);
                const weights = columns.map(column => numberOr(column.width, 0));
                let widths;

                if (weights.every(weight => weight > 0)) {
                    const total = weights.reduce((sum, weight) => sum + weight, 0);

                    widths = weights.map(weight => available * weight / total);
                } else {
                    const extents = columns.map((column, index) => {
                        const cells = [
                            textExtent(column.title, this.theme.smallSize, { bold: true }),
                            ...rows.map(row => textExtent(row[index], this.theme.bodySize))
                        ];

                        return {
                            minimum: Math.max(...cells.map(cell => cell.minimum)),
                            natural: Math.max(1, ...cells.map(cell => cell.natural))
                        };
                    });

                    widths = this.sharedWidths(extents, available);
                }

                let x = this.x;

                return columns.map((column, index) => {
                    const placed = { x, width: widths[index], align: column.align };

                    x += widths[index] + gutter;

                    return placed;
                });
            }

            table(block) {
                const rows = (block.rows || []).filter(Array.isArray);
                const count = Math.max(
                    (block.columns || []).length,
                    ...rows.map(row => row.length)
                );

                if (count < 1) {
                    return [];
                }

                const definitions = Array.from(
                    { length: count },
                    (_, index) => (block.columns || [])[index] || {}
                );
                const columns = this.columnsFor(definitions, rows);
                const head = definitions.some(column => !textIsEmpty(column.title))
                    ? this.gridRows(
                        definitions.map(column => ({
                            text: column.title,
                            options: {
                                size: this.theme.smallSize,
                                lineHeight: this.theme.smallSize * 1.3,
                                bold: true,
                                color: this.style.mutedGray
                            }
                        })),
                        columns,
                        {
                            paddingTop: 2,
                            paddingBottom: 4,
                            rule: { color: this.style.borderGray, width: 0.8 },
                            keep: BOUND,
                            next: BOUND
                        }
                    )
                    : [];

                // A short table moves to the next page rather than splitting.
                const isShort = rows.length <= 6;
                const body = rows.flatMap((row, index) => this.gridRows(
                    definitions.map((_, index) => ({ text: row[index] })),
                    columns,
                    {
                        paddingTop: 4,
                        paddingBottom: 4,
                        rule: { color: this.style.ruleGray, width: 0.5 },
                        next: isShort && index < rows.length - 1 ? WHOLE : LOOSE
                    }
                ).map(line => ({ ...line, repeat: head })));

                return this.spaced([...head, ...body], 12);
            }

            // Labels and values in two aligned columns.
            facts(block) {
                const entries = block.entries || [];
                const natural = Math.max(
                    0,
                    ...entries.map(entry => textExtent(entry.label, this.theme.bodySize).natural)
                );
                const gutter = 16;
                const label = Math.min(natural, this.width * 0.4);
                const columns = [
                    { x: this.x, width: label },
                    { x: this.x + label + gutter, width: this.width - label - gutter }
                ];

                return this.spaced(
                    entries.flatMap(entry => this.gridRows(
                        [
                            { text: entry.label, options: { color: this.style.mutedGray } },
                            { text: entry.value }
                        ],
                        columns,
                        { paddingTop: 1, paddingBottom: 1 }
                    )),
                    8
                );
            }

            // Labelled bars, each a share of its maximum.
            meters(block) {
                const entries = block.entries || [];
                const extent = key => Math.max(
                    0,
                    ...entries.map(entry => textExtent(entry[key], this.theme.bodySize).natural)
                );
                const gutter = 14;
                const label = Math.min(extent("label"), this.width * 0.35);
                const value = Math.min(extent("value"), this.width * 0.3);
                const columns = [
                    { x: this.x, width: label },
                    { x: this.x + this.width - value, width: value, align: "right" }
                ];
                const barX = this.x + label + gutter;
                const barWidth = this.width - label - value - gutter * (value > 0 ? 2 : 1);
                const barHeight = 5;

                return this.spaced(
                    entries.flatMap(entry => {
                        const rows = this.gridRows(
                            [{ text: entry.label }, { text: entry.value }],
                            columns,
                            { paddingTop: 1.5, paddingBottom: 1.5 }
                        );
                        const share = clamp(
                            numberOr(entry.amount, 0) / Math.max(numberOr(entry.maximum, 100), 0.0001),
                            0,
                            1
                        );
                        const drawText = rows[0].draw;

                        rows[0].draw = (page, top) => {
                            const y = top + 1.5
                                + baselineIn(this.theme.lineHeight, this.theme.bodySize)
                                - (this.theme.bodySize * capHeight + barHeight) / 2;
                            const bar = { radius: barHeight / 2 };

                            page.box(barX, y, barWidth, barHeight, { ...bar, fill: this.style.ruleGray });

                            if (share > 0) {
                                page.box(barX, y, Math.max(barWidth * share, barHeight), barHeight, {
                                    ...bar,
                                    fill: this.accent
                                });
                            }

                            drawText(page, top);
                        };

                        return rows;
                    }),
                    8
                );
            }

            image(block) {
                const image = this.document.addImage(block.image);

                if (!image) {
                    console.warn("[PortableDocumentFormatRuntime] an image could not be read");
                    return [];
                }

                const caption = textIsEmpty(block.text)
                    ? null
                    : this.measure(block.text, {
                        size: this.theme.smallSize,
                        lineHeight: this.theme.smallSize * 1.35,
                        color: this.style.mutedGray,
                        align: block.align
                    });
                const captionHeight = caption
                    ? caption.lines.length * caption.lineHeight + 5
                    : 0;

                // CSS pixels are 3/4 point; never wider or taller than a page.
                const scale = Math.min(
                    numberOr(block.amount, image.width * 0.75) / image.width,
                    this.width / image.width,
                    Math.max(this.room - captionHeight, 1) / image.height
                );
                const width = image.width * scale;
                const height = image.height * scale;
                const slack = this.width - width;
                const x = this.x
                    + (block.align === "right" ? slack : block.align === "center" ? slack / 2 : 0);

                return this.spaced(
                    [
                        {
                            height,
                            after: caption ? 5 : 0,
                            keep: caption ? BOUND : LOOSE,
                            draw: (page, top) => page.image(image.name, x, top, width, height)
                        },
                        ...(caption ? this.textRows(caption) : [])
                    ],
                    10
                );
            }

            spaced(rows, after) {
                if (rows.length) {
                    rows[rows.length - 1].after = after;
                }

                return rows;
            }
        }
    """#
}
