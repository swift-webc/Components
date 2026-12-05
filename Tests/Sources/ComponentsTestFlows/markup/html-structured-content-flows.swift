import Constructors
import DSL
import HTML
import MarkupComponents
import Path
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

            Behaviour has causes[1].

            > Great help.
            >
            > — Ann
            """,
            "lift.page.markdown"
        )
        try Expect.equal(lifted.diagnostics.map(\.kind), [.hidden(.p)], "lift.page.diagnostics")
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

        let headingOnly: StructuredContent = .collection([.heading(level: 1, anchor: nil, content: [.text("Form")])])
        try Expect.equal(HTMLStructuredContent.projection(page: LiftFixtureHome.offer, content: lifted.content), .project, "lift.projection.project")
        try Expect.equal(HTMLStructuredContent.projection(page: LiftFixtureHome.offer, content: headingOnly), .noContent, "lift.projection.no-content")
        try Expect.equal(HTMLStructuredContent.projection(page: LiftFixtureHome.hidden, content: lifted.content), .unlisted, "lift.projection.unlisted")
        try Expect.equal(HTMLStructuredContent.projection(page: nil, content: lifted.content), .undeclared, "lift.projection.undeclared")
        return []
    }

    static let liftTreeProjectionFlow = TestFlow(
        "markup.lift.tree-projection",
        title: "A site's tree gets {page}.md for listed pages with content, and llms-full.txt with absolute links",
        tags: ["markup", "structured-content", "lift", "markdown", "llms"]
    ) {
        func page(_ title: String, _ body: @escaping () -> [any HTMLNode]) -> Artifact {
            .document(HTMLDocument(attributes: .empty, head: [], body: [
                HTML.nav { HTML.a("/", ["class": "home"]) { HTML.text("Home") } },
                HTML.main(["id": "content"]) {
                    HTML.h1 { HTML.text(title) }
                    body()
                },
            ]))
        }

        var tree = ArtifactTree()
        try tree.add(page("Home") {
            [HTML.p { HTML.text("See the "); HTML.a("/offer/", ["class": "x"]) { HTML.text("offer") }; HTML.text(".") }]
        }, as: .document(.root))
        try tree.add(page("Offer") {
            [HTML.p { HTML.text("One to one.") }]
        }, as: .document(try SiteRoute(parsingPath: "/offer")))
        try tree.add(page("Hidden") {
            [HTML.p { HTML.text("Not listed.") }]
        }, as: .document(try SiteRoute(parsingPath: "/hidden")))
        try tree.add(.text("# Lift\n\n> A test site.\n\n## Pages\n\n- [Offer](https://lift.example/offer/)\n"), as: .text(StandardPath(rawPath: "llms.txt")))

        let directory = Site.Directory([LiftFixtureHome.self, LiftFixtureDocs.self])
        let reports = try tree.addMarkdownProjection(site: LiftFixtureHome.self, directory: directory, in: .public)

        try Expect.equal(
            reports.map(\.projection),
            [.project, .project, .unlisted],
            "lift.tree.projections"
        )
        try Expect.equal(
            tree.entries.map { $0.path.rendered(asRootPath: false) }.filter { $0.hasSuffix(".md") || $0.hasPrefix("llms") },
            ["llms.txt", "index.html.md", "offer/index.html.md", "llms-full.txt"],
            "lift.tree.paths"
        )
        try Expect.equal(
            String(decoding: try tree.bytes(for: .text(StandardPath(rawPath: "index.html.md"))), as: UTF8.self),
            "# Home\n\nSee the [offer](/offer/).\n",
            "lift.tree.page-md"
        )
        try Expect.equal(
            String(decoding: try tree.bytes(for: .text(StandardPath(rawPath: "llms-full.txt"))), as: UTF8.self),
            """
            # Lift

            > A test site.

            * * *

            Source: https://lift.example/

            # Home

            See the [offer](https://lift.example/offer/).

            * * *

            Source: https://lift.example/offer/

            # Offer

            One to one.

            """,
            "lift.tree.llms-full"
        )
        return []
    }
}

private enum LiftFixtureHome: Site.Declaring {
    static let host = "lift.example"
    static let home = Site.Page(LiftFixtureHome.self, path: [], title: "Home")
    static let offer = Site.Page(LiftFixtureHome.self, path: ["offer"], title: "Offer")
    static let hidden = Site.Page(LiftFixtureHome.self, path: ["hidden"], title: "Hidden", listing: .unlisted)
    static var pages: [Site.Page] { [home, offer, hidden] }
}

private enum LiftFixtureDocs: Site.Declaring {
    static let host = "docs.lift.example"
    static let home = Site.Page(LiftFixtureDocs.self, path: [], title: "Docs")
    static let basics = Site.Page(LiftFixtureDocs.self, path: ["basics"], title: "Basics")
    static var pages: [Site.Page] { [home, basics] }
}
