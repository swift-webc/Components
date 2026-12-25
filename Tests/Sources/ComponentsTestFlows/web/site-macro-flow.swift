import DSL
import SiteMacros
import TestFlows
import Version
import WebComponents
import Primitives

enum FixtureSites {}

extension FixtureSites {
    @Site("feeds.example")
    enum feeds {
        @Index(title: "Feeds", listing: .unlisted)
        static var home: Site.Page
    }

    @Site("fixture.example")
    enum shop {
        @Index(title: "Shop")
        static var home: Site.Page

        @Section(title: "Offer", summary: "What we offer")
        enum offer {
            @Page(title: "Consult")
            static var consult: Site.Page

            @Page("private-lesson", title: "Private lesson")
            static var privateLesson: Site.Page

            @Section(title: "Courses")
            enum group_courses {
                @Page(title: "Puppy course")
                static var puppyCourse: Site.Page
            }
        }

        @Page(title: "Contact", published: "2026-05-01", modified: "2026-06-02")
        static var contact: Site.Page

        @Page(title: "Specimen", audience: .internal)
        static var specimen: Site.Page

        @Page(title: "Prices", file: .text(.html))
        static var prices: Site.Page

        @Page(title: "Receipt", listing: .unlisted, file: .text(.html))
        static var receipt: Site.Page
    }
}

enum SiteMacroFlowSuite: TestFlowRegistry {
    static let title = "Site macros"

    static let flows: [TestFlow] = [
        TestFlow(
            "docs-revisions",
            title: "a page's history from the release notes: newest first, its first addition is its publication",
            tags: ["site", "docs"]
        ) {
            typealias Shop = FixtureSites.shop
            func note(_ patch: Int, _ day: Int, _ changes: [DocsReleaseNotesPage.Change]) throws -> DocsReleaseNotesPage.Entry {
                try .init(
                    version: .init(major: 0, minor: 1, patch: patch),
                    date: try PartialDate(year: 2026, month: 5, day: day),
                    title: "Release \(patch)",
                    summary: "",
                    changes: changes
                )
            }
            let notes = [
                try note(2, 9, [
                    .init(mutation: .changed, text: "C", affects: [.topic(Shop.contact, "hours"), .page(Shop.home)], by: ["anna"]),
                    .init(mutation: .added, text: "D", affects: [.page(Shop.contact)]),
                    .init(mutation: .changed, text: "E", affects: [.site]),
                ]),
                try note(1, 2, [
                    .init(mutation: .added, text: "A", affects: [.page(Shop.contact)]),
                    .init(mutation: .removed, text: "B", affects: [.page(Shop.contact)]),
                ]),
            ]
            let history = DocsRevision.history(of: Shop.contact, in: notes, releaseNotesHref: "/notes/")
            try Expect.equal(history.map(\.text), ["D", "C", "B", "A"], "docs-revisions.order")
            try Expect.equal(history.map(\.kind.rawValue), ["expanded", "revised", "revised", "published"], "docs-revisions.kinds")
            try Expect.equal(history[1].topics, ["hours"], "docs-revisions.topics")
            try Expect.equal(history[1].by, ["anna"], "docs-revisions.by")
            try Expect.equal(history.map(\.dateValue), ["2026-05-09", "2026-05-09", "2026-05-02", "2026-05-02"], "docs-revisions.dates")
            try Expect.true(history[0].releaseHref?.hasPrefix("/notes/#release-") == true, "docs-revisions.release")
            return []
        },
        TestFlow(
            "site-macros",
            title: "@Site derives routes from member names and nesting",
            tags: [
                "site",
                "macros",
            ]
        ) {
            typealias Shop = FixtureSites.shop

            try Expect.equal(Shop.host, "fixture.example", "site-macros.host")
            try Expect.equal(
                Shop.pages.map(\.href),
                [
                    "/",
                    "/offer/",
                    "/offer/consult/",
                    "/offer/private-lesson/",
                    "/offer/group-courses/",
                    "/offer/group-courses/puppy-course/",
                    "/contact/",
                    "/specimen/",
                    "/prices.html",
                    "/receipt.html",
                ],
                "site-macros.routes"
            )
            try Expect.equal(Shop.offer.index.summary, "What we offer", "site-macros.section-index")
            try Expect.equal(Shop.specimen.audience, .internal, "site-macros.audience")
            try Expect.equal(Shop.prices.href, "/prices.html", "site-macros.file")
            try Expect.equal(Shop.prices.identifier.rawValue, "prices", "site-macros.file-identifier")
            try Expect.equal(Shop.contact.audience, .everyone, "site-macros.audience-default")
            try Expect.equal(Shop.contact.dates, .init(published: "2026-05-01", modified: "2026-06-02"), "site-macros.dates")
            try Expect.equal(Shop.prices.dates.last, nil, "site-macros.dates-default")
            try Expect.equal(Shop.receipt.listing, .unlisted, "site-macros.listing")
            try Expect.equal(Shop.receipt.href, "/receipt.html", "site-macros.listing-with-file")
            try Expect.equal(Shop.contact.listing, .listed, "site-macros.listing-default")
            try Expect.equal(FixtureSites.feeds.home.listing, .unlisted, "site-macros.index-listing")
            try Expect.equal(Shop.offer.group_courses.puppyCourse.title, "Puppy course", "site-macros.nested-page")
            try Expect.equal(
                try Shop.pageTree().children.map(\.identifier.rawValue),
                ["offer", "contact", "specimen", "prices", "receipt"],
                "site-macros.tree"
            )

            let link = StructuredContent.prose("Book a \(link: "consult", to: Shop.offer.consult).")
            guard case .paragraph(let inlines) = link,
                  case .link(.page(let key, _), _) = inlines[1]
            else {
                throw TestFlowAssertionFailure(label: "site-macros.link", message: "expected a page link")
            }
            try Expect.equal(key.rawValue, "fixture.example/offer/consult", "site-macros.link-key")

            return [
                .field("pages", "\(Shop.pages.count)"),
            ]
        },
    ]
}
