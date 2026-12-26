import Constructors
import Foundation
import HTML
import TestFlows
import WebComponents

/// Records, articles, pins, relations and the feed (`DocsCompendium`).
enum DocsCompendiumFlowSuite {
    typealias Compendium = DocsCompendium

    static func page(
        _ path: [String],
        _ title: String,
        _ summary: String? = nil
    ) -> Site.Page {
        Site.Page(host: "example.org", path: path, title: title, summary: summary)
    }

    static let first = Compendium.Day(2026, 1, 5)
    static let second = Compendium.Day(2026, 2, 9)
    static let craft = Compendium.Subject("craft", "Craft")

    static let method = Compendium.Record(
        id: "method",
        kind: .system,
        page: page(["systems", "method"], "The Method", "A method"),
        subjects: [craft],
        revisions: [
            .init(first, .published, "First version.", comment: "The Method, as a record.", by: ["Ada Author"]),
            .init(second, .revised, "The second chapter rewritten."),
        ],
        relations: [.init(.createdBy, "author"), .init(.teaches, "technique")],
        sections: []
    )

    static let author = Compendium.Record(
        id: "author",
        kind: .person,
        page: page(["people", "author"], "A. Author"),
        revisions: [.init(first, .published, "First version.")],
        sections: []
    )

    static let technique = Compendium.Record(
        id: "technique",
        kind: .topic,
        page: page(["topics", "technique"], "The technique"),
        subjects: [craft],
        revisions: [.init(first, .published, "First version.")],
        sections: []
    )

    static let reading = Compendium.Article(
        id: "reading",
        page: page(["articles", "reading"], "A reading", "What the method leaves out"),
        day: first,
        provenance: .agent(model: "Model", reviewedBy: nil),
        subjects: [craft],
        pins: [.init("method", at: first), .init("technique")],
        sections: []
    )

    static let compendium = Compendium(records: [method, author, technique], articles: [reading])

    static func text(
        _ category: DocsCategory
    ) -> String {
        category.sections.flatMap(\.items).map { $0.body().snippet() + " " + $0.summary }.joined(separator: "\n")
    }

