import Constructors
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
            HTML.raw("<div><b>raw</b> bit</div>"),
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

    static let liftPageFlow = TestFlow(
        "markup.lift.page",
        title: "A page lifts its <main> only; boxes stay separate words; hidden and supplementary content stays out",
        tags: ["markup", "structured-content", "lift", "markdown"]
    ) {
        let document = HTMLDocument(attributes: .empty, head: [], body: [
            HTML.div(["class": "cookie-banner"]) { HTML.text("We use cookies.") },
            HTML.nav { HTML.a("/", ["class": "home"]) { HTML.text("Home") } },
            HTML.main(["id": "content"]) {
                HTML.nav(["class": "toc"]) { HTML.a("#a", ["class": "toc"]) { HTML.text("A") } }
                HTML.h1 { HTML.text("Page") }
                HTML.p {
                    HTML.span(["class": "version"]) { HTML.text("v1.0") }
                    HTML.span(["class": "badge"]) { HTML.text("Beta") }
                }
                HTML.ul {
                    HTML.li {
                        HTML.a("/train", ["class": "tile"]) {
                            HTML.span(["class": "tile__name"]) { HTML.text("Training") }
                            HTML.span(["class": "tile__summary"]) { HTML.text("One to one.") }
                        }
                    }
                }
                HTML.span(["class": "step"]) {
                    HTML.h2 { HTML.text("Understand") }
                    HTML.p { HTML.text("Causes first.") }
                }
                HTML.p {
                    HTML.text("Behaviour has causes")
                    HTML.sup(["class": "ref"]) {
                        HTML.button(["type": "button", "aria-describedby": "ref-1"]) { HTML.text("[1]") }
                        HTML.span(["id": "ref-1", "role": "note", "data-supplement": ""]) {
                            HTML.text("Lindsay 2000, Handbook")
                        }
                    }
                    HTML.text(".")
                }
                HTML.p(["hidden": ""]) { HTML.text("Results:") }
                HTMLContentProjection(.collection([])) {
                    HTML.p { HTML.text("Your selection:") }
                }
                HTMLContentProjection(.quote(.paragraph([.text("Great help.")]), attribution: [.text("Ann")])) {
                    HTML.div(["id": "reviews"]) { HTML.comment("filled by script") }
                }
            },
            HTML.div(["class": "footer"]) { HTML.text("Postal address") },
        ])

        let lifted = HTMLStructuredContent.lift(document)

        try Expect.equal(
            StructuredContentMarkdown().markdown(lifted.content),
            """
            # Page

            v1.0 Beta

            - [Training](/train) — One to one.

            ## Understand

            Causes first.

            Behaviour has causes\\[1\\].

            > Great help.
            >
            > — Ann
            """,
            "lift.page.markdown"
        )
        try Expect.equal(lifted.diagnostics.map(\.kind), [.hidden(.p)], "lift.page.diagnostics")
        return []
    }

    static let liftPartsFlow = TestFlow(
        "markup.lift.parts",
        title: "Cards, label rows, tooltips, grouped definitions and raw inline HTML keep their parts apart and their links",
        tags: ["markup", "structured-content", "lift", "markdown"]
    ) {
        func tile(_ href: String, _ kicker: String, _ title: String, _ lead: String?) -> any HTMLNode {
            HTML.a(href, ["class": "tile"]) {
                HTML.span(["class": "tile__kicker"]) { HTML.text(kicker) }
                HTML.strong(["class": "tile__title"]) { HTML.text(title) }
                if let lead { HTML.span(["class": "tile__lead"]) { HTML.text(lead) } }
                HTML.span(["class": "tile__go", "aria-hidden": "true"]) { HTML.text("Read") }
            }
        }
        let page: HTMLFragment = [
            HTML.div(["class": "tiles"]) {
                tile("/a/", "Breeds", "A to Z", "Every breed.")
                tile("/b/", "63 sources", "Learning", nil)
            },
            HTML.div(["class": "one"]) { tile("/c/", "Featured", "Misread rules", "Extra commands.") },
            HTML.ol {
                HTML.li {
                    HTML.a("/d/", ["class": "chapter"]) {
                        HTML.span(["aria-hidden": "true"]) { HTML.text("1") }
                        HTML.span {
                            HTML.strong { HTML.text("Points") }
                            HTML.span { HTML.text("435 in all.") }
                        }
                    }
                }
            },
            HTML.div(["class": "meta"]) {
                HTML.span { HTML.text("Quote checked") }
                HTML.span {
                    HTML.span(["class": "facts"]) {
                        HTML.button(["type": "button", "aria-describedby": "made"]) {
                            HTML.span { HTML.text("AI-assisted") }
                        }
                        HTML.span(["id": "made", "role": "tooltip"]) {
                            HTML.span {
                                HTML.span { HTML.text("Written with a model's help") }
                                HTML.span {
                                    HTML.span(["data-label": ""]) { HTML.text("Model") }
                                    HTML.span { HTML.text("Claude") }
                                }
                                HTML.span { HTML.text("Each quote checked.") }
                            }
                        }
                    }
                    HTML.span { HTML.text("Ann · 2026-12-22") }
                }
            },
            HTML.div(["class": "label"]) {
                HTML.span { HTML.text("Expectation:") }
                HTML.span { HTML.text("optimistic") }
            },
            HTML.el(.dl) {
                HTML.div(["class": "row"]) {
                    HTML.el(.dt) { HTML.text("FCI") }
                    HTML.el(.dd) { HTML.text("No. 157") }
                }
                HTML.div(["class": "row"]) {
                    HTML.el(.dt) { HTML.text("Kind") }
                    HTML.el(.dd) { HTML.text("Breed") }
                    HTML.el(.dd) { HTML.text("Molosser") }
                }
            },
            HTML.ul {
                HTML.li {
                    HTML.strong { HTML.text("Checked") }
                    HTML.span { HTML.text("by Ann") }
                }
                HTML.li { HTML.raw("<b>Down.</b> A dog &amp; a <q lang=\"nl\">zit</q> <a class='x' href=\"/f/?a=1&amp;b=2\">[p. 2 &gt; 1]</a>") }
            },
        ]

        let lifted = HTMLStructuredContent.lift(page)
        try Expect.equal(
            StructuredContentMarkdown().markdown(lifted.content),
            """
            - Breeds · [A to Z](/a/) — Every breed.
            - 63 sources · [Learning](/b/)

            Featured · [Misread rules](/c/) — Extra commands.

            1. [Points](/d/) — 435 in all.

            Quote checked · AI-assisted (Written with a model's help; Model: Claude; Each quote checked) Ann · 2026-12-22

            Expectation: optimistic

            **FCI**
              No. 157

            **Kind**
              Breed

              Molosser

            - **Checked** by Ann
            - **Down.** A dog & a “zit” [\\[p. 2 > 1\\]](/f/?a=1&b=2)
            """,
            "lift.parts.markdown"
        )
        try Expect.equal(lifted.diagnostics.map(\.kind), [], "lift.parts.diagnostics")
        return []
    }

    static let liftLinksFlow = TestFlow(
        "markup.lift.links",
        title: "Links to declared pages lift as page links; the writer spells them per output; unserved same-site URLs are reported",
        tags: ["markup", "structured-content", "lift", "markdown"]
    ) {
        let directory = Site.Directory([LiftFixtureHome.self, LiftFixtureDocs.self])
        let links = HTMLStructuredContent.Links(
            directory: directory,
            host: LiftFixtureHome.host,
            served: ["/", "/offer/", "/brochure.pdf", "/assets/dog.png"]
        )
        let page: HTMLFragment = [
            HTML.p {
                HTML.a("/offer/#prices", ["class": "x"]) { HTML.text("offer") }
                HTML.text(", ")
                HTML.a("https://docs.lift.example/basics/", ["class": "x"]) { HTML.text("basics") }
                HTML.text(", ")
                HTML.a("/brochure.pdf", ["class": "x"]) { HTML.text("brochure") }
                HTML.text(", ")
                HTML.a("/gone/", ["class": "x"]) { HTML.text("gone") }
                HTML.text(", ")
                HTML.a("mailto:a@lift.example", ["class": "x"]) { HTML.text("mail") }
            },
            HTML.img(src: "/assets/cat.png", alt: "Cat"),
            HTML.img(src: "/assets/swirl.png", alt: ""),
        ]

        let lifted = HTMLStructuredContent.lift(page, links: links)
        try Expect.equal(
            lifted.diagnostics.map(\.kind),
            [.unresolved("/gone/"), .unresolved("/assets/cat.png")],
            "lift.links.diagnostics"
        )

        let local = StructuredContentMarkdown(resolver: directory.resolver(from: LiftFixtureHome.host))
        try Expect.equal(
            local.markdown(lifted.content),
            """
            [offer](/offer/#prices), [basics](https://docs.lift.example/basics/), [brochure](/brochure.pdf), [gone](/gone/), [mail](mailto:a@lift.example)

            ![Cat](/assets/cat.png)
            """,
            "lift.links.local"
        )

        let away = StructuredContentMarkdown(
            resolver: directory.resolver(from: LiftFixtureHome.host),
            base: LiftFixtureHome.canonicalBase.absoluteString
        )
        try Expect.equal(
            away.markdown(lifted.content),
            """
            [offer](https://lift.example/offer/#prices), [basics](https://docs.lift.example/basics/), [brochure](https://lift.example/brochure.pdf), [gone](https://lift.example/gone/), [mail](mailto:a@lift.example)

            ![Cat](https://lift.example/assets/cat.png)
            """,
            "lift.links.absolute"
        )

        return []
    }

    static let liftTreeProjectionFlow = TestFlow(
        "markup.lift.site-projection",
        title: "A site build with the lifted projection: {page}.md from <main>, typed links, llms-full.txt",
        tags: ["markup", "structured-content", "lift", "markdown", "llms"]
    ) {
        let tree = try LiftFixtureHome.artifactTree(
            in: .public,
            materialization: .init(paths: .standard, head: Site.Head(siteName: "Lift", language: "en")),
            derived: .standard(markdown: .lifted(Site.Directory([LiftFixtureHome.self, LiftFixtureDocs.self])))
        ) { page, _ in
            PageRenderOutput(document: HTMLDocument(attributes: .empty, head: [], body: [
                HTML.nav { HTML.a("/", ["class": "home"]) { HTML.text("Home") } },
                HTML.main(["id": "content"]) {
                    HTML.h1 { HTML.text(page.title) }
                    HTML.p {
                        HTML.text("See ")
                        HTML.a("https://docs.lift.example/basics/", ["class": "x"]) { HTML.text("the basics") }
                        HTML.text(".")
                    }
                },
            ]))
        }
        func text(_ path: String) throws -> String? {
            guard let entry = tree.entries.first(where: { $0.path.rendered(asRootPath: false) == path }) else { return nil }
            return String(decoding: try tree.bytes(for: entry.key), as: UTF8.self)
        }

        try Expect.equal(
            try text("offer/index.html.md"),
            "# Offer\n\nSee [the basics](https://docs.lift.example/basics/).\n",
            "lift.site.page-md"
        )
        try Expect.true(
            (try text("llms-full.txt") ?? "").contains("Source: https://lift.example/offer/\n\n# Offer"),
            "lift.site.llms-full"
        )
        return []
    }
}

private enum LiftFixtureHome: Site.Declaring {
    static let host = "lift.example"
    static let home = Site.Page(LiftFixtureHome.self, path: [], title: "Home")
    static let offer = Site.Page(LiftFixtureHome.self, path: ["offer"], title: "Offer")
    static var pages: [Site.Page] { [home, offer] }
}

private enum LiftFixtureDocs: Site.Declaring {
    static let host = "docs.lift.example"
    static let home = Site.Page(LiftFixtureDocs.self, path: [], title: "Docs")
    static let basics = Site.Page(LiftFixtureDocs.self, path: ["basics"], title: "Basics")
    static var pages: [Site.Page] { [home, basics] }
}
