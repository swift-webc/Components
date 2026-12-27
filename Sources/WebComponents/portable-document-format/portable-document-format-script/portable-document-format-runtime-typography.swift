/// Measuring and breaking text. Widths are in 1/1000 em until a line is drawn.
///
/// A text is a string, or an array of strings and spans
/// (`{ text, bold, italic, color, link }`).
enum PortableDocumentFormatRuntimeTypography {
    static let source = #"""
        const capHeight = 0.718;
        const descent = 0.207;
        const hyphenWidth = 333;

        function textSpans(value, style) {
            return (Array.isArray(value) ? value : [value])
                .filter(part => part !== null && part !== undefined)
                .map(part => {
                    const span = typeof part === "object"
                        ? compactObject(part)
                        : { text: part };

                    return {
                        text: String(span.text ?? ""),
                        style: {
                            bold: Boolean(span.bold ?? style.bold),
                            italic: Boolean(span.italic ?? style.italic),
                            color: span.color ?? style.color ?? 0,
                            link: safeLink(span.link)
                        }
                    };
                });
        }

        function safeLink(value) {
            const link = String(value ?? "").trim();

            return /^(https?:|mailto:|tel:)[\x21-\x7E]+$/i.test(link)
                ? link
                : null;
        }

        function textIsEmpty(value) {
            return !textSpans(value, {}).some(span => span.text.trim());
        }

        // Glyphs and the places between them: "space", "newline", "soft" (a
        // soft hyphen) and "zero" (a break without a mark).
        function textItems(value, style = {}) {
            const items = [];

            for (const span of textSpans(value, style)) {
                const text = span.text
                    .normalize("NFC")
                    .replace(/\r\n?|\u2028|\u2029/g, "\n");

                for (const character of text) {
                    const previous = items[items.length - 1]?.type;

                    if (character === "\n") {
                        items.push({ type: "newline", width: 0 });
                    } else if (character === "\u00AD") {
                        items.push({ type: "soft", width: 0, style: span.style });
                    } else if (character === "\u200B") {
                        items.push({ type: "zero", width: 0 });
                    } else if (/[^\S\u00A0\u202F\u2007]/.test(character)) {
                        if (items[items.length - 1]?.character === "\u20AC") {
                            // An amount stays with its currency.
                            items.push(...glyphsFor("\u00A0", span.style));
                        } else if (previous !== "space") {
                            items.push({
                                ...glyphsFor(" ", span.style)[0],
                                type: "space"
                            });
                        }
                    } else {
                        items.push(...glyphsFor(character, span.style));
                    }
                }
            }

            while (items.length && ["newline", "space"].includes(items[items.length - 1].type)) {
                items.pop();
            }

            return items;
        }

        function isLetter(item) {
            return item?.type === "glyph" && /\p{L}/u.test(item.character);
        }

        // Compounds break after their hyphen or slash ("hond-hond",
        // "context/prikkel"); "e-mail", "9/9" and "https://" stay whole.
        function breaksAfter(items, index) {
            const character = items[index].character;

            if (!isLetter(items[index - 1]) || !isLetter(items[index + 1])) {
                return false;
            }

            return character === "/"
                || (character === "-" && isLetter(items[index - 2]));
        }

        function textLine(items, hyphenated, forced) {
            let end = items.length;

            while (end > 0 && items[end - 1].type !== "glyph") {
                end -= 1;
            }

            const content = items
                .slice(0, end)
                .filter(item => item.type === "glyph" || item.type === "space");

            if (hyphenated && content.length) {
                content.push(...glyphsFor("-", content[content.length - 1].style));
            }

            return {
                items: content,
                width: content.reduce((sum, item) => sum + item.width, 0),
                forced
            };
        }

        function breakLines(items, limit) {
            const lines = [];
            let start = 0;
            let index = 0;
            let used = 0;
            let candidate = null;

            function close(end, next, hyphenated = false, forced = false) {
                lines.push(textLine(items.slice(start, end), hyphenated, forced));
                start = next;
                index = next;
                used = 0;
                candidate = null;
            }

            // A word wider than the line: hyphenated when it is a word, with
            // at least three letters carried over; cut plainly otherwise.
            function force() {
                if (isLetter(items[index - 1]) && isLetter(items[index])) {
                    let wordEnd = index;

                    while (isLetter(items[wordEnd])) {
                        wordEnd += 1;
                    }

                    let cut = index;
                    let width = used;

                    while (cut > start + 1 && (width + hyphenWidth > limit || wordEnd - cut < 3)) {
                        cut -= 1;
                        width -= items[cut].width;
                    }

                    if (cut > start + 1 && isLetter(items[cut - 1])) {
                        close(cut, cut, true, true);
                        return;
                    }
                }

                close(index, index, false, true);
            }

            while (index < items.length) {
                const item = items[index];

                if (item.type === "newline") {
                    close(index, index + 1);
                } else if (item.type !== "glyph" && index === start) {
                    start += 1;
                    index += 1;
                } else if (item.type === "soft") {
                    if (used + hyphenWidth <= limit) {
                        candidate = { end: index, next: index + 1, hyphenated: true };
                    }

                    index += 1;
                } else if (item.type !== "glyph") {
                    candidate = { end: index, next: index + 1, hyphenated: false };
                    used += item.width;
                    index += 1;
                } else if (used + item.width > limit && index > start) {
                    if (candidate) {
                        close(candidate.end, candidate.next, candidate.hyphenated);
                    } else {
                        force();
                    }
                } else {
                    used += item.width;

                    if (breaksAfter(items, index)) {
                        candidate = { end: index + 1, next: index + 1, hyphenated: false };
                    }

                    index += 1;
                }
            }

            if (start < items.length) {
                lines.push(textLine(items.slice(start), false, false));
            }

            return lines;
        }