    static let suite = TestSuite("docs-compendium", title: "Docs compendium", tests: [
        Test(
            "docs-compendium.derived",
            title: "relations read from both sides, articles are found from the records they pin, the feed is one entry per revision and article, newest first",
            tags: ["docs", "compendium"]
        ) {
            try Expect.equal(compendium.diagnostics, [], "compendium.sound")
            try Expect.equal(compendium.outgoing(of: method).map(\.record.id), ["author", "technique"], "compendium.outgoing")
            try Expect.equal(compendium.incoming(of: author).map { "\($0.relation.kind.inverse) \($0.record.id)" }, ["Created method"], "compendium.incoming")
            try Expect.equal(compendium.articles(pinning: "technique").map(\.id), ["reading"], "compendium.pinning")
            try Expect.equal(compendium.changes(to: method, since: first).map(\.text), ["The second chapter rewritten."], "compendium.changes")

            let feed = compendium.feed
            try Expect.equal(feed.count, 5, "feed.count")
            try Expect.equal(feed.first?.href, "/systems/method/", "feed.newest")
            try Expect.equal(feed.map(\.day), feed.map(\.day).sorted(by: >), "feed.order")
            try Expect.equal(feed.first { $0.kind == Compendium.articleKind }?.records ?? [], ["method", "technique"], "feed.article-records")
            try Expect.equal(feed.last { $0.href == "/systems/method/" }?.comment, "The Method, as a record.", "feed.comment")
            try Expect.equal(feed.last { $0.href == "/systems/method/" }?.by ?? [], ["Ada Author"], "feed.by")

            let unsound = Compendium(
                records: [
                    .init(id: "a", kind: .topic, page: page(["a"], "A"), revisions: [], relations: [.init(.about, "missing"), .init(.about, "a")], sections: []),
                ],
                articles: [
                    .init(id: "b", page: page(["b"], "B"), day: first, provenance: .person("P"), pins: [.init("a", at: second), .init("gone")], sections: []),
                    .init(id: "c", page: page(["c"], "C"), day: first, provenance: .person("P"), pins: [], sections: []),
                ]
            )
            try Expect.equal(
                unsound.diagnostics,
                [
                    "a: no revisions",
                    "a: relation to unknown record missing",
                    "a: relation to itself",
                    "b: pins a at 2026-02-09, which is not one of its revisions",
                    "b: pins unknown record gone",
                    "c: pins no record",
                ],
                "compendium.diagnostics"
            )
            return [.field("feed", "\(feed.count)")]
        },
        Test(
            "docs-compendium.pages",
            title: "a record's chapter draws and lists its relations and gives the articles on it one line; an article's chapter says what it pins and what changed since; the feed page carries every entry and facet",
            tags: ["docs", "compendium"]
        ) {
            let presentation = Compendium.Presentation(latestHref: "/latest/")

            let record = text(compendium.chapter(method, presentation))
            try Expect.true(record.contains("Created by"), "pages.relation")
            try Expect.true(record.contains("href=\"/people/author/\""), "pages.relation-link")
            try Expect.true(record.contains("class=\"wc-docs-graph__svg\""), "pages.graph")
            // the record, its two relations, and the article that pins it
            try Expect.equal(record.components(separatedBy: "class=\"wc-docs-graph__node").count - 1, 4, "pages.graph-nodes")
            try Expect.true(record.contains("wc-docs-graph__node--current"), "pages.graph-current")
            try Expect.true(record.contains("href=\"/articles/reading/\""), "pages.backlink")
            try Expect.true(record.contains("href=\"/latest/?record=method\""), "pages.backlink-feed")
            try Expect.equal(compendium.revisions(of: compendium.chapter(method)).map(\.text), ["The second chapter rewritten.", "First version."], "pages.revisions")

            let person = text(compendium.chapter(author, presentation))
            try Expect.true(person.contains("Created"), "pages.inverse")
            try Expect.true(person.contains("No article pins this record yet."), "pages.no-articles")

            let article = text(compendium.chapter(reading, presentation))
            try Expect.true(article.contains("Written by Model, not reviewed by a person"), "pages.provenance")
            try Expect.true(article.contains("as of 5 Jan 2026"), "pages.pin-day")

            // what a model did is named for what it was, behind the question mark
            let worded = Compendium.Provenance.person("P", ai: [.wording], note: "May contain errors.")
            try Expect.equal(worded.id, "assisted", "provenance.assisted")
            try Expect.equal(worded.label(), "Written by P · Written out with AI", "provenance.label")
            try Expect.equal(worded.explanation(), "The ideas and the framework are P's own; an AI model wrote them out as text. May contain errors.", "provenance.explanation")
            try Expect.equal(Compendium.Provenance.person("P").explanation(), nil, "provenance.person-silent")
            try Expect.true(Compendium.notice(.person("P")) == nil, "provenance.no-card")
            try Expect.equal(Compendium.notice(.person("P", ai: [.sources]))?.title, "Sources with AI help", "provenance.card-title")
            let made = [Compendium.made(worded)].snippet()
            try Expect.true(made.contains("<details") && made.contains("wrote them out as text"), "provenance.question-mark")
            let authored = Compendium.Record(id: "x", kind: .topic, page: page(["x"], "X"), revisions: [.init(first, .published, "First.")], provenance: worded, sections: [])
            try Expect.true(text(Compendium(records: [authored]).chapter(authored)).contains("Written by P"), "provenance.on-record")
            try Expect.equal(Compendium(records: [authored]).feed.first?.provenance, "assisted", "provenance.in-feed")

            // a chapter's links, and more sections after its own
            let linking = DocsCategory(id: "l", label: "L", description: "", href: "/l/", sections: [
                DocsSection(id: "s", title: "S", summary: "", items: [
                    DocsItem(id: "i", title: "I", summary: "", body: { [HTML.a("/a/") { HTML.text("a") }, HTML.a("/b/#x") { HTML.text("b") }, HTML.a("/a/") { HTML.text("again") }] }),
                ]),
            ])
            try Expect.equal(linking.linkedHrefs, ["/a/", "/b/#x"], "chapter.linked")
            try Expect.equal(linking.adding([DocsSection(id: "more", title: "More", summary: "", items: [])]).sections.map(\.id), ["s", "more"], "chapter.adding")
            // pinned at the first revision; the record was revised since
            try Expect.true(article.contains("The Method changed since."), "pages.stale")
            try Expect.true(article.contains("9 Feb 2026: The second chapter rewritten."), "pages.stale-what")
            try Expect.equal(article.components(separatedBy: "class=\"wc-docs-stale\"").count - 1, 1, "pages.stale-once")

            let dutch = text(compendium.chapter(reading, .init(copy: .dutch)))
            try Expect.true(dutch.contains("stand van 5 jan 2026"), "pages.dutch")

            // the markup without the printer's line breaks between tags and text
            func compact(
                _ html: String
            ) -> String {
                html.replacingOccurrences(of: ">\\s+", with: ">", options: .regularExpression)
                    .replacingOccurrences(of: "\\s+<", with: "<", options: .regularExpression)
            }
            let latest = compact(compendium.latestPage(title: "Latest", lead: "Everything").body.snippet())
            try Expect.equal(latest.components(separatedBy: "class=\"wc-feed__post\"").count - 1, 5, "pages.latest-entries")
            for facet in ["data-facet=\"kind\" data-value=\"system\"", "data-facet=\"kind\" data-value=\"article\"", "data-facet=\"subject\" data-value=\"craft\"", "data-facet=\"provenance\" data-value=\"agent\""] {
                try Expect.true(latest.contains(facet), "pages.facet \(facet)")
            }

            // a post: the signer's mark and name, their comment over what changed; unsigned ones carry the site's author
            try Expect.true(latest.contains("wc-feed__mark") && latest.contains(">AA<"), "pages.post-mark")
            try Expect.true(latest.contains(">Ada Author<"), "pages.post-name")
            try Expect.true(latest.contains("class=\"wc-feed__words\">The Method, as a record.<"), "pages.post-comment")
            try Expect.true(latest.contains("class=\"wc-feed__detail\">First version.<"), "pages.post-what-changed")
            try Expect.true(latest.contains(">The editors<"), "pages.post-unsigned")
            let signed = compact(compendium.latestPage(title: "Latest", lead: "Everything", .init(author: "Site Owner")).body.snippet())
            try Expect.true(signed.contains(">Site Owner<") && !signed.contains(">The editors<"), "pages.post-default-author")

            // from a record's page: that record alone
            try Expect.true(latest.contains("data-facet-row=\"record\"") && latest.contains("data-facet-name=\"method\""), "pages.record-facet")

            let home = compendium.latestSection(presentation, limit: 2).snippet()
            try Expect.equal(home.components(separatedBy: "class=\"wc-feed__post\"").count - 1, 2, "pages.home-limit")
            // two relations and the article's two pins
            try Expect.equal(home.components(separatedBy: "class=\"wc-docs-graph__edge").count - 1, 4, "pages.home-edges")
            return []
        },
    ])
}
