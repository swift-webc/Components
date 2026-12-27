import Constructors
import HTML
import Provenance

// What happens to an article after it is published. The article itself is
// not rewritten; an update stands under it with its own date and name.
//
// - new information, or a changed view: an `.addition`;
// - a mistake: put right in the article's own text, and a `.correction`
//   says what it was;
// - a typo or a dead link: fixed in place, no update, and no date moves.

public extension DocsCompendium {
    /// One dated, signed change to a published article.
    struct ArticleUpdate: Sendable {
        public enum Kind: String, CaseIterable, Sendable {
            /// Something new, under the article; its text stays.
            case addition
            /// A mistake put right in the text; the update says what it was.
            case correction

            /// How the feed and the page's history name it.
            public var change: Site.Revision.Kind {
                switch self {
                case .addition: .updated
                case .correction: .corrected
                }
            }
        }

        public let day: Day
        public let kind: Kind
        /// What it says, in a sentence: under its heading, in the feed and
        /// in the history.
        public let text: String
        public let authorship: Authorship
        /// The article's conclusion no longer stands as written: its top
        /// says so and leads here, for who never reaches the end.
        public let changesConclusion: Bool
        public let body: @Sendable () -> HTMLFragment

        public init(
            _ day: Day,
            _ kind: Kind,
            _ text: String,
            by authorship: Authorship,
            changesConclusion: Bool = false,
            body: @escaping @Sendable () -> HTMLFragment = { [] }
        ) {
            self.day = day
            self.kind = kind
            self.text = text
            self.authorship = authorship
            self.changesConclusion = changesConclusion
            self.body = body
        }

        /// Its anchor on the article's page. One update a day.
        public var anchor: String {
            "update-\(day.iso)"
        }
    }
}

public extension DocsCompendium.Article {
    /// When it last changed: its newest update, else nil. The page's
    /// `dateModified`; `day` stays its `datePublished`.
    var modified: DocsCompendium.Day? {
        updates.map(\.day).max()
    }
}

public extension DocsCompendium {
    /// `Article · 5 Jan 2026 · updated 9 Feb 2026`.
    static func dates(
        of article: Article,
        _ copy: Copy = .english
    ) -> String {
        copy.filled(copy.articleOn, ["date": article.day.label(copy)])
            + (article.modified.map { copy.filled(copy.articleUpdated, ["date": $0.label(copy)]) } ?? "")
    }

    /// The updates as the article's last section, oldest first; nil without
    /// any. `chapter(_:)` adds it; a site that renders an article's page
    /// itself places it.
    static func updates(
        of article: Article,
        _ copy: Copy = .english
    ) -> DocsSection? {
        guard !article.updates.isEmpty else { return nil }
        return DocsSection(
            id: "updates",
            title: copy.updates,
            summary: copy.updatesSummary,
            items: article.updates.map { update in
                DocsItem(
                    id: update.anchor,
                    title: copy.filled(update.kind == .correction ? copy.correction : copy.update, ["date": update.day.label(copy)]),
                    summary: update.text,
                    body: {
                        [HTML.p(["class": "wc-docs-note"]) { HTML.text(update.authorship.headline(copy.language)) }] + update.body()
                    }
                )
            }
        )
    }

    /// The line at the top once an update changed the conclusion: the
    /// newest that did; nil when none has.
    static func overturned(
        _ article: Article,
        _ copy: Copy = .english
    ) -> (any HTMLNode)? {
        article.updates.last { $0.changesConclusion }.map { update in
            HTML.div(["class": "wc-docs-stale"]) {
                HTML.strong { HTML.text(copy.filled(copy.concludesOtherwise, ["date": update.day.label(copy)])) }
                HTML.text(" " + update.text + " ")
                HTML.a("#" + update.anchor) { HTML.text(copy.toUpdate) }
            }
        }
    }

    /// The article's history, newest first: empty until it has an update,
    /// since its date is already under its title.
    internal static func history(
        of article: Article,
        _ copy: Copy
    ) -> [DocsRevision] {
        guard !article.updates.isEmpty else { return [] }
        func revision(
            _ day: Day,
            _ kind: Site.Revision.Kind,
            _ text: String
        ) -> DocsRevision {
            DocsRevision(date: day.partial, dateValue: day.iso, dateLabel: day.label(copy), kind: kind, text: text)
        }
        return article.updates.reversed().map { revision($0.day, $0.kind.change, $0.text) }
            + [revision(article.day, .published, article.page.summary ?? "")]
    }

    /// A post per update, leading to the update itself.
    internal var articleUpdatePosts: [FeedEntry] {
        articles.flatMap { article in
            article.updates.map { update in
                FeedEntry(
                    day: update.day,
                    change: update.kind.change,
                    kind: Self.articleKind,
                    recordKind: nil,
                    title: article.page.title,
                    href: article.page.href + "#" + update.anchor,
                    text: update.text,
                    comment: nil,
                    summary: article.page.summary,
                    by: [update.authorship.signature],
                    release: nil,
                    subjects: article.subjects,
                    records: article.pins.compactMap(\.record) + article.answers,
                    authorship: update.authorship.facet
                )
            }
        }
    }

    internal static func updateDiagnostics(
        of article: Article
    ) -> [String] {
        let days = article.updates.map(\.day)
        var problems: [String] = []
        if days != days.sorted() {
            problems.append("\(article.id): updates not oldest first")
        }
        if Set(days).count != days.count {
            problems.append("\(article.id): two updates on one day")
        }
        if let first = days.min(), first < article.day {
            problems.append("\(article.id): updated before it was published")
        }
        return problems
    }
}
