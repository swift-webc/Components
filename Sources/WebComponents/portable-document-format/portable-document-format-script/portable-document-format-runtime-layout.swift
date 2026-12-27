/// Rows to pages: places every row first, then draws, so a page knows the
/// total and a panel knows its height on each page it reaches.
enum PortableDocumentFormatRuntimeLayout {
    static let source = #"""
        class Layout {
            constructor(payload) {
                this.payload = payload || {};
                this.chrome = this.payload.chrome || {};
                this.theme = resolvedTheme(this.payload);
                this.style = resolvedStyle(this.payload);
                this.document = new PDFDocument({
                    title: this.payload.title || "Document",
                    author: this.payload.author,
                    language: this.payload.language || "nl"
                });
                this.logo = this.document.addImage(this.chrome.logo);
                this.composer = new Composer(this.theme, this.style, this.document);
                this.composer.room = this.contentBottom() - this.contentTop();

                if (!(this.composer.width > 0 && this.composer.room > 0)) {
                    throw new Error("PortableDocumentFormat: the margins leave no room on the page");
                }
            }

            hasHeader() {
                return Boolean(this.logo || this.chrome.headerText);
            }

            headerRuleY() {
                return this.theme.margin + this.theme.headerHeight - 11;
            }

            contentTop() {
                return this.hasHeader()
                    ? this.headerRuleY() + Math.max(14, this.theme.gap * 2)
                    : this.theme.margin;
            }

            contentBottom() {
                return this.theme.page.height - this.theme.margin - this.theme.footerHeight;
            }

            rows() {
                const { payload, composer } = this;
                const { sheet } = payload;
                const blocks = (payload.blocks || []).flatMap(block => composer.block(block));
                const title = payload.title || "Document";

                if (!sheet) {
                    return [
                        ...composer.opening({ title, lead: payload.subtitle }),
                        ...blocks
                    ];
                }

                return [
                    ...composer.opening({
                        kicker: sheet.kicker,
                        title,
                        lead: [payload.subtitle, sheet.lead].filter(Boolean).join(". ")
                    }),
                    ...(sheet.fields || []).flatMap(field => composer.field(field)),
                    ...(blocks.length ? composer.block({ kind: "rule" }) : []),
                    ...blocks
                ];
            }

            paginate(rows) {
                const top = this.contentTop();
                const bottom = this.contentBottom();
                const fresh = { cursor: top, frame: null, empty: true };
                const pages = [[]];
                let state = fresh;

                // Where a row lands after `from`, and how far down it reaches.
                function step(from, row) {
                    let y = from.cursor;

                    if (from.frame && from.frame !== row.frame) {
                        y += from.frame.paddingBottom + from.frame.after;
                    }

                    if (!from.empty) {
                        y += row.before || 0;
                    }

                    if (row.frame && row.frame !== from.frame) {
                        y += (from.empty ? 0 : row.frame.before) + row.frame.paddingTop;
                    }

                    const end = y + row.height;

                    return {
                        top: y,
                        reach: end + (row.frame ? row.frame.paddingBottom : 0),
                        state: {
                            cursor: end + (row.after || 0),
                            frame: row.frame || null,
                            empty: false
                        }
                    };
                }

                function fits(from, group) {
                    let current = from;

                    return group.every(row => {
                        const next = step(current, row);

                        current = next.state;

                        return next.reach <= bottom + 0.01;
                    });
                }

                function commit(group) {
                    for (const row of group) {
                        const next = step(state, row);

                        pages[pages.length - 1].push({ row, top: next.top });
                        state = next.state;
                    }
                }

                function turn() {
                    const page = pages[pages.length - 1];

                    while (page.length && page[page.length - 1].row.discardable) {
                        page.pop();
                    }

                    pages.push([]);
                    state = fresh;
                }

                function place(group, strength) {
                    const [first] = group;

                    if (first.breaksPage) {
                        if (!state.empty) {
                            turn();
                        }

                        return;
                    }

                    if (first.discardable && (state.empty || !fits(state, group))) {
                        return;
                    }

                    if (fits(state, group)) {
                        commit(group);
                        return;
                    }

                    const opening = first.repeat || [];

                    if (fits(fresh, [...opening, ...group])) {
                        turn();
                        commit([...opening, ...group]);
                    } else if (group.length > 1) {
                        placeAll(group, strength + 1);
                    } else {
                        // Taller than a page by itself: it starts one.
                        if (!state.empty) {
                            turn();
                        }

                        commit(group);
                    }
                }

                // Rows glued at least this strongly move together; a group too
                // large for a page is taken apart at the next strength.
                function placeAll(all, strength) {
                    let group = [];

                    all.forEach((row, index) => {
                        const next = all[index + 1];

                        group.push(row);

                        if (!next || next.breaksPage || !((row.keep || LOOSE) >= strength)) {
                            place(group, strength);
                            group = [];
                        }
                    });
                }

                placeAll(rows, WHOLE);

                // A closing page break or rule leaves nothing behind.
                while (pages.length > 1 && !pages[pages.length - 1].length) {
                    pages.pop();
                }

                return pages;
            }