        // The narrowest setting with the same number of lines, so that a title
        // does not leave one word on its last line.
        function balancedLines(items, limit) {
            let best = breakLines(items, limit);

            if (best.length < 2 || best.some(line => line.forced)) {
                return best;
            }

            let low = limit / 2;
            let high = limit;

            for (let step = 0; step < 10; step += 1) {
                const middle = (low + high) / 2;
                const lines = breakLines(items, middle);

                if (lines.length === best.length && !lines.some(line => line.forced)) {
                    best = lines;
                    high = middle;
                } else {
                    low = middle;
                }
            }

            return best;
        }

        // The widths a table column needs: its longest word, its longest line.
        function textExtent(value, size, style = {}) {
            const items = textItems(value, style);
            let word = 0;
            let line = 0;
            let widestWord = 0;
            let widestLine = 0;

            items.forEach((item, index) => {
                if (item.type === "newline") {
                    line = 0;
                } else {
                    line += item.width;
                }

                word = item.type === "glyph" ? word + item.width : 0;
                widestWord = Math.max(widestWord, word);
                widestLine = Math.max(widestLine, line);

                if (item.type === "glyph" && breaksAfter(items, index)) {
                    word = 0;
                }
            });

            return {
                minimum: widestWord * size / 1000,
                natural: widestLine * size / 1000
            };
        }

        function measureText(value, size, width, options = {}) {
            const items = textItems(value, options);

            // The tolerance absorbs rounding where a column was sized to fit
            // its text exactly.
            const limit = Math.max(width, 0) * 1000 / size + 0.01;

            return {
                lines: options.balance
                    ? balancedLines(items, limit)
                    : breakLines(items, limit),
                size,
                width,
                align: options.align || "left",
                lineHeight: Math.max(
                    size * 1.2,
                    numberOr(options.lineHeight, 0)
                )
            };
        }

        // One line that fits, ending in an ellipsis when it was cut.
        function truncateText(value, size, width, options = {}) {
            const items = textItems(value, options)
                .filter(item => item.type === "glyph" || item.type === "space");
            const limit = width * 1000 / size + 0.01;
            let line = textLine(items, false, false);

            while (line.width > limit && items.length) {
                items.pop();

                const kept = textLine(items, false, false).items;

                line = textLine(
                    [...kept, ...glyphsFor("\u2026", options)],
                    false,
                    false
                );
            }

            return {
                lines: [line],
                size,
                width,
                align: options.align || "left",
                lineHeight: size * 1.2
            };
        }

        // Capitals and descenders sit centered in the line's height, so equal
        // padding looks equal.
        function baselineIn(lineHeight, size) {
            return (lineHeight - (capHeight + descent) * size) / 2 + capHeight * size;
        }

        function drawTextLine(page, x, top, measurement, index) {
            const line = measurement.lines[index];
            const { size, width, align, lineHeight } = measurement;
            const scale = size / 1000;
            const baseline = top + baselineIn(lineHeight, size);
            const slack = width - line.width * scale;
            let cursor = x + (align === "right" ? slack : align === "center" ? slack / 2 : 0);
            let first = 0;

            while (first < line.items.length) {
                const { font, style } = line.items[first];
                const codes = [];
                let segmentWidth = 0;
                let next = first;

                while (
                    next < line.items.length
                    && line.items[next].font === font
                    && line.items[next].style === style
                ) {
                    codes.push(line.items[next].code);
                    segmentWidth += line.items[next].width * scale;
                    next += 1;
                }

                page.text(cursor, baseline, codes, { font, size, color: style.color });

                if (style.link) {
                    const underline = baseline + size * 0.12;

                    page.line(cursor, underline, cursor + segmentWidth, underline, {
                        color: style.color,
                        width: size * 0.05
                    });
                    page.link(cursor, top, segmentWidth, lineHeight, style.link);
                }

                cursor += segmentWidth;
                first = next;
            }
        }
    """#
}
