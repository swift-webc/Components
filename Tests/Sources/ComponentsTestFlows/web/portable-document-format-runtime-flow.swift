import Foundation
import JavaScriptCore
import PDFKit
import TestFlows
@_spi(Testing) import WebComponents

/// The runtime itself: runs its script in JavaScriptCore and reads the file it
/// makes with PDFKit, which measures text on its own.
enum PortableDocumentFormatRuntimeFlowSuite {
    static let suite = TestSuite("portable-document-format-runtime", title: "Portable document format runtime flows", tests: [
        Test(
            "portable-document-format.runtime.text",
            title: "Text keeps its characters and fills its lines without passing the margin",
            tags: ["pdf", "js", "webcomponents"]
        ) {
            let sentence = "De hond laat spanning zien bij belemmering: aan de lijn, achter een hek. "
            let document = try render(
                .document(
                    title: "Tekst",
                    author: "Ren\u{E9}e",
                    blocks: [
                        .paragraph("\u{20AC} 85 \u{2013} \u{201C}vroeg\u{201D} \u{2192} Zo\u{EB}, \u{141}ukasz"),
                        .paragraph(.plain(String(repeating: sentence, count: 12))),
                        .paragraph(.plain(String(repeating: "W", count: 200))),
                        .paragraph([
                            .init("Zie "),
                            .init("de site", bold: true, link: "https://hondenmeesters.nl"),
                            .init(" of niet", link: "javascript:alert(1)"),
                        ]),
                    ]
                )
            )
            let text = document.string ?? ""

            for expected in ["\u{20AC}", "\u{201C}vroeg\u{201D}", "\u{2192}", "Zo\u{EB}", "Lukasz"] {
                try Expect.true(text.contains(expected), "text.contains.\(expected)")
            }

            let lines = try lineBounds(document)
            let right = lines.map(\.maxX).max() ?? 0

            // Margin 54 on A4.
            try Expect.true(right <= 541.28 + 1, "text.inside-margin (\(right))")
            try Expect.true(
                lines.filter { $0.maxX > 500 }.count >= 6,
                "text.lines-filled"
            )
            try Expect.equal(
                document.page(at: 0)?.annotations.compactMap(\.url?.absoluteString) ?? [],
                ["https://hondenmeesters.nl"],
                "text.links"
            )
            try Expect.equal(
                document.documentAttributes?[PDFDocumentAttribute.authorAttribute] as? String,
                "Ren\u{E9}e",
                "metadata.author"
            )
        },
        Test(
            "portable-document-format.runtime.pages",
            title: "Long blocks break across pages and keep what belongs together",
            tags: ["pdf", "js", "webcomponents"]
        ) {
            let table = try render(
                .document(
                    title: "Tabel",
                    blocks: [
                        .table(
                            columns: [.init("Datum"), .init("Bedrag", align: .right)],
                            rows: (1...90).map { ["Rij \($0)", "\($0),00"] }
                        )
                    ]
                )
            )

            try Expect.true(table.pageCount >= 3, "table.pages")

            for index in 0..<table.pageCount {
                let text = table.page(at: index)?.string ?? ""

                try Expect.true(text.contains("Datum"), "table.head.\(index)")
                try Expect.true(
                    text.contains("\(index + 1) / \(table.pageCount)"),
                    "table.counter.\(index)"
                )
            }

            let callout = try render(
                .document(
                    title: "Paneel",
                    blocks: [
                        .callout(
                            title: "Lang",
                            text: .plain(String(repeating: "Een zin in een paneel. ", count: 500) + "Slotwoord")
                        )
                    ]
                )
            )

            try Expect.true(callout.pageCount >= 2, "callout.pages")
            try Expect.true(callout.string?.contains("Slotwoord") == true, "callout.complete")

            for bounds in try lineBounds(callout) {
                try Expect.true(bounds.minY > 30, "callout.inside-page")
            }

            // Whatever is above it, a heading never closes a page.
            for count in 40...56 {
                let document = try render(
                    .document(
                        title: "Kop",
                        blocks: (0..<count).map { _ in .paragraph("Regel") }
                            + [.heading("Slotkop"), .paragraph("Vervolg")]
                    )
                )
                let page = (0..<document.pageCount)
                    .compactMap { document.page(at: $0)?.string }
                    .first { $0.contains("Slotkop") }

                try Expect.true(page?.contains("Vervolg") == true, "heading.kept.\(count)")
            }
        },
        Test(
            "portable-document-format.runtime.blocks",
            title: "Every block kind and page size renders",
            tags: ["pdf", "js", "webcomponents"]
        ) {
            let document = try render(
                .document(
                    title: "Blokken",
                    blocks: [
                        .list(["Punt"]),
                        .list(["Stap"], ordered: true),
                        .checklist(["Taak"]),
                        .facts([.init(label: "Status", value: "Berekend")]),
                        .meters([.init(label: "Frustratie", value: "88%", amount: 88)]),
                        .image(
                            .init(
                                encoding: .rgb8,
                                width: 1,
                                height: 1,
                                base64: "AAAA"
                            ),
                            width: 5000,
                            caption: "Bijschrift"
                        ),
                        .rule(),
                        .spacer(),
                        .page_break(),
                        .paragraph("Einde"),
                        .page_break(),
                    ],
                    layout: .init(page: .a5.landscape)
                )
            )
            let text = document.string ?? ""

            for expected in ["Punt", "1.", "Taak", "Berekend", "88%", "Bijschrift"] {
                try Expect.true(text.contains(expected), "blocks.\(expected)")
            }

            let last = document.page(at: document.pageCount - 1)

            try Expect.true(last?.string?.contains("Einde") == true, "blocks.last-page")
            try Expect.true(
                abs((last?.bounds(for: .mediaBox).width ?? 0) - 595.28) < 0.1,
                "blocks.landscape"
            )
        },
    ])

    private static func render(
        _ payload: PortableDocumentFormatPayload
    ) throws -> PDFDocument {
        guard let context = JSContext() else {
            throw failure("JavaScriptCore has no context")
        }

        let decode: @convention(block) (String) -> String = { value in
            String(
                String.UnicodeScalarView(
                    (Data(base64Encoded: value) ?? Data()).map { Unicode.Scalar($0) }
                )
            )
        }

        context.setObject(decode, forKeyedSubscript: "atob" as NSString)
        context.evaluateScript(
            "var window = {}; var document = { addEventListener() {} }; var console = { warn() {}, error() {} };"
        )
        context.evaluateScript(PortableDocumentFormatRuntimeScript.source)

        let json = String(
            decoding: try JSONEncoder().encode(payload),
            as: UTF8.self
        )

        context.setObject(json, forKeyedSubscript: "payload" as NSString)

        let bytes = context.evaluateScript(
            "Array.from(window.PortableDocumentFormatRuntime.generate(JSON.parse(payload)))"
        )?.toArray() as? [NSNumber]

        if let exception = context.exception {
            throw failure("\(exception)")
        }

        guard
            let bytes,
            let document = PDFDocument(data: Data(bytes.map(\.uint8Value)))
        else {
            throw failure("PDFKit cannot read the document")
        }

        return document
    }

    private static func lineBounds(
        _ document: PDFDocument
    ) throws -> [CGRect] {
        guard let all = document.selectionForEntireDocument else {
            throw failure("the document has no text")
        }

        return all.selectionsByLine().flatMap { line in
            line.pages.map { line.bounds(for: $0) }
        }
    }

    private static func failure(
        _ message: String
    ) -> TestAssertionFailure {
        TestAssertionFailure(
            label: "pdf.runtime",
            message: message,
            diagnostics: []
        )
    }
}
