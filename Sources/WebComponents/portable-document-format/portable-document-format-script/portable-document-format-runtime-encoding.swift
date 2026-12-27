/// Text to glyphs of the standard PDF fonts.
///
/// The width tables are Adobe's Helvetica metrics in WinAnsi order (32...255,
/// in 1/1000 em; 0 is an unassigned code). The oblique faces share them.
enum PortableDocumentFormatRuntimeEncoding {
    static let source = #"""
        const glyphWidths = {
            regular: [
                278, 278, 355, 556, 556, 889, 667, 191, 333, 333, 389, 584, 278, 333, 278, 278,
                556, 556, 556, 556, 556, 556, 556, 556, 556, 556, 278, 278, 584, 584, 584, 556,
                1015, 667, 667, 722, 722, 667, 611, 778, 722, 278, 500, 667, 556, 833, 722, 778,
                667, 778, 722, 667, 611, 722, 667, 944, 667, 667, 611, 278, 278, 278, 469, 556,
                333, 556, 556, 500, 556, 556, 278, 556, 556, 222, 222, 500, 222, 833, 556, 556,
                556, 556, 333, 500, 278, 556, 500, 722, 500, 500, 500, 334, 260, 334, 584, 0,
                556, 0, 222, 556, 333, 1000, 556, 556, 333, 1000, 667, 333, 1000, 0, 611, 0,
                0, 222, 222, 333, 333, 350, 556, 1000, 333, 1000, 500, 333, 944, 0, 500, 667,
                278, 333, 556, 556, 556, 556, 260, 556, 333, 737, 370, 556, 584, 333, 737, 333,
                400, 584, 333, 333, 333, 556, 537, 278, 333, 333, 365, 556, 834, 834, 834, 611,
                667, 667, 667, 667, 667, 667, 1000, 722, 667, 667, 667, 667, 278, 278, 278, 278,
                722, 722, 778, 778, 778, 778, 778, 584, 778, 722, 722, 722, 722, 667, 667, 611,
                556, 556, 556, 556, 556, 556, 889, 500, 556, 556, 556, 556, 278, 278, 278, 278,
                556, 556, 556, 556, 556, 556, 556, 584, 611, 556, 556, 556, 556, 500, 556, 500
            ],
            bold: [
                278, 333, 474, 556, 556, 889, 722, 238, 333, 333, 389, 584, 278, 333, 278, 278,
                556, 556, 556, 556, 556, 556, 556, 556, 556, 556, 333, 333, 584, 584, 584, 611,
                975, 722, 722, 722, 722, 667, 611, 778, 722, 278, 556, 722, 611, 833, 722, 778,
                667, 778, 722, 667, 611, 722, 667, 944, 667, 667, 611, 333, 278, 333, 584, 556,
                333, 556, 611, 556, 611, 556, 333, 611, 611, 278, 278, 556, 278, 889, 611, 611,
                611, 611, 389, 556, 333, 611, 556, 778, 556, 556, 500, 389, 280, 389, 584, 0,
                556, 0, 278, 556, 500, 1000, 556, 556, 333, 1000, 667, 333, 1000, 0, 611, 0,
                0, 278, 278, 500, 500, 350, 556, 1000, 333, 1000, 556, 333, 944, 0, 500, 667,
                278, 333, 556, 556, 556, 556, 280, 556, 333, 737, 370, 556, 584, 333, 737, 333,
                400, 584, 333, 333, 333, 611, 556, 278, 333, 333, 365, 556, 834, 834, 834, 611,
                722, 722, 722, 722, 722, 722, 1000, 722, 667, 667, 667, 667, 278, 278, 278, 278,
                722, 722, 778, 778, 778, 778, 778, 584, 778, 722, 722, 722, 722, 667, 667, 611,
                556, 556, 556, 556, 556, 556, 889, 556, 556, 556, 556, 556, 278, 278, 278, 278,
                611, 611, 611, 611, 611, 611, 611, 584, 611, 611, 611, 611, 611, 556, 611, 556
            ]
        };

        const fontFaces = {
            F1: { base: "Helvetica", widths: glyphWidths.regular, flags: 32, angle: 0, stem: 88 },
            F2: { base: "Helvetica-Bold", widths: glyphWidths.bold, flags: 262176, angle: 0, stem: 140 },
            F3: { base: "Helvetica-Oblique", widths: glyphWidths.regular, flags: 96, angle: -12, stem: 88 },
            F4: { base: "Helvetica-BoldOblique", widths: glyphWidths.bold, flags: 262240, angle: -12, stem: 140 },
            F5: { base: "Symbol" },
            F6: { base: "ZapfDingbats" }
        };