            drawFrames(page, placements) {
                let first = 0;

                while (first < placements.length) {
                    const { frame } = placements[first].row;
                    let last = first;

                    while (last + 1 < placements.length && placements[last + 1].row.frame === frame) {
                        last += 1;
                    }

                    if (frame) {
                        const top = placements[first].top - frame.paddingTop;
                        const end = placements[last].top + placements[last].row.height;

                        frame.draw(page, top, end + frame.paddingBottom - top);
                    }

                    first = last + 1;
                }
            }

            header(page) {
                const { margin, logoSize, smallSize } = this.theme;
                const textX = this.logo ? margin + logoSize + 10 : margin;
                const top = Math.max(18, margin - 7);
                const ruleY = this.headerRuleY();

                if (this.logo) {
                    page.image(this.logo.name, margin, top, logoSize, logoSize);
                }

                if (this.chrome.headerText) {
                    const text = truncateText(
                        this.chrome.headerText,
                        smallSize,
                        page.width - margin - textX,
                        { bold: true, color: this.style.mutedGray }
                    );

                    drawTextLine(page, textX, top + (logoSize - text.lineHeight) / 2, text, 0);
                }

                page.line(margin, ruleY, page.width - margin, ruleY, {
                    color: this.style.ruleGray,
                    width: 0.55
                });
            }

            footer(page, number, total) {
                const { margin, smallSize } = this.theme;
                const width = page.width - margin * 2;
                const ruleY = page.height - margin + 2;
                const top = ruleY + 8;
                const options = { color: this.style.footerGray };

                page.line(margin, ruleY, page.width - margin, ruleY, {
                    color: this.style.ruleGray,
                    width: 0.55
                });

                const counter = truncateText(
                    total > 1 ? number + " / " + total : String(number),
                    smallSize,
                    width,
                    { ...options, align: "right" }
                );

                drawTextLine(page, margin, top, counter, 0);

                const items = truncateText(
                    (this.chrome.footerItems || []).filter(Boolean).join(" \u00B7 "),
                    smallSize,
                    width - counter.lines[0].width * smallSize / 1000 - 16,
                    options
                );

                drawTextLine(page, margin, top, items, 0);
            }

            render() {
                const pages = this.paginate(this.rows());

                pages.forEach((placements, index) => {
                    const page = new PDFPage(this.theme.page.width, this.theme.page.height);

                    if (this.hasHeader()) {
                        this.header(page);
                    }

                    this.drawFrames(page, placements);

                    for (const { row, top } of placements) {
                        row.draw(page, top);
                    }

                    this.footer(page, index + 1, pages.length);
                    this.document.addPage(page);
                });

                return this.document.build();
            }
        }
    """#
}
