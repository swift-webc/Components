enum PortableDocumentFormatRuntimeDocument {
    static let source = #"""
        // Size and color components from a JPEG's frame header, null when the
        // data is not a JPEG.
        function jpegFrame(data) {
            const byte = index => data.charCodeAt(index);

            if (byte(0) !== 0xFF || byte(1) !== 0xD8) {
                return null;
            }

            let index = 2;

            while (index + 9 < data.length && byte(index) === 0xFF) {
                const marker = byte(index + 1);
                const isFrame = marker >= 0xC0
                    && marker <= 0xCF
                    && ![0xC4, 0xC8, 0xCC].includes(marker);

                if (isFrame) {
                    return {
                        height: byte(index + 5) * 256 + byte(index + 6),
                        width: byte(index + 7) * 256 + byte(index + 8),
                        components: byte(index + 9)
                    };
                }

                index += 2 + byte(index + 2) * 256 + byte(index + 3);
            }

            return null;
        }

        function decodedImage(image) {
            const data = base64ToBinaryString(image?.base64);

            if (image?.encoding === "jpeg") {
                const frame = jpegFrame(data);
                const space = { 1: "/DeviceGray", 3: "/DeviceRGB" }[frame?.components];

                return space && frame.width && frame.height
                    ? { ...frame, data, space, filter: "/DCTDecode" }
                    : null;
            }

            if (image?.encoding === "rgb8") {
                const width = Math.floor(numberOr(image.width, 0));
                const height = Math.floor(numberOr(image.height, 0));
                const length = width * height * 3;

                return width > 0 && height > 0 && data.length >= length
                    ? { width, height, data: data.slice(0, length), space: "/DeviceRGB", filter: null }
                    : null;
            }

            return null;
        }

        class PDFDocument {
            constructor(metadata) {
                this.metadata = metadata;
                this.pages = [];
                this.images = new Map();
            }

            addPage(page) {
                this.pages.push(page);
            }

            // The image's name and pixel size, null when it does not decode.
            // The same data is embedded once.
            addImage(image) {
                if (!image) {
                    return null;
                }

                if (!this.images.has(image.base64)) {
                    const decoded = decodedImage(image);

                    if (!decoded) {
                        return null;
                    }

                    this.images.set(image.base64, {
                        ...decoded,
                        name: "Im" + String(this.images.size + 1)
                    });
                }

                return this.images.get(image.base64);
            }

            imageObject(image) {
                return stream(image.data, [
                    "/Type /XObject",
                    "/Subtype /Image",
                    "/Width " + image.width,
                    "/Height " + image.height,
                    "/ColorSpace " + image.space,
                    "/BitsPerComponent 8",
                    ...(image.filter ? ["/Filter " + image.filter] : [])
                ]);
            }

            // Helvetica's metrics travel with the file: a reader that
            // substitutes the font keeps every line at the width it was set.
            fontObject(font, take) {
                const face = fontFaces[font];

                if (!face.widths) {
                    return "<< /Type /Font /Subtype /Type1 /BaseFont /" + face.base + " >>";
                }

                const descriptor = take(
                    "<< /Type /FontDescriptor /FontName /" + face.base
                    + " /Flags " + face.flags
                    + " /FontBBox [-170 -228 1003 962] /ItalicAngle " + face.angle
                    + " /Ascent 718 /Descent -207 /CapHeight 718 /StemV " + face.stem + " >>"
                );

                return "<< /Type /Font /Subtype /Type1 /BaseFont /" + face.base
                    + " /Encoding /WinAnsiEncoding /FirstChar 32 /LastChar 255"
                    + " /Widths [" + face.widths.join(" ") + "]"
                    + " /FontDescriptor " + descriptor + " 0 R >>";
            }

            build() {
                const objects = [null];
                const take = body => objects.push(body) - 1;
                const reference = identifier => identifier + " 0 R";

                const pagesIdentifier = take("");
                const fonts = [...new Set(this.pages.flatMap(page => [...page.fonts]))].sort();
                const fontEntries = fonts
                    .map(font => "/" + font + " " + reference(take(this.fontObject(font, take))));
                const imageEntries = [...this.images.values()]
                    .map(image => "/" + image.name + " " + reference(take(this.imageObject(image))));
                const resources = take(
                    "<< /Font << " + fontEntries.join(" ") + " >>"
                    + " /XObject << " + imageEntries.join(" ") + " >> >>"
                );

                const kids = this.pages.map(page => {
                    const content = take(stream(page.content.join("\n")));
                    const annotations = page.links.map(link => reference(take(
                        "<< /Type /Annot /Subtype /Link /Border [0 0 0] /Rect ["
                        + link.rect.map(pdfNum).join(" ")
                        + "] /A << /S /URI /URI "
                        + pdfLiteral(Array.from(link.target, character => character.charCodeAt(0)))
                        + " >> >>"
                    )));

                    return reference(take(
                        "<< /Type /Page /Parent " + reference(pagesIdentifier)
                        + " /MediaBox [0 0 " + pdfNum(page.width) + " " + pdfNum(page.height) + "]"
                        + " /Resources " + reference(resources)
                        + " /Contents " + reference(content)
                        + (annotations.length ? " /Annots [" + annotations.join(" ") + "]" : "")
                        + " >>"
                    ));
                });

                objects[pagesIdentifier] = "<< /Type /Pages /Count " + kids.length
                    + " /Kids [" + kids.join(" ") + "] >>";

                const catalog = take(
                    "<< /Type /Catalog /Pages " + reference(pagesIdentifier)
                    + " /Lang " + pdfTextString(this.metadata.language)
                    + " /ViewerPreferences << /DisplayDocTitle true >> >>"
                );
                const information = take(
                    "<< /Title " + pdfTextString(this.metadata.title)
                    + (this.metadata.author ? " /Author " + pdfTextString(this.metadata.author) : "")
                    + " /CreationDate " + pdfDate(new Date()) + " >>"
                );

                // The comment's high bytes mark the file as binary.
                let output = "%PDF-1.4\n%\u00E2\u00E3\u00CF\u00D3\n";
                let table = "0000000000 65535 f \n";

                for (let identifier = 1; identifier < objects.length; identifier += 1) {
                    table += String(output.length).padStart(10, "0") + " 00000 n \n";
                    output += identifier + " 0 obj\n" + objects[identifier] + "\nendobj\n";
                }

                return bytesFromBinaryString(
                    output
                    + "xref\n0 " + objects.length + "\n" + table
                    + "trailer\n<< /Size " + objects.length
                    + " /Root " + reference(catalog)
                    + " /Info " + reference(information) + " >>\n"
                    + "startxref\n" + output.length + "\n%%EOF\n"
                );
            }
        }

        function stream(data, entries = []) {
            return "<< " + [...entries, "/Length " + data.length].join(" ")
                + " >>\nstream\n" + data + "\nendstream";
        }
    """#
}
