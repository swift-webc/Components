import HTML
import References
import TestFlows
import WebComponents

/// A citation by number or by name, over one resolver.
enum CitationPresentationFlowSuite {
    static let suite = TestSuite("citation-presentation", title: "Citation presentation", tests: [
        Test("citation-numbered-unchanged", title: "The numbered mark is the default", tags: ["citation"]) {
            let html = render(CitationResolver.resolve(from: [HTML.p { HTML.cite(_TestRefs.beyond_cortisol) }]).body)
            for part in ["<sup", "id=\"cite-1\"", "[1]", "Toon bron 1", "Bron 1", "Naar referentieblok", "href=\"#ref-"] {
                try Expect.true(html.contains(part), "numbered \(part)")
            }
            try Expect.true(!html.contains("wc-reference-preview--named"), "numbered.not-named")
            return []
        },
        Test("citation-named", title: "By name: a link in the text, a card, a place in the list", tags: ["citation"]) {
            let resolved = CitationResolver.resolve(
                from: [DocsProse.text(cited: "<b>Read</b> \(_TestRefs.beyond_cortisol.cited("Cobb (2025)")), then \(_TestRefs.some_ref_example.cited("Other", to: .references)).")],
                lexicon: .english
            )
            let html = render(resolved.body)
            try Expect.equal(resolved.references.map(\.pointers), [[1], [2]], "named.listed")
            try Expect.true(html.contains("<b>Read</b> <span"), "named.markup-and-spacing")
            try Expect.true(html.contains("Cobb (2025)</a>") && html.contains("</span>, then <span"), "named.inline")
            try Expect.true(html.contains("href=\"\(_TestRefs.beyond_cortisol.url)\""), "named.source")
            try Expect.true(html.contains("wc-reference-preview__card") && html.contains("To the references"), "named.card")
            try Expect.true(!html.contains("Bron") && !html.contains("Citation("), "named.language")
            return []
        },
        Test("citation-finding", title: "A finding on the card, outside the list", tags: ["citation"]) {
            func cite(_ quote: Citation.Excerpt.Quote) -> Citation {
                _TestRefs.beyond_cortisol.cited(
                    "[KR 2025, p. 2]",
                    to: .page("/finding/"),
                    excerpt: .init(claim: [HTML.text("Pass at 348.")], quote: quote, standing: "Current"),
                    listed: false
                )
            }
            let resolved = CitationResolver.resolve(
                from: [
                    HTML.p { cite(.words("348 punten", language: "nl")) },
                    HTML.p { HTML.cite(_TestRefs.some_ref_example) },
                    HTML.p { cite(.withheld) },
                ],
                lexicon: .english
            )
            let html = render(resolved.body)
            try Expect.equal(resolved.references.map(\.pointers), [[1]], "finding.not-listed-or-counted")
            for part in ["href=\"/finding/\"", "Open the finding", "Pass at 348.", "lang=\"nl\"", "348 punten", "Current", "id=\"cite-unlisted-1\"", "id=\"cite-unlisted-2\"", "id=\"cite-1\"", "we may not show it"] {
                try Expect.true(html.contains(part), "finding \(part)")
            }
            return []
        },
        Test("citation-prose", title: "Lists and tables keep their citations", tags: ["citation"]) {
            let resolved = CitationResolver.resolve(from: [
                DocsProse.list(cited: ["\(_TestRefs.beyond_cortisol.cited("A"))", "plain"]),
                DocsProse.table(head: ["h"], cited: [["\(_TestRefs.beyond_cortisol.cited("B"))", "<i>x</i>"]], caption: "c \(_TestRefs.some_ref_example.cited("C"))"),
            ])
            try Expect.equal(resolved.references.map(\.pointers), [[1, 3], [2]], "prose.found")
            return []
        },
    ])

    private static func render(_ nodes: HTMLFragment) -> String {
        HTMLInlineGroup(nodes).render(options: .init(), indent: 0)
    }
}
