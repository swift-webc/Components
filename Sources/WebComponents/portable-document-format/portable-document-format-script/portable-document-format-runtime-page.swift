/// One page of drawing operators. Coordinates run from the top left; every
/// call states its own colors and widths, so no state leaks between them.
enum PortableDocumentFormatRuntimePage {
    static let source = #"""
        class PDFPage {
            constructor(width, height) {
                this.width = width;
                this.height = height;
                this.content = [];
                this.links = [];
                this.fonts = new Set();
            }

            y(value) {
                return this.height - value;
            }

            text(x, baseline, codes, { font, size, color }) {
                this.fonts.add(font);
                this.content.push(
                    "BT " + colorOperator(color)
                    + " /" + font + " " + pdfNum(size) + " Tf 1 0 0 1 "
                    + pdfNum(x) + " " + pdfNum(this.y(baseline)) + " Tm "
                    + pdfLiteral(codes) + " Tj ET"
                );
            }

            image(name, x, y, width, height) {
                this.content.push(
                    "q "
                    + pdfNum(width) + " 0 0 " + pdfNum(height) + " "
                    + pdfNum(x) + " " + pdfNum(this.y(y + height)) + " cm "
                    + "/" + name + " Do Q"
                );
            }

            line(x1, y1, x2, y2, { color, width }) {
                this.content.push(
                    colorOperator(color, true) + " " + pdfNum(width) + " w "
                    + pdfNum(x1) + " " + pdfNum(this.y(y1)) + " m "
                    + pdfNum(x2) + " " + pdfNum(this.y(y2)) + " l S"
                );
            }

            box(x, y, width, height, { radius = 0, fill = null, stroke = null, lineWidth = 1 }) {
                if ((fill === null && stroke === null) || width <= 0 || height <= 0) {
                    return;
                }

                const r = clamp(radius, 0, Math.min(width, height) / 2);
                const k = 0.5522847498 * r;
                const left = x;
                const right = x + width;
                const top = this.y(y);
                const bottom = this.y(y + height);
                const operators = [];
                const add = (operator, ...values) => {
                    operators.push(values.map(pdfNum).concat(operator).join(" "));
                };

                if (fill !== null) {
                    operators.push(colorOperator(fill));
                }

                if (stroke !== null) {
                    operators.push(colorOperator(stroke, true));
                    add("w", lineWidth);
                }

                if (r === 0) {
                    add("re", left, bottom, width, height);
                } else {
                    add("m", left + r, bottom);
                    add("l", right - r, bottom);
                    add("c", right - r + k, bottom, right, bottom + r - k, right, bottom + r);
                    add("l", right, top - r);
                    add("c", right, top - r + k, right - r + k, top, right - r, top);
                    add("l", left + r, top);
                    add("c", left + r - k, top, left, top - r + k, left, top - r);
                    add("l", left, bottom + r);
                    add("c", left, bottom + r - k, left + r - k, bottom, left + r, bottom);
                    operators.push("h");
                }

                operators.push(
                    fill === null ? "S" : stroke === null ? "f" : "B"
                );

                this.content.push(operators.join(" "));
            }

            link(x, y, width, height, target) {
                this.links.push({
                    rect: [x, this.y(y + height), x + width, this.y(y)],
                    target
                });
            }
        }
    """#
}
