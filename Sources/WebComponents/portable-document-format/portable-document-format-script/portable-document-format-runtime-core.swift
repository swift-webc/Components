enum PortableDocumentFormatRuntimeCore {
    static let source = #"""
        function numberOr(value, fallback) {
            if (value === null || value === undefined || value === "") {
                return fallback;
            }

            const number = Number(value);

            return Number.isFinite(number) ? number : fallback;
        }

        function clamp(value, minimum, maximum) {
            return Math.min(Math.max(value, minimum), maximum);
        }

        function pdfNum(value) {
            const number = Number(value);

            if (!Number.isFinite(number)) {
                throw new Error("PortableDocumentFormat: a coordinate is not a number");
            }

            return String(Number(number.toFixed(4)));
        }

        // A literal string of raw single-byte codes.
        function pdfLiteral(codes) {
            return "(" + codes
                .map(code => {
                    const character = String.fromCharCode(code);

                    return "\\()".includes(character)
                        ? "\\" + character
                        : character;
                })
                .join("") + ")";
        }

        // A text string outside page content (title, author): UTF-16BE.
        function pdfTextString(value) {
            const text = String(value ?? "");
            let hex = "FEFF";

            for (let index = 0; index < text.length; index += 1) {
                hex += text.charCodeAt(index).toString(16).toUpperCase().padStart(4, "0");
            }

            return "<" + hex + ">";
        }

        function pdfDate(date) {
            const two = value => String(value).padStart(2, "0");
            const offset = -date.getTimezoneOffset();
            const distance = Math.abs(offset);

            return "(D:" + date.getFullYear()
                + two(date.getMonth() + 1)
                + two(date.getDate())
                + two(date.getHours())
                + two(date.getMinutes())
                + two(date.getSeconds())
                + (offset < 0 ? "-" : "+")
                + two(Math.floor(distance / 60)) + "'"
                + two(distance % 60) + "')";
        }

        // A color is a gray (0...1), "#rrggbb", or { red, green, blue } in
        // 0...255; anything else is null.
        function colorComponents(value) {
            if (typeof value === "number" && Number.isFinite(value)) {
                return [clamp(value, 0, 1)];
            }

            if (typeof value === "string" && /^#[0-9a-f]{6}$/i.test(value)) {
                return [1, 3, 5].map(index => parseInt(value.slice(index, index + 2), 16) / 255);
            }

            if (value && typeof value === "object") {
                return [value.red, value.green, value.blue]
                    .map(component => clamp(numberOr(component, 0), 0, 255) / 255);
            }

            return null;
        }

        function colorOperator(value, stroke = false) {
            const components = colorComponents(value) || [0];
            const operator = components.length === 1 ? "g" : "rg";

            return components.map(pdfNum).join(" ")
                + " "
                + (stroke ? operator.toUpperCase() : operator);
        }

        function bytesFromBinaryString(value) {
            const bytes = new Uint8Array(value.length);

            for (let index = 0; index < value.length; index += 1) {
                bytes[index] = value.charCodeAt(index) & 255;
            }

            return bytes;
        }

        function base64ToBinaryString(value) {
            try {
                return atob(
                    String(value || "")
                        .replace(/^data:[^,]*,/, "")
                        .replace(/\s+/g, "")
                );
            } catch {
                return "";
            }
        }

        function download(bytes, filename) {
            const blob = new Blob(
                [bytes],
                {
                    type: "application/pdf"
                }
            );

            const url = URL.createObjectURL(blob);
            const anchor = document.createElement("a");

            anchor.href = url;
            anchor.download = filename || "document.pdf";
            document.body.appendChild(anchor);
            anchor.click();
            anchor.remove();

            setTimeout(() => {
                URL.revokeObjectURL(url);
            }, 10000);
        }

        function compactObject(value) {
            if (!value || typeof value !== "object") {
                return {};
            }

            return Object.fromEntries(
                Object.entries(value).filter(([, entry]) => entry !== null && entry !== undefined)
            );
        }

        function resolvedTheme(payload) {
            const base = themes[payload.theme] || themes.standard;
            const override = compactObject(payload.layout);

            return {
                ...base,
                ...override,
                page: {
                    ...base.page,
                    ...compactObject(override.page)
                }
            };
        }

        function resolvedStyle(payload) {
            return {
                ...(styles[payload.theme] || styles.standard),
                ...compactObject(payload.style)
            };
        }
    """#
}