        const winAnsiCodes = new Map(
            [
                [0x80, 0x20AC], [0x82, 0x201A], [0x83, 0x0192], [0x84, 0x201E],
                [0x85, 0x2026], [0x86, 0x2020], [0x87, 0x2021], [0x88, 0x02C6],
                [0x89, 0x2030], [0x8A, 0x0160], [0x8B, 0x2039], [0x8C, 0x0152],
                [0x8E, 0x017D], [0x91, 0x2018], [0x92, 0x2019], [0x93, 0x201C],
                [0x94, 0x201D], [0x95, 0x2022], [0x96, 0x2013], [0x97, 0x2014],
                [0x98, 0x02DC], [0x99, 0x2122], [0x9A, 0x0161], [0x9B, 0x203A],
                [0x9C, 0x0153], [0x9E, 0x017E], [0x9F, 0x0178]
            ].map(([code, scalar]) => [String.fromCodePoint(scalar), code])
        );

        for (let code = 32; code < 256; code += 1) {
            if (code < 127 || code > 159) {
                winAnsiCodes.set(String.fromCharCode(code), code);
            }
        }

        // Character: [font, code, width].
        const pictorialGlyphs = new Map([
            ["\u2190", ["F5", 0xAC, 987]],
            ["\u2191", ["F5", 0xAD, 603]],
            ["\u2192", ["F5", 0xAE, 987]],
            ["\u2193", ["F5", 0xAF, 603]],
            ["\u2194", ["F5", 0xAB, 1042]],
            ["\u21D2", ["F5", 0xDE, 987]],
            ["\u2264", ["F5", 0xA3, 549]],
            ["\u2265", ["F5", 0xB3, 549]],
            ["\u2260", ["F5", 0xB9, 549]],
            ["\u2248", ["F5", 0xBB, 549]],
            ["\u221E", ["F5", 0xA5, 713]],
            ["\u0394", ["F5", 0x44, 612]],
            ["\u03A3", ["F5", 0x53, 592]],
            ["\u03B1", ["F5", 0x61, 631]],
            ["\u03B2", ["F5", 0x62, 549]],
            ["\u03C0", ["F5", 0x70, 549]],
            ["\u2713", ["F6", 0x33, 755]],
            ["\u2714", ["F6", 0x34, 846]],
            ["\u2715", ["F6", 0x35, 762]],
            ["\u2716", ["F6", 0x36, 761]]
        ]);

        // Letters without a decomposition, and punctuation with a near twin.
        const substitutes = new Map([
            ["\u0131", "i"], ["\u0142", "l"], ["\u0141", "L"],
            ["\u0111", "d"], ["\u0110", "D"], ["\u0127", "h"], ["\u0126", "H"],
            ["\u2010", "-"], ["\u2011", "-"], ["\u2212", "\u2013"],
            ["\u2015", "\u2014"], ["\u2032", "'"], ["\u2033", "\""],
            ["\u2007", "\u00A0"], ["\u202F", "\u00A0"]
        ]);

        function faceFor(style) {
            if (style.bold) {
                return style.italic ? "F4" : "F2";
            }

            return style.italic ? "F3" : "F1";
        }

        // The glyphs for one character: usually one, none for what a document
        // font has no picture of (emoji), "?" for a script it cannot write.
        function glyphsFor(character, style) {
            const code = winAnsiCodes.get(character);

            if (code !== undefined) {
                const font = faceFor(style);

                return [{
                    type: "glyph",
                    character,
                    font,
                    code,
                    width: fontFaces[font].widths[code - 32],
                    style
                }];
            }

            const pictorial = pictorialGlyphs.get(character);

            if (pictorial) {
                const [font, symbol, width] = pictorial;

                return [{ type: "glyph", character, font, code: symbol, width, style }];
            }

            const substitute = substitutes.get(character);

            if (substitute) {
                return glyphsFor(substitute, style);
            }

            const decomposed = Array
                .from(character.normalize("NFKD"))
                .filter(part => !/\p{M}/u.test(part));

            if (decomposed.length && decomposed.join("") !== character) {
                return decomposed.flatMap(part => glyphsFor(part, style));
            }

            if (/[\p{M}\p{C}\p{Extended_Pictographic}\p{Emoji_Modifier}\p{Regional_Indicator}]/u.test(character)) {
                return [];
            }

            return glyphsFor("?", style);
        }
    """#
}
