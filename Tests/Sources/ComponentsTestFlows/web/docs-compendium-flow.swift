import Constructors
import Foundation
import HTML
import Provenance
import References
import Research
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
        authorship: .ai(.init("Model"), checks: []),
        subjects: [craft],
        pins: [.init("method", at: first), .init("technique")],
        sections: []
    )

    static let compendium = Compendium(records: [method, author, technique], articles: [reading])

    // MARK: inquiries: one open, one answered by an entry, one by an article

    static let kindOf = Compendium.Inquiry.Category("method", "Method")
    static let ada = Authorship.by("Ada Author")
    static let model = Authorship.ai(.init("Model"), checks: [])
    static let long = String(repeating: "word ", count: 200) + "end."

    static func inquiry(
        _ id: String,
        _ status: Compendium.Inquiry.Status = .open,
        from: [String] = []
    ) -> Compendium.Inquiry {
        .init(
            id: id,
            page: page(["inquiries", id], "Is \(id) so?"),
            category: kindOf,
            why: "It decides what we do.",
            impact: id == "open" ? nil : .init(.high, "Decides the order."),
            opened: first,
            by: ada,
            status: status,
            subjects: [craft],
            about: ["technique"],
            prompted: [.init("method", at: first)],
            from: from
        )
    }

    static func entry(
        _ id: String,
        on inquiries: [String],
        assessed: Compendium.Assessment? = nil,
        _ text: String = "What it says."
    ) -> Compendium.InquiryEntry {
        .init(id: id, first, .reading, "Heading of \(id)", by: model, on: inquiries, rests: [.init("method")], assessed: assessed, [text])
    }

    static let asking = Compendium(
        records: [method, author, technique],
        articles: [
            .init(id: "essay", page: page(["articles", "essay"], "An essay", "In short: yes."), day: second, authorship: ada, pins: [.entry("checked")], answers: ["written"], sections: []),
        ],
        inquiries: [
            inquiry("open", from: ["checked"]),
            inquiry("answered", .closed(.init(second, by: "Ada Author", .answered(.entry("checked"))))),
            inquiry("written", .closed(.init(second, by: "Ada Author", .answered(.article("essay")), conclusion: "Yes, mostly."))),
        ],
        entries: [
            entry("draft", on: ["answered"]),
            entry("checked", on: ["answered", "written"], assessed: .init(by: "Ada Author", second), long),
        ]
    )

    /// The markup without the printer's line breaks between tags and text.
    static func compact(
        _ html: String
    ) -> String {
        html.replacingOccurrences(of: ">\\s+", with: ">", options: .regularExpression)
            .replacingOccurrences(of: "\\s+<", with: "<", options: .regularExpression)
    }

    static func text(
        _ category: DocsCategory
    ) -> String {
        category.sections.flatMap(\.items).map { $0.body().snippet() + " " + $0.summary }.joined(separator: "\n")
    }

    /// `text` with what stands above it and the headings.
    static func whole(
        _ category: DocsCategory
    ) -> String {
        ([category.notice().snippet()] + category.sections.map(\.title) + category.sections.flatMap(\.items).map(\.title) + [text(category)]).joined(separator: "\n")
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
                    .init(id: "b", page: page(["b"], "B"), day: first, authorship: .by("P"), pins: [.init("a", at: second), .init("gone")], sections: []),
                    .init(id: "c", page: page(["c"], "C"), day: first, authorship: .by("P"), pins: [], sections: []),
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
                    "c: pins nothing",
                ],
                "compendium.diagnostics"
            )
            return [.field("feed", "\(feed.count)")]
        },
        Test(
            "docs-compendium.updates",
            title: "an article's updates stand under it with date and name, move its modified date, enter the feed and its history; one that changes the conclusion is announced at the top",
            tags: ["docs", "compendium"]
        ) {
            func article(_ updates: [Compendium.ArticleUpdate]) -> Compendium.Article {
                .init(id: "essay", page: page(["articles", "essay"], "An essay", "What it argues"), day: first, authorship: ada, pins: [.init("technique")], sections: [], updates: updates)
            }
            let third = Compendium.Day(2026, 3, 1)
            let plain = Compendium(records: [technique], articles: [article([])])
            try Expect.equal(plain.chapter(article([])).subtitle ?? "", "Article · 5 Jan 2026", "updates.none-dates")
            try Expect.true(plain.revisions(of: plain.chapter(article([]))).isEmpty, "updates.none-history")
            try Expect.true(!plain.chapter(article([])).sections.contains { $0.id == "updates" }, "updates.none-section")

            let essay = article([
                .init(second, .correction, "The year was wrong.", by: ada),
                .init(third, .addition, "A new study says otherwise.", by: ada, changesConclusion: true, body: { [HTML.p { HTML.text("In detail.") }] }),
            ])
            let updated = Compendium(records: [technique], articles: [essay])
            let chapter = updated.chapter(essay)
            try Expect.equal(updated.diagnostics, [], "updates.sound")
            try Expect.equal(essay.modified, third, "updates.modified")
            try Expect.equal(chapter.subtitle ?? "", "Article · 5 Jan 2026 · updated 1 Mar 2026", "updates.dates")
            try Expect.equal(chapter.sections.last?.items.map(\.title) ?? [], ["Correction, 9 Feb 2026", "Update, 1 Mar 2026"], "updates.last-section")
            try Expect.true(text(chapter).contains("In detail."), "updates.body")
            let top = chapter.notice().snippet()
            try Expect.true(top.contains("The conclusion changed on 1 Mar 2026.") && top.contains("href=\"#update-2026-03-01\""), "updates.announced")
            try Expect.equal(updated.revisions(of: chapter).map(\.kind), [.updated, .corrected, .published], "updates.history")
            try Expect.equal(updated.feed.prefix(2).map(\.href), ["/articles/essay/#update-2026-03-01", "/articles/essay/#update-2026-02-09"], "updates.feed")

            let wrong = Compendium(records: [technique], articles: [article([.init(third, .addition, "B", by: ada), .init(.init(2025, 1, 1), .addition, "A", by: ada)])])
            try Expect.equal(wrong.diagnostics, ["essay: updates not oldest first", "essay: updated before it was published"], "updates.diagnostics")
            return [.field("updates", "\(essay.updates.count)")]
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
            try Expect.true(compendium.chapter(reading, presentation).notice().snippet().contains("Made by AI; not checked"), "pages.authorship")
            try Expect.true(article.contains("as of 5 Jan 2026"), "pages.pin-day")

            // who made it: a line under the title, names linked to their pages, the stages in a card
            let pages = Compendium(records: [
                .init(id: "ada", kind: .topic, page: page(["people", "ada"], "Ada Author"), revisions: [], portrait: "/ada.jpg", sections: []),
                .init(id: "x", kind: .topic, page: page(["x"], "X"), revisions: [.init(first, .published, "First.")], authorship: .init(idea: .by("Ada Author"), text: .ai(), note: "Two chapters are missing."), sections: []),
                .init(id: "y", kind: .topic, page: page(["y"], "Y"), revisions: [], authorship: .init(text: .ai(), renders: .init(of: "Ada Author")), sections: []),
                .init(id: "z", kind: .topic, page: page(["z"], "Z"), revisions: [], sections: []),
                .init(id: "w", kind: .topic, page: page(["w"], "W"), revisions: [], authorship: .by("Ben"), sections: []),
            ])
            let explained = Compendium.Presentation(authorshipHref: "/made/")
            func line(_ id: String) throws -> String {
                [try Expect.notNil(pages.byline(of: try Expect.notNil(pages.record(id), "byline.record"), explained), "byline.\(id)")].snippet()
            }
            let x = try line("x")
            try Expect.true(x.contains("Conceived by <a href=\"/people/ada/\">Ada Author</a>, written out by AI"), "byline.name-linked")
            try Expect.true(x.contains("src=\"/ada.jpg\""), "byline.portrait")
            for part in ["Idea", "Text", "Checked", "Not recorded", "Two chapters are missing."] {
                try Expect.true(x.contains(part), "byline.card \(part)")
            }
            try Expect.true(x.contains("href=\"/made/#composed\""), "byline.leads-to-its-kind")
            let y = try line("y")
            try Expect.true(y.contains("wc-docs-byline__rendering") && y.contains("who had no part in this text."), "byline.rendering-in-the-open")
            try Expect.true(try line("w").contains("Whether AI helped is not recorded."), "byline.unknown")
            try Expect.true(pages.byline(of: try Expect.notNil(pages.record("z"), "byline.z")) == nil, "byline.silent-without-record")
            let shown = try Expect.notNil(pages.record("x"), "byline.x")
            try Expect.true(pages.chapter(shown, explained).notice().snippet().contains("wc-docs-byline"), "byline.on-chapter")
            try Expect.equal(pages.feed.first?.authorship, "assisted", "authorship.in-feed")

            // the page that explains the labels: each kind with the pages it is true of
            let explainer = pages.authorshipPage(title: "How", lead: "Lead.", policy: [.init(id: "why", title: "Why", body: { [HTML.p { HTML.text("Because.") }] })], expected: { $0.id == "z" }, explained).body.snippet()
            for kind in Authorship.Kind.allCases {
                try Expect.true(explainer.contains("id=\"\(kind.id)\""), "explainer.anchor \(kind)")
            }
            func under(_ kind: Authorship.Kind) throws -> String {
                let from = try Expect.notNil(explainer.range(of: "id=\"\(kind.id)\""), "explainer.\(kind)").upperBound
                let to = explainer.range(of: "</dd>", range: from..<explainer.endIndex)?.lowerBound ?? explainer.endIndex
                return String(explainer[from..<to])
            }
            try Expect.true(try under(.composed).contains("One page: ") && under(.composed).contains("href=\"/x/\""), "explainer.composed")
            try Expect.true(try under(.rendered).contains("href=\"/y/\""), "explainer.rendered")
            try Expect.true(try under(.unrecorded).contains("href=\"/z/\"") && !under(.unrecorded).contains("/people/ada/"), "explainer.expected-only")
            try Expect.true(try under(.generated).contains("No page now."), "explainer.none")
            try Expect.true(explainer.contains("Of 2 pages it is not recorded whether AI helped."), "explainer.unknown")
            let policyAt = try Expect.notNil(explainer.range(of: "Because."), "explainer.policy").lowerBound
            let stagesAt = try Expect.notNil(explainer.range(of: "Three stages"), "explainer.stages").lowerBound
            try Expect.true(policyAt < stagesAt, "explainer.policy-first")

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

            let latest = compact(compendium.latestPage(title: "Latest", lead: "Everything").body.snippet())
            try Expect.equal(latest.components(separatedBy: "class=\"wc-feed__post\"").count - 1, 5, "pages.latest-entries")
            for facet in ["data-facet=\"kind\" data-value=\"system\"", "data-facet=\"kind\" data-value=\"article\"", "data-facet=\"subject\" data-value=\"craft\"", "data-facet=\"authorship\" data-value=\"agent\""] {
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
        Test(
            "docs-compendium.inquiries",
            title: "an inquiry shows its profile, its log of signed entries, and once closed its answer first with a link to the entry or article that gives it",
            tags: ["docs", "compendium"]
        ) {
            try Expect.equal(asking.diagnostics, [], "inquiries.sound")

            // open: a profile without a closing date, and no answer
            let open = asking.chapter(inquiry("open", from: ["checked"]))
            let openTop = compact(open.notice().snippet())
            try Expect.true(openTop.contains(">Open<") && openTop.contains("datetime=\"2026-01-05\""), "inquiries.open")
            try Expect.true(!openTop.contains(">Closed<") && !openTop.contains("wc-docs-answer"), "inquiries.open-no-answer")
            try Expect.true(openTop.contains(">Method<") && openTop.contains(">Not known yet<") && openTop.contains(">No entries<"), "inquiries.profile")
            try Expect.true(compact(text(open)).contains("Raised by") && compact(text(open)).contains("Came out of an entry on"), "inquiries.raised")

            // answered by an entry: its opening, cropped, and the way down to it
            let answered = asking.chapter(asking.inquiries[1])
            let top = compact(answered.notice().snippet())
            try Expect.equal(asking.conclusion(of: asking.inquiries[1])?.href, "#checked", "inquiries.answer-anchor")
            let cropped = asking.conclusion(of: asking.inquiries[1])?.text ?? ""
            try Expect.true(cropped.hasSuffix("word…") && cropped.count <= 421, "inquiries.answer-cropped")
            try Expect.true(top.contains("href=\"#checked\"") && top.contains(">Answered<") && top.contains("datetime=\"2026-02-09\""), "inquiries.closed")
            try Expect.true(top.contains("Decides the order.") && top.contains(">1 not assessed<"), "inquiries.impact")
            let log = answered.sections.first { $0.id == "log" }?.items ?? []
            // its card counts the log, not the page's headings
            try Expect.equal(answered.entryCount, 2, "inquiries.count")
            try Expect.equal(log.map(\.title), ["Heading of draft", "Heading of checked"], "inquiries.log")
            let chips = log.map { compact($0.notice().snippet()) }
            try Expect.true(chips[0].contains(">Not assessed<") && chips[0].contains("wc-docs-chip--model") && !chips[0].contains(">Answer<"), "inquiries.draft-chips")
            try Expect.true(chips[1].contains(">Answer<") && chips[1].contains("Assessed by Ada Author, 9 Feb 2026"), "inquiries.answer-chips")

            // answered by an article, in its own words
            let byArticle = asking.conclusion(of: asking.inquiries[2])
            try Expect.equal(byArticle?.text, "Yes, mostly.", "inquiries.answer-own-words")
            try Expect.equal(byArticle?.href, "/articles/essay/", "inquiries.answer-article")

            // the feed: opened, added, closed; the three levels
            let feed = asking.feed
            try Expect.equal(feed.filter { $0.kind == Compendium.inquiryKind }.count, 5, "inquiries.feed")
            try Expect.equal(feed.filter(\.closes).count, 2, "inquiries.feed-closed")
            try Expect.equal(Set(feed.compactMap(\.level)), [.record, .inquiry, .article], "inquiries.levels")
            let latest = compact(asking.latestPage(title: "Latest", lead: "").body.snippet())
            try Expect.true(latest.contains("data-facet=\"level\" data-value=\"inquiry\"") && latest.contains("closed an inquiry"), "inquiries.level-facet")

            // unsound: answers nobody assessed, or that are not on it; dropped without a reason
            let unsound = Compendium(
                records: [method, author, technique],
                articles: [.init(id: "essay", page: page(["articles", "essay"], "An essay"), day: second, authorship: ada, pins: [.entry("draft")], sections: [])],
                inquiries: [
                    inquiry("a", .closed(.init(second, by: "Ada Author", .answered(.entry("draft"))))),
                    inquiry("b", .closed(.init(second, by: "Ada Author", .answered(.entry("draft"))))),
                    inquiry("c", .closed(.init(second, by: "Ada Author", .answered(.article("essay"))))),
                    inquiry("d", .closed(.init(second, by: "Ada Author", .dropped))),
                    inquiry("e", .closed(.init(second, by: "Ada Author", .split))),
                ],
                entries: [entry("draft", on: ["a"])]
            )
            try Expect.equal(
                unsound.diagnostics,
                [
                    "essay: pins draft, which nobody has assessed",
                    "a: answered by draft, which nobody has assessed",
                    "b: answered by draft, which is not an entry on it",
                    "c: answered by essay, which does not say it answers it",
                    "d: dropped without saying why",
                    "e: split, but no inquiry came out of it",
                ],
                "inquiries.diagnostics"
            )
            return []
        },
        Test(
            "docs-compendium.index",
            title: "an overview in its own view: claims under their verdict with the evidence by name, works with the pages that use them; a catalogued work is cited by name with its card",
            tags: ["docs", "compendium", "citation"]
        ) {
            let paper = _TestRefs.beyond_cortisol
            let source = Compendium.Record(
                id: "talk",
                kind: .source,
                page: page(["sources", "talk"], "A talk"),
                revisions: [.init(first, .published, "First version.")],
                origin: .init(by: ["Ada Author"], year: 2019, form: "Video", url: "https://example.org/watch?v=1", details: ["Primary"]),
                sections: []
            )
            let entries: [Compendium.InquiryEntry] = [
                .init(id: "pro", first, .reading, "It held once", by: model, bears: [.supports("so")], cites: [.init(paper, at: "p. 9")], ["Text."]),
                .init(id: "con", first, .reading, "It failed once", by: model, bears: [.contradicts("so")], rests: [.init("talk")], ["Text."]),
            ]
            func claim(_ id: String) -> Compendium.Claim {
                .init(id: id, page: page(["claims", id], "It is \(id)."), category: kindOf, stated: first, by: ada, refutedBy: "One clear case.", about: id == "so" ? ["technique"] : [])
            }
            let site = Compendium(records: [method, author, technique, source], entries: entries, claims: [claim("so"), claim("bare")])
            try Expect.equal(site.diagnostics, [], "index.sound")

            // the works: the record and the paper, each with its page
            let works = site.works()
            try Expect.equal(works.map { $0.uses.map(\.href) }, [["/claims/so/"], ["/claims/so/"]], "index.uses")

            let list = compact([DocsHome(title: "Sources", tree: nil, treeLabel: "", blocks: site.homeBlocks([Compendium.Index.Works()])).element].snippet())
            for part in ["href=\"/sources/talk/\"", "href=\"\(paper.url)\"", "data-key-year=\"2019\"", "data-facet-kind=\"video\"", ">Used on 1 page<", ">2 of 2<", "data-register-search"] {
                try Expect.true(list.contains(part), "index.works \(part)")
            }
            // one topic is no choice
            try Expect.true(!list.contains("data-facet-topic"), "index.no-lone-filter")
            let row = list.components(separatedBy: "data-register-item").dropFirst().first ?? ""
            try Expect.equal(row.components(separatedBy: "data-key-year").count, 2, "index.key-once")

            // claims: open first, the evidence by name, no score
            let claims = compact([DocsHome(title: "Claims", tree: nil, treeLabel: "", blocks: site.homeBlocks([Compendium.Index.Claims()])).element].snippet())
            let (contested, undetermined) = (claims.range(of: ">Contested</h2>"), claims.range(of: ">Undetermined</h2>"))
            try Expect.true(contested != nil && undetermined != nil && contested!.lowerBound < undetermined!.lowerBound, "index.claims-order")
            try Expect.true(claims.contains("href=\"/claims/so/#pro\"") && claims.contains(">It failed once<"), "index.claims-evidence")
            try Expect.true(claims.contains("Nothing recorded for it."), "index.claims-empty-side")

            // on the claim: by name, a card, the place in it
            let chapter = site.chapter(site.claims[0])
            let resolved = CitationResolver.resolve(from: chapter.sections.flatMap(\.items).flatMap { $0.body() }, lexicon: .english)
            let html = resolved.body.snippet()
            try Expect.equal(resolved.references.count, 1, "index.reference-listed")
            try Expect.true(html.contains("wc-reference-preview--named") && compact(html).contains("wc-reference-preview__comment\">p. 9<"), "index.card-place")
            try Expect.true(html.contains(paper.shortName), "index.short-name")
            return [.field("short name", paper.shortName)]
        },
        Test(
            "docs-compendium.assess",
            title: "what nobody has assessed stands on one page, once each, where it matters most; a long log is one line in the contents; what qualifies a claim is shown with it; our own pages have cards",
            tags: ["docs", "compendium"]
        ) {
            let paper = _TestRefs.beyond_cortisol
            let entries: [Compendium.InquiryEntry] = [
                .init(id: "both", first, .reading, "Bears on two", by: model, bears: [.supports("minor"), .qualifies("major", "Only in part.")], cites: [.init(paper, at: "p. 9")], ["One.", "Two."]),
                .init(id: "own", first, .reading, "Rests on ours", by: model, bears: [.contradicts("minor")], rests: [.init("technique")], ["Text."]),
                .init(id: "done", first, .reading, "Read already", by: model, bears: [.supports("minor")], assessed: .init(by: "Ada Author", second), ["Text."]),
            ]
            func claim(_ id: String, _ level: Compendium.Inquiry.Impact.Level) -> Compendium.Claim {
                .init(id: id, page: page(["claims", id], "It is \(id)."), category: kindOf, impact: .init(level), stated: first, by: ada, refutedBy: "One clear case.")
            }
            let site = Compendium(records: [method, author, technique], entries: entries, claims: [claim("minor", .low), claim("major", .high)])
            try Expect.equal(site.diagnostics, [], "assess.sound")
            let presentation = Compendium.Presentation(assessHref: "/assess/")

            func home(_ blocks: any DocsCompendiumBlock...) -> String {
                compact([DocsHome(title: "T", tree: nil, treeLabel: "", blocks: site.homeBlocks(blocks, presentation)).element].snippet())
            }
            let sheet = home(Compendium.Index.Assess(key: "test"))
            try Expect.equal(sheet.components(separatedBy: "data-assess-entry=").count - 1, 2, "assess.once-each")
            try Expect.true(!sheet.contains("Read already"), "assess.done-gone")
            let (high, low) = (sheet.range(of: ">It is major.</h2>"), sheet.range(of: ">It is minor.</h2>"))
            try Expect.true(high != nil && low != nil && high!.lowerBound < low!.lowerBound, "assess.impact-first")
            try Expect.true(sheet.contains("data-facet-on=\"minor major\""), "assess.facet")
            try Expect.true(sheet.contains("wc-reference-preview--named") && sheet.contains("data-hover-preview"), "assess.cards")
            try Expect.true(!sheet.contains("#ref-"), "assess.no-dead-anchor")

            let list = home(Compendium.Index.Claims())
            try Expect.true(list.contains("__side--qualifies") && list.contains("href=\"/claims/major/#both\""), "index.qualifies")
            try Expect.true(list.contains("href=\"/assess/?on=major\""), "index.to-assess")

            let chapter = site.chapter(site.claims[0], presentation)
            let contents = chapter.navigation.roots.flatMap { [$0.path] + $0.children.map(\.path) }.compactMap { $0 }
            try Expect.true(contents.contains("#log") && !contents.contains("#both"), "contents.log-one-line")
            try Expect.true(chapter.items.contains { $0.id == "both" }, "contents.entry-still-there")
            let body = compact(chapter.items.flatMap { $0.body() }.snippet())
            try Expect.true(body.contains("data-hover-preview") && body.contains("href=\"/topics/technique/\""), "cards.own-record")
            return [.field("rows", "2")]
        },
        Test(
            "docs-compendium.claims",
            title: "a claim's verdict comes from an assessed reconciliation and never from counting; evidence stands for and against, and newer evidence puts the verdict out of date",
            tags: ["docs", "compendium"]
        ) {
            typealias Claim = Compendium.Claim
            let read = Compendium.Assessment(by: "Ada Author", second)
            let later = Compendium.Day(2026, 3, 1)
            func evidence(_ id: String, _ ties: [Compendium.Evidence], day: Compendium.Day = first, assessed: Compendium.Assessment? = read, on inquiries: [String] = []) -> Compendium.InquiryEntry {
                .init(id: id, day, .finding, "Heading of \(id)", by: model, on: inquiries, bears: ties, cites: [.init("Author (2003): A paper", url: "https://example.org/paper", at: "p. 9")], assessed: assessed, ["Text of \(id)."])
            }
            func weighing(_ outcome: Claim.Reconciliation.Outcome, _ weighs: [String], assessed: Compendium.Assessment? = read) -> Claim.Reconciliation {
                .init(id: "weighing", second, outcome, by: ada, weighs: weighs, assessed: assessed, ["The one against is weaker."])
            }
            func claim(_ id: String, _ weighings: [Claim.Reconciliation] = [], answers: [String] = []) -> Claim {
                .init(id: id, page: page(["claims", id], "It is \(id)."), category: kindOf, stated: first, by: ada, expected: .implausible, refutedBy: "One clear case.", subjects: [craft], about: ["technique"], answers: answers, reconciliations: weighings)
            }
            func site(_ claims: [Claim], _ entries: [Compendium.InquiryEntry], _ inquiries: [Compendium.Inquiry] = []) -> Compendium {
                .init(records: [method, author, technique], inquiries: inquiries, entries: entries, claims: claims)
            }
            let both = [evidence("pro", [.supports("so"), .contradicts("rival")]), evidence("con", [.contradicts("so", "It fails here.")])]

            // no verdict by counting: one side stays undetermined, two are contested
            let raw = site([claim("so"), claim("rival")], both + [evidence("more", [.supports("so")])])
            try Expect.equal(raw.diagnostics, [], "claims.sound")
            try Expect.equal(raw.claims.map(raw.verdict), [.contested, .undetermined], "claims.unweighed")
            // a reconciliation nobody assessed gives none either
            let draft = site([claim("so", [weighing(.supported, ["pro", "con"], assessed: nil)])], [both[1], evidence("pro", [.supports("so")])])
            try Expect.equal(draft.verdict(of: draft.claims[0]), .contested, "claims.draft-weighing")

            // assessed: the verdict, on top, with the way to how it was weighed
            let question = inquiry("asked", .closed(.init(later, by: "Ada Author", .answered(.claim("so")))))
            let held = site([claim("so", [weighing(.supported, ["pro", "con"])], answers: ["asked"]), claim("rival")], both, [question])
            try Expect.equal(held.diagnostics, [], "claims.settled-sound")
            try Expect.equal(held.verdict(of: held.claims[0]), .supported, "claims.supported")
            let chapter = held.chapter(held.claims[0])
            let top = compact(chapter.notice().snippet())
            try Expect.true(top.contains(">Supported<") && top.contains("href=\"#weighing\"") && top.contains(">Implausible<") && top.contains("One clear case."), "claims.top")
            try Expect.true(!top.contains("Out of date"), "claims.current")
            try Expect.equal(chapter.sections.map(\.id), ["why-it-matters", "reconciliation", "evidence", "log", "ties"], "claims.sections")
            let body = compact(text(chapter))
            let (pro, con) = (body.range(of: "wc-docs-evidence__side--supports"), body.range(of: "wc-docs-evidence__side--contradicts"))
            try Expect.true(pro != nil && con != nil && pro!.lowerBound < con!.lowerBound && body.contains(">It fails here.<"), "claims.board")
            // what it rests on outside the site, linked, with the page
            try Expect.true(body.contains("href=\"https://example.org/paper\"") && body.contains("p. 9"), "claims.cites")
            // one finding, two ties: it says so on either claim
            try Expect.true(body.contains("Contradicts") && body.contains("href=\"/claims/rival/#pro\""), "claims.both-ways")
            // the inquiry it answers, and the record it is about, name it with its verdict
            let asked = held.chapter(question)
            try Expect.true(compact(asked.notice().snippet()).contains("href=\"/claims/so/\"") && asked.sections.contains { $0.items.contains { $0.id == "expected-answers" } }, "claims.inquiry")
            try Expect.true(compact(text(held.chapter(technique))).contains("href=\"/claims/so/\""), "claims.record")

            // newer evidence: the verdict stays, marked
            let shaken = site(held.claims, both + [evidence("new", [.qualifies("so")], day: later, assessed: .init(by: "Ada Author", later))], [question])
            try Expect.equal(shaken.diagnostics, [], "claims.shaken-sound")
            try Expect.true(compact(shaken.chapter(shaken.claims[0]).notice().snippet()).contains("Out of date: 1 newer"), "claims.outdated")

            // the feed and the home
            try Expect.equal(held.feed.filter { $0.kind == Compendium.claimKind }.count, 3, "claims.feed")
            try Expect.true(held.feed.contains { $0.kind == Compendium.entryKind && $0.level == .claim }, "claims.feed-level")
            let home = DocsHome(title: "Home", tree: nil, treeLabel: "", blocks: held.homeBlocks([Compendium.Home.Inquiries(page(["inquiries"], "Inquiries")), Compendium.Home.Claims(page(["claims"], "Claims"))]))
            let front = compact([home.element].snippet())
            try Expect.true(front.contains(">Settled 1<"), "claims.home")
            // each block's tabs choose for that block alone
            try Expect.equal(Set(front.components(separatedBy: "type=\"radio\" name=\"").dropFirst().map { $0.prefix { $0 != "\"" } }).count, 2, "claims.home-groups")

            // unsound: evidence left out, nothing behind it, drafts weighed, an answer that is not settled
            let unsound = site(
                [
                    claim("so", [weighing(.refuted, ["pro"])], answers: ["asked"]),
                    claim("rival", answers: ["other"]),
                ],
                [evidence("pro", [.supports("so"), .supports("gone")], assessed: nil), both[1]],
                [inquiry("other", .closed(.init(later, by: "Ada Author", .answered(.claim("rival")))))]
            )
            try Expect.equal(
                unsound.diagnostics,
                [
                    "other: answered by rival, which is not settled",
                    "so: answers unknown inquiry asked",
                    "weighing: assessed, but weighs pro, which nobody has assessed",
                    "weighing: leaves out con, which was there",
                    "weighing: finds it refuted with nothing against it",
                    "pro: bears on unknown claim gone",
                ],
                "claims.diagnostics"
            )
            return []
        },
        Test(
            "docs-compendium.home",
            title: "a home is the blocks a site declares, in its order, filled from the compendium or by a type of the site's own; empty ones are left out, each kind's sheet comes once",
            tags: ["docs", "compendium", "home"]
        ) {
            typealias Home = Compendium.Home
            let systems = page(["systems"], "Systems")
            let topics = page(["topics"], "Topics")
            let blocks = asking.homeBlocks([
                Home.Beside([Home.Fixed(DocsHome.Resume(.english(.init(key: "k")))), Home.Latest(page(["latest"], "Latest"), limit: 3)]),
                Home.Shelf(.system, systems),
                Home.Coverage(.topic, topics),
                Home.People(page(["people"], "People")),
                Home.Newest(.source, page(["sources"], "Sources")),
                Home.Inquiries(page(["inquiries"], "Inquiries"), entries: 1),
                Home.Articles(page(["articles"], "Articles")),
                Home.Graph(page(["graph"], "Graph")),
                Count(),
                Count(),
            ])
            let kinds = blocks.map { String(describing: type(of: $0)) }
            // no sources here: that block is left out
            try Expect.equal(kinds, ["Strip", "Shelf", "Matrix", "Badges", "Threads", "Dated", "Pointer", "Tally", "Tally"], "home.order")
            let parts = DocsHome.parts(of: blocks)
            // the strip's two included, the site's own kind once
            try Expect.equal(parts.stylesheets.count, 10, "home.sheets-once")
            try Expect.equal(parts.scripts.count, 1, "home.scripts")

            let home = DocsHome(title: "Home", tree: nil, treeLabel: "", blocks: blocks)
            let html = compact([home.element].snippet())
            try Expect.equal(html.components(separatedBy: "wc-docs-home-feed__item").count - 1, 3, "home.feed-limit")
            try Expect.true(html.contains("href=\"/topics/technique/\"") && html.contains("A. Author"), "home.shelf")
            try Expect.equal(html.components(separatedBy: "wc-docs-home-matrix__mark").count - 1, 1, "home.matrix")
            try Expect.true(html.contains(">Open 1<") && html.contains(">Recent 3<") && html.contains(">Closed 2<"), "home.views")
            try Expect.true(html.contains(">Yes, mostly.<") && html.contains("href=\"/inquiries/answered/#checked\"") && html.contains(">1 earlier entry<"), "home.threads")
            try Expect.true(html.contains(">3 pages<"), "home.own-block")
            return []
        },
        Test(
            "docs-compendium.home-stages",
            title: "decisions on a home: what still waits comes first, with who it waits for; dated records link to the feed of their kind",
            tags: ["docs", "compendium", "home"]
        ) {
            typealias Home = Compendium.Home
            func decision(_ id: String, _ stage: Compendium.Stage, _ day: Compendium.Day) -> Compendium.Record {
                .init(id: id, kind: .decision, page: page(["decisions", id], "On \(id)", "Why \(id)"), stage: stage, decides: ["Ada"], revisions: [.init(day, .published, "First version.")], sections: [])
            }
            let decided = Compendium(records: [decision("old", .decided, first), decision("new", .decided, second), decision("waiting", .proposed, first)])
            let index = page(["decisions"], "Decisions")
            let blocks = decided.homeBlocks([Home.Standing([.decision], index), Home.Pages([.decision], index), Home.Written(.decision, title: "Written", limit: 2)], .init(latestHref: "/latest/"))
            let html = blocks.map { compact([$0.element].snippet()) }
            try Expect.equal(html.count, 3, "stages.blocks")
            func order(_ html: String) -> [String] {
                html.components(separatedBy: "href=\"/decisions/").dropFirst().map { String($0.prefix { $0 != "/" }) }
            }
            try Expect.equal(order(html[0]), ["waiting", "new", "old"], "stages.open-first")
            try Expect.true(html[0].contains("Ada decides") && html[0].components(separatedBy: "Ada decides").count == 2, "stages.waits-for")
            try Expect.equal(order(html[1]), ["old", "new", "waiting"], "stages.pages-as-declared")
            try Expect.equal(order(html[2]), ["new", "waiting"], "stages.newest")
            try Expect.true(html[2].contains("/latest/?kind=decision"), "stages.feed-of-kind")

            // pinned pages in the site's order, one not in the build left out; a section's list never holds its own index
            let away = page(["decisions", "away"], "Away")
            let own = page(["decisions", "waiting"], "On waiting")
            let pinned = decided.homeBlocks([Home.Pinned("Pinned", [.init(own, "Read first"), .init(away), .init(page(["decisions", "old"], "On old"))]), Home.Pinned("None", [.init(away)]), Home.Pages([.decision], own, title: "Others")])
            let shown = pinned.map { compact([$0.element].snippet()) }
            try Expect.equal(shown.count, 2, "pinned.empty-left-out")
            try Expect.equal(order(shown[0]), ["waiting", "old"], "pinned.order")
            try Expect.true(shown[0].contains("Read first"), "pinned.reason")
            // the heading's link to the section, then the others
            try Expect.equal(order(shown[1]), ["waiting", "old", "new"], "pages.titled")

            let portrait = DocsHome.Badges(.init("People"), items: [.init(.init("Ada Lovelace", portrait: "/ada.jpg"), href: "/ada/"), .init(.init("Bob Stone"), href: "/bob/")])
            let people = compact([portrait.element].snippet())
            try Expect.true(people.contains("src=\"/ada.jpg\"") && people.contains(">BS<") && !people.contains(">AL<"), "people.portrait")

            var head = DocsPageHead(href: "/a/", label: "A", kind: .chapter, origin: "https://docs.example.com", siteName: "Docs", language: "en", publisher: "Example")
            try Expect.true(head.structuredData[0].contains("\"author\":{\"@type\":\"Organization\""), "author.publisher")
            head.author = .init("Ada Lovelace", url: "https://docs.example.com/ada/", role: "Editor")
            try Expect.true(head.structuredData[0].contains("\"author\":{\"@type\":\"Person\",\"jobTitle\":\"Editor\",\"name\":\"Ada Lovelace\"") && head.structuredData[0].contains("\"publisher\":{\"@type\":\"Organization\""), "author.person")
            return []
        },
        Test(
            "docs-compendium.graph-page",
            title: "the graph page draws every tied page, and carries what its script needs to filter by kind and focus on one",
            tags: ["docs", "compendium", "graph"]
        ) {
            let html = compact(asking.graphPage(title: "Graph", lead: "", hidden: [.person]).body.snippet())
            let graph = try Expect.notNil(asking.connected, "graph.connected")
            try Expect.equal(html.components(separatedBy: "data-node=").count - 1, graph.nodes.count, "graph.nodes")
            try Expect.equal(html.components(separatedBy: "data-from=").count - 1, graph.edges.count, "graph.edges")
            try Expect.true(html.contains("data-graph-kind=\"person\" aria-pressed=\"false\"") || html.contains("aria-pressed=\"false\" class=\"wc-feed__chip\" data-graph-kind=\"person\""), "graph.hidden-kind")
            try Expect.true(html.contains("<option value=\"technique\">"), "graph.focus")
            // elsewhere the drawing carries none of it
            let figure = compact([try Expect.notNil(asking.relationsFigure(), "graph.figure")].snippet())
            try Expect.true(!figure.contains("data-node="), "graph.plain")
            return []
        },
        Test(
            "docs-compendium.studies",
            title: "a study has a page with its phase, its plan and what could come out; it is found from the inquiry and the claim it serves, never decides either, and closes only on evidence that is really there",
            tags: ["docs", "compendium", "studies"]
        ) {
            let day = "2026-01-05"
            let digest: ContentDigest = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
            let plan = Study.Plan(
                question: "What has been counted?",
                measures: [.init("comparisons", how: "Counted by hand.", role: .primary), .init("designs", how: "Listed.")],
                units: "published papers",
                stops: "When all are read.",
                analysis: "A map.",
                particulars: [.init(.search, "Two databases."), .init(.inclusion, "Own data only.")],
                outcomes: [
                    .init("o.yes", when: "All find it.", means: "There is evidence.", bears: [.init("so", .supports)]),
                    .init("o.no", when: "None finds it.", means: "It goes against us.", bears: [.init("so", .contradicts)]),
                ]
            )
            func held(
                _ addresses: [Study.Address] = [.inquiry("asked"), .claim("so")],
                frozen: Bool = false,
                closing: Study.Closing? = nil,
                cited: Bool = true,
                hidden: Bool = false
            ) -> Compendium.StudyPage {
                let done = closing != nil
                return .init(
                    page: page(["studies", "count"], "What was counted", "A review"),
                    study: Study(
                        id: "study-count", title: "What was counted", addresses: addresses, design: .scopingReview, data: .published, instruments: [.search],
                        known: "One paper.", interest: "We sell lessons.", plan: plan,
                        frozen: frozen || done ? .init(on: "2026-01-06", by: "Ada Author", digest: plan.digest) : nil,
                        gathering: done ? .init(from: "2026-01-07", until: "2026-01-08", count: 1, lost: [.init(2, "Not about dogs.")], appraisals: ["ap.one"]) : nil,
                        result: done ? .init(on: "2026-01-09", outcomes: ["o.no"], summary: "Nobody found it.", estimates: [.init("comparisons", 1, unit: "paper", cases: 1, spread: .none(reason: "A count."))], gaps: [.init("gap.pets", "No pets.", fill: .beforeAfter, inquiry: "asked")], dataset: .init("the list", digest: digest), analysis: .init("the script", digest: digest)) : nil,
                        ending: closing.map(Study.Ending.closed),
                        provenance: .init(.human("Ada Author"), date: day),
                        review: done ? [.init(.agreed, by: "Ada Author", date: "2026-01-10")] : []
                    ),
                    by: ada,
                    works: cited ? [Paper.one] : [],
                    subjects: [craft],
                    visibility: hidden ? [] : DocsVisibility.live
                )
            }
            let notebook = Notebook(
                findings: [.init(id: "f.one", source: "a.paper", title: "T", claim: "C", quote: .init("We counted nine."), locator: "p. 4", basis: .scholarly, provenance: .init(.human("Ada Author"), date: day))],
                appraisals: [.init(id: "ap.one", work: "a.paper", read: .full, design: .cohort, sample: .init(9, "dogs"), outcomes: [.init("count", .noneShown, findings: ["f.one"])], limits: ["Small."], provenance: .init(.human("Ada Author"), date: day))]
            )
            let weighing = Compendium.Claim.Reconciliation(id: "weighing", second, .refuted, by: ada, weighs: ["found"], assessed: .init(by: "Ada Author", second), ["It goes against us."])
            func site(
                _ studies: [Compendium.StudyPage],
                weighed: Bool = false
            ) -> Compendium {
                .init(
                    records: [method, author, technique],
                    inquiries: [inquiry("asked")],
                    entries: weighed ? [.init(id: "found", second, .finding, "Nobody found it", by: ada, on: ["asked"], bears: [.contradicts("so")], assessed: .init(by: "Ada Author", second), ["None."])] : [],
                    claims: [.init(id: "so", page: page(["claims", "so"], "It is so."), category: kindOf, stated: first, by: ada, refutedBy: "One clear case.", reconciliations: weighed ? [weighing] : [])],
                    studies: studies,
                    research: notebook
                )
            }

            // planned: the phase, the draft, what could come out for the claim
            let planned = site([held()])
            try Expect.equal(planned.diagnostics, [], "studies.sound")
            let html = compact(whole(planned.chapter(planned.studies[0])))
            try Expect.true(html.contains("aria-current=\"step\"") && html.contains("The plan is a draft"), "studies.phase")
            for text in ["What has been counted?", "Two databases.", "All find it.", "Contradicts", "We sell lessons.", "One paper.", "where the gaps are", "How large an effect is", "href=\"/claims/so/\""] {
                try Expect.true(html.contains(text), "studies.page: \(text)")
            }
            try Expect.true(!html.contains("id=\"result\""), "studies.no-result-yet")

            // found from what it serves; it decides nothing
            for chapter in [planned.chapter(planned.inquiries[0]), planned.chapter(planned.claims[0])] {
                let text = compact(whole(chapter))
                try Expect.true(text.contains("Studies on this") && text.contains("href=\"/studies/count/\""), "studies.on-\(chapter.id)")
            }
            try Expect.equal(planned.verdict(of: planned.claims[0]), .undetermined, "studies.no-verdict")
            let without = site([])
            try Expect.true(!compact(whole(without.chapter(without.claims[0]))).contains("Studies on this"), "studies.quiet")

            // the feed: a post per dated step, on a level of its own
            let frozen = site([held(frozen: true)])
            try Expect.equal(frozen.feed.filter { $0.kind == Compendium.studyKind }.map(\.step), [.frozen, .planned], "studies.feed")
            try Expect.equal(frozen.feed.first { $0.step == .frozen }?.level, .study, "studies.level")
            try Expect.true(compact(frozen.postFeed().node().snippet()).contains("froze a study"), "studies.feed-words")

            // closed: the result, the gap and what followed
            let closing = Study.Closing(on: "2026-02-10", by: "Ada Author", entries: ["found"], weighed: [.init("so", in: "weighing")], consequences: [.inquiryOpened("asked")])
            let closed = site([held(closing: closing)], weighed: true)
            try Expect.equal(closed.diagnostics, [], "studies.closed-sound")
            let ended = compact(whole(closed.chapter(closed.studies[0])))
            for text in ["Nobody found it.", "No pets.", "Now an inquiry", "2: Not about dogs.", "href=\"/claims/so/#weighing\"", "Inquiry opened", "The studies it rests on", "9 dogs", "No difference shown", "We counted nine.", "(p. 4)", "Small.", "Nine dogs counted", "href=\"https://example.org/paper\""] {
                try Expect.true(ended.contains(text), "studies.closed: \(text)")
            }

            // a study that is read is cited: on its page, and among the works
            try Expect.equal(closed.works().map(\.uses.count), [1], "studies.works")
            let uncited = site([held(closing: closing, cited: false)], weighed: true).diagnostics
            try Expect.equal(uncited, ["study-count: rests on a.paper, which it does not hold as a work"], "studies.uncited")

            // ids that lead nowhere, and evidence that is not there
            let lost = site([held([.inquiry("nowhere"), .claim("so")])]).diagnostics
            try Expect.true(lost.contains("study-count: serves unknown inquiry nowhere"), "studies.unknown-inquiry")
            let hollow = site([held(closing: closing)]).diagnostics
            try Expect.true(hollow.contains("study-count: entered as unknown entry found") && hollow.contains("study-count: weighed in weighing, which so does not have"), "studies.hollow")
            // Research's own rules count here too
            let loose = site([held([])]).diagnostics
            try Expect.true(loose.contains("study-count: serves no inquiry or claim"), "studies.rules")
            // hidden from a build, it is gone from what it serves
            let hidden = site([held(hidden: true)]).visible(in: .public)
            try Expect.true(hidden.studies.isEmpty && !compact(whole(hidden.chapter(hidden.claims[0]))).contains("Studies on this"), "studies.hidden")
            return []
        },
    ])
}

/// A published study, as a catalogue holds it.
private enum Paper: String, CaseIterable, Codable, ReferenceProviding {
    case one

    var public_name_or_id: String {
        "a.paper"
    }

    var data: ReferenceData {
        ReferenceData(title: "Nine dogs counted", location: .web("https://example.org/paper"), kind: .article, channel: .scholarly)
    }
}

/// A block and what fills it, as a site would add its own.
private struct Tally: DocsHomeBlock {
    let text: String

    var element: any HTMLNode {
        HTML.p { HTML.text(text) }
    }
}

private struct Count: DocsCompendiumBlock {
    func block(
        from compendium: DocsCompendium,
        _ presentation: DocsCompendium.Presentation
    ) -> (any DocsHomeBlock)? {
        Tally(text: "\(compendium.records.count) pages")
    }
}
