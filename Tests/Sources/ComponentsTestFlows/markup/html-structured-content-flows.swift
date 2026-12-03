import DSL
import HTML
import MarkupComponents
import TestFlows

extension MarkupComponentsFlowSuite {
    static let liftRoundTripFlow = TestFlow(
        "markup.lift.round-trip",
        title: "StructuredContent lowered by StructuredContentHTML lifts back unchanged",
        tags: ["markup", "structured-content", "lift"]
    ) {
        let content: StructuredContent = .collection([
            .heading(level: 2, anchor: .init(rawValue: "start"), content: [.text("Start")]),
            .paragraph([
                .text("A "),
                .strong([.text("bold")]),
                .text(" and "),
                .emphasis([.text("soft")]),
                .text(" line with "),
                .code("code"),
                .text(" and "),
                .link(target: .external("https://example.org"), content: [.text("a link")]),
                .text("."),
            ]),
            .list(style: .ordered, items: [
                .paragraph([.text("one")]),
                .collection([
                    .paragraph([.text("two")]),
                    .list(style: .unordered, items: [.paragraph([.text("nested")])]),
                ]),
            ]),
            .group(role: .note, title: [.text("Note")], content: .paragraph([.text("Careful.")])),
            .quote(.paragraph([.text("Said.")]), attribution: [.text("Someone")]),
            .figure(
                anchor: .init(rawValue: "fig-1"),
                content: .image(source: .external("/dog.jpg"), alt: "A dog"),
                caption: [.text("A dog.")]
            ),
            .table(
                header: [.paragraph([.text("a")]), .paragraph([.text("b")])],
                rows: [[.paragraph([.text("1")]), .paragraph([.text("2")])]]
            ),
            .definitions([
                .init(term: [.text("Cue")], description: .paragraph([.text("A signal.")])),
            ]),
            .code(language: "swift", source: "let x = 1\nlet y = 2"),
            .verse([[.text("one")], [.text("  two")]]),
            .rule,
        ])

        let lifted = HTMLStructuredContent.lift(StructuredContentHTML().nodes(content))

        try Expect.equal(lifted.diagnostics, [], "lift.round-trip.diagnostics")
        try Expect.equal(lifted.content, content, "lift.round-trip.content")
        return []
    }

    static let liftAuthoredHTMLFlow = TestFlow(
        "markup.lift.authored-html",
        title: "HTML-DSL pages lift to content and Markdown; what can't be read is reported",
        tags: ["markup", "structured-content", "lift", "markdown"]
    ) {
        let page: HTMLFragment = [
            HTML.div(["class": "hero"]) {
                HTML.h1(["id": "top", "class": "hero__title"]) { HTML.text("Welcome") }
                HTML.p(["class": "hero__lead"]) {
                    HTML.text("\n    Dogs   learn\n    by ")
                    HTML.a("/train", ["class": "link"]) { HTML.text("training") }
                    HTML.text(".")
                }
                HTML.button(["type": "button"]) { HTML.text("Book") }
            },
            HTML.script(src: "/app.js"),
            HTML.section(["class": "list"]) {
                HTML.text("Loose text")
                HTML.ul {
                    HTML.li { HTML.text("one") }
                    HTML.li { HTML.text("two") }
                }
            },
            HTML.raw("<b>raw</b> bit"),
        ]

        let lifted = HTMLStructuredContent.lift(page)

        try Expect.equal(
            lifted.content,
            .collection([
                .heading(level: 1, anchor: .init(rawValue: "top"), content: [.text("Welcome")]),
                .paragraph([
                    .text("Dogs learn by "),
                    .link(target: .external("/train"), content: [.text("training")]),
                    .text("."),
                ]),
                .paragraph([.text("Loose text")]),
                .list(style: .unordered, items: [.paragraph([.text("one")]), .paragraph([.text("two")])]),
                .native(target: .html, key: .init(rawValue: "raw"), fallback: .paragraph([.text("raw bit")])),
            ]),
            "lift.authored.content"
        )
        try Expect.equal(
            lifted.diagnostics.map(\.kind),
            [.dropped(.button), .raw],
            "lift.authored.diagnostics"
        )
        try Expect.equal(
            StructuredContentMarkdown().markdown(lifted.content),
            """
            # Welcome

            Dogs learn by [training](/train).

            Loose text

            - one
            - two

            raw bit
            """,
            "lift.authored.markdown"
        )
        return []
    }
}
