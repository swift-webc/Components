import Constructors
import CSS
import HTML
import Primitives

/// A compendium as docs pages: a chapter per record and per article, with
/// what is derived written into them, and the feed.
///
/// A site maps its records to `DocsCategory`s with `chapter(_:)`, gives the
/// docs app `revisions(of:)` for their history, puts `latestSection` on its
/// home, renders `latestPage` at its feed's address, and adds
/// `DocsCompendium.stylesheet()` to its pages. The accent is
/// `--wc-docs-accent` (the theme's link colour unless a site sets it).
public extension DocsCompendium {
    /// How the pages are written: the words, and where the full feed is
    /// (`?record=<id>` filters it; nil leaves that link out).
    struct Presentation: Sendable {
        public var copy: Copy
        public var latestHref: String?
        /// Whose name a post carries when its revision names nobody; nil
        /// uses the copy's (`The editors`).
        public var author: String?
        /// Leave out what has nothing to say (a record no article pins):
        /// for a site whose chapters only sometimes have something
        /// derived to show.
        public var quiet: Bool

        public init(
            copy: Copy = .english,
            latestHref: String? = nil,
            author: String? = nil,
            quiet: Bool = false
        ) {
            self.quiet = quiet
            self.copy = copy
            self.latestHref = latestHref
            self.author = author
        }
    }

    // MARK: - Chapters

    /// A record as a chapter: its own sections, then what is derived.
    func chapter(
        _ record: Record,
        _ presentation: Presentation = .init()
    ) -> DocsCategory {
        let copy = presentation.copy
        return DocsCategory(
            id: record.id,
            label: record.title,
            subtitle: record.subtitle ?? record.kind.label,
            description: record.page.summary ?? "",
            href: record.page.href,
            notice: { Self.standing(record, copy).map { [$0] } ?? [] },
            sections: record.sections + [about(record, presentation)]
        )
    }

    /// Where the record stands, on one line: its stage, its last revision
    /// and who decides. Nil for a record without a stage.
    static func standing(
        _ record: Record,
        _ copy: Copy = .english
    ) -> (any HTMLNode)? {
        guard let stage = record.stage else { return nil }
        return HTML.p(["class": "wc-docs-standing"]) {
            HTML.span(["class": "wc-docs-tag wc-docs-tag--\(stage.rawValue)"]) { HTML.text(copy.stages[stage.rawValue] ?? stage.rawValue) }
            if let last = record.revisions.map(\.day).max() {
                HTML.span { HTML.text(copy.filled(copy.lastRevised, ["date": last.label(copy)])) }
            }
            if let last = record.decides.last {
                let names = record.decides.count == 1 ? last : record.decides.dropLast().joined(separator: ", ") + " \(copy.and) " + last
                HTML.span { HTML.text(copy.filled(record.decides.count == 1 ? copy.decidesOne : copy.decidesMany, ["name": names])) }
            }
        }
    }

    /// An article as a chapter: what it was written against first.
    func chapter(
        _ article: Article,
        _ presentation: Presentation = .init()
    ) -> DocsCategory {
        DocsCategory(
            id: article.id,
            label: article.page.title,
            subtitle: presentation.copy.filled(presentation.copy.articleOn, ["date": article.day.label(presentation.copy)]),
            description: article.page.summary ?? "",
            href: article.page.href,
            sections: [about(article, presentation)] + article.sections
        )
    }

    /// A chapter's history, newest first, when the chapter is a record:
    /// for `DocsSite.App.Chrome.revisions`.
    func revisions(
        of category: DocsCategory,
        copy: Copy = .english
    ) -> [DocsRevision] {
        guard let record = record(category.id) else { return [] }
        return record.revisions.reversed().map { revision in
            DocsRevision(
                date: revision.day.partial,
                dateValue: revision.day.iso,
                dateLabel: revision.day.label(copy),
                kind: revision.kind,
                text: revision.text
            )
        }
    }

    // MARK: - Derived sections

    /// Relations (declared and inverse, drawn and listed) and the articles
    /// that pin the record: one line, never the articles themselves.
    func about(
        _ record: Record,
        _ presentation: Presentation = .init()
    ) -> DocsSection {
        let compendium = self
        let copy = presentation.copy
        let latestHref = presentation.latestHref
        let outgoing = outgoing(of: record)
        let incoming = incoming(of: record)
        let pinning = articles(pinning: record.id)
        let id = record.id

        var items: [DocsItem] = []
        if let provenance = record.provenance {
            items.append(
                DocsItem(
                    id: "made",
                    title: copy.made,
                    summary: copy.madeSummary,
                    body: { [Self.made(provenance, copy)] }
                )
            )
        }
        if !outgoing.isEmpty || !incoming.isEmpty {
            items.append(
                DocsItem(
                    id: "relations",
                    title: copy.relations,
                    summary: copy.relationsSummary,
                    body: {
                        [
                            compendium.neighbourhood(of: record).flatMap {
                                GraphFigure.figure($0, kinds: compendium.kinds, focus: id, label: copy.filled(copy.neighbourhood, ["title": record.title]), copy: copy)
                            } ?? HTML.blank(),
                            HTML.ul(["class": "wc-docs-meta"]) {
                                for (relation, other) in outgoing {
                                    Self.related(relation.kind.label, other, note: relation.note)
                                }
                                for (relation, other) in incoming {
                                    Self.related(relation.kind.inverse, other, note: relation.note)
                                }
                            },
                        ]
                    }
                )
            )
        }
        if !pinning.isEmpty || !presentation.quiet {
        items.append(
            DocsItem(
                id: "articles-on-this",
                title: copy.articlesOnThis,
                summary: copy.articlesOnThisSummary,
                body: {
                    if let newest = pinning.first {
                        [
                            HTML.p {
                                HTML.text(pinning.count == 1 ? copy.oneArticle : copy.filled(copy.manyArticles, ["n": "\(pinning.count)"]))
                                HTML.a(newest.page.href) { HTML.text(newest.page.title) }
                                HTML.text(" (\(newest.day.label(copy))).")
                                if let latestHref {
                                    HTML.text(" ")
                                    HTML.a("\(latestHref)?record=\(id)") { HTML.text(pinning.count == 1 ? copy.inTheFeed : copy.allOfThem) }
                                    HTML.text(".")
                                }
                            },
                        ]
                    } else {
                        [HTML.p(["class": "wc-docs-note"]) { HTML.text(copy.noArticles) }]
                    }
                }
            )
        )
        }
        if let asked = inquiriesItem(about: record, copy) {
            items.append(asked)
        }
        return DocsSection(
            id: "about-this-record",
            title: copy.aboutRecord,
            summary: copy.filled(copy.aboutRecordSummary, ["kind": record.kind.label]),
            items: items
        )
    }

    /// Who made it on one line; what a model did sits behind a question
    /// mark that opens in place (no script).
    static func made(
        _ provenance: Provenance,
        _ copy: Copy = .english
    ) -> any HTMLNode {
        HTML.div(["class": "wc-docs-made"]) {
            HTML.span(["class": "wc-docs-made__who"]) { HTML.text(provenance.label(copy)) }
            if let explanation = provenance.explanation(copy) {
                HTML.el(.details, ["class": "wc-docs-made__how"]) {
                    HTML.el(.summary, ["aria-label": copy.howMade, "title": copy.howMade]) { HTML.text("?") }
                    HTML.p { HTML.text(explanation) }
                }
            }
        }
    }

    /// The card for the top of a page a model had a hand in: its title is
    /// what the model did, its message the explanation. Nil when no model
    /// was involved.
    static func notice(
        _ provenance: Provenance,
        _ copy: Copy = .english,
        includeStyles: Bool = false
    ) -> DocsAIContentNotice? {
        guard !provenance.roles.isEmpty, let explanation = provenance.explanation(copy) else { return nil }
        return DocsAIContentNotice(title: provenance.title(copy), message: explanation, includeStyles: includeStyles)
    }

    internal static func related(
        _ label: String,
        _ record: Record,
        note: String?
    ) -> any HTMLNode {
        HTML.li {
            HTML.span(["class": "wc-docs-meta__label"]) { HTML.text(label + " ") }
            HTML.a(record.page.href) { HTML.text(record.title) }
            HTML.text(" ")
            HTML.span(["class": "wc-docs-tag"]) { HTML.text(record.kind.label) }
            if let note {
                HTML.span(["class": "wc-docs-note"]) { HTML.text(" " + note) }
            }
        }
    }

    /// Who wrote it and when, and each pinned record with what changed in
    /// it since.
    func about(
        _ article: Article,
        _ presentation: Presentation = .init()
    ) -> DocsSection {
        let compendium = self
        let copy = presentation.copy
        let day = article.day
        let pins = article.pins
        let provenance = article.provenance
        return DocsSection.structural(
            id: "about-this-article",
            items: [
                DocsItem(
                    id: "written-against",
                    title: copy.aboutArticle,
                    summary: copy.filled(copy.aboutArticleSummary, ["by": article.provenance.label(copy), "date": day.label(copy)]),
                    body: {
                        [
                            Self.made(provenance, copy),
                            HTML.ul(["class": "wc-docs-meta"]) {
                                for line in pins.compactMap({ compendium.pinned($0, copy.pins, copy) }) {
                                    line
                                }
                                for inquiry in article.answers.compactMap({ compendium.inquiry($0) }) {
                                    Self.linked(copy.inquiries.linkAnswers.capitalized, inquiry.title, inquiry.page.href, tag: Self.standing(inquiry, copy))
                                }
                            },
                        ] + pins.compactMap { pin -> (any HTMLNode)? in
                            guard let record = pin.record.flatMap({ compendium.record($0) }) else { return nil }
                            let later = compendium.changes(to: record, since: pin.at ?? day)
                            guard !later.isEmpty else { return nil }
                            return HTML.div(["class": "wc-docs-stale"]) {
                                HTML.strong { HTML.text(copy.filled(copy.changedSince, ["title": record.title]) + " ") }
                                HTML.text(later.map { "\($0.day.label(copy)): \($0.text)" }.joined(separator: " "))
                            }
                        }
                    }
                ),
            ]
        )
    }

    // MARK: - The feed

    /// The entry as a post: who, what they did and when; their words, or
    /// what changed; the page as a card.
    internal func post(
        _ entry: FeedEntry,
        _ presentation: Presentation
    ) -> FeedPost {
        let copy = presentation.copy
        let words = entry.comment ?? entry.text
        // under a comment the card still says what changed; else what the page is
        let detail = entry.comment == nil ? entry.summary : (entry.text.isEmpty ? entry.summary : entry.text)
        var tags: [FeedPost.Tag] = []
        if let release = entry.release {
            tags.append(.init(release.label, href: release.href))
        }
        if entry.provenance == "agent" {
            tags.append(.init(copy.ai, tone: .warning))
        }
        if entry.draft {
            tags.append(.init(copy.inquiries.notAssessed, tone: .warning))
        }
        return FeedPost(
            by: (entry.by.isEmpty ? [presentation.author ?? copy.unsigned] : entry.by).map { .init($0) },
            action: Self.action(of: entry, copy),
            date: entry.day.label(copy),
            datetime: entry.day.iso,
            tags: tags,
            words: words,
            cards: [
                .init(
                    entry.title,
                    tag: .init(Self.label(of: entry, copy), tone: entry.recordKind == nil ? .accent : .plain),
                    detail: detail == words ? nil : detail,
                    href: entry.href
                ),
            ],
            facets: [
                "level": entry.level.map { [$0.rawValue] } ?? [],
                "kind": [entry.kind],
                "subject": entry.subjects.map(\.id.rawValue),
                "provenance": entry.provenance.map { [$0] } ?? [],
                "record": entry.records,
            ]
        )
    }

    /// What was done to it, in words ("revised", "opened").
    internal static func action(
        of entry: FeedEntry,
        _ copy: Copy
    ) -> String {
        switch entry.kind {
        case inquiryKind: entry.closes ? copy.inquiries.closed : copy.inquiries.opened
        case entryKind: copy.inquiries.added
        default: copy.changes[entry.change.rawValue] ?? entry.change.rawValue
        }
    }

    /// What kind of thing a post is about, in words.
    internal static func label(
        of entry: FeedEntry,
        _ copy: Copy
    ) -> String {
        switch entry.kind {
        case inquiryKind: copy.inquiries.inquiry
        case entryKind: copy.inquiries.entry
        default: entry.recordKind?.label ?? copy.article
        }
    }

    /// The feed as posts, with its facets: what kind of thing, which
    /// subject, who wrote it; and, from a record's page (`?record=`), that
    /// record alone.
    func postFeed(
        _ presentation: Presentation = .init()
    ) -> PostFeed {
        let copy = presentation.copy
        let feed = feed
        var kinds: [PostFeed.Facet.Option] = []
        var subjects: [Subject] = []
        for entry in feed {
            if !kinds.contains(where: { $0.value == entry.kind }) { kinds.append(.init(entry.kind, Self.label(of: entry, copy))) }
            for subject in entry.subjects where !subjects.contains(subject) { subjects.append(subject) }
        }
        let written = feed.contains { $0.provenance != nil }
        // a site with one level has nothing to choose between
        let levels = Level.allCases.filter { level in feed.contains { $0.level == level } }
        return PostFeed(
            feed.map { post($0, presentation) },
            facets: [
                .init("level", label: copy.level, options: levels.count > 1 ? levels.map { .init($0.rawValue, copy.levels[$0.rawValue] ?? $0.rawValue) } : []),
                .init("kind", label: copy.kind, options: kinds),
                .init("subject", label: copy.subject, options: subjects.map { .init($0.id.rawValue, $0.label) }),
                .init("provenance", label: copy.written, options: written ? [.init("person", copy.byPerson), .init("assisted", copy.assisted), .init("agent", copy.byModel)] : []),
                .init("record", label: copy.record, options: records.map { .init($0.id, $0.title) }, control: .address(clear: copy.showEverything)),
            ],
            copy: .init(count: copy.entries, countOf: copy.entriesOf, search: copy.searchFeed, and: copy.and)
        )
    }

    /// Every record that has a relation, drawn with its relations: for a
    /// home that shows how its pages hang together. Nil when nothing
    /// relates.
    func relationsFigure(
        _ presentation: Presentation = .init()
    ) -> (any HTMLNode)? {
        connected.flatMap { GraphFigure.figure($0, kinds: kinds, label: presentation.copy.howRecordsRelate, copy: presentation.copy) }
    }

    /// For a home: the newest entries and the way to all of them, then
    /// every related record drawn with its relations (`graph` off leaves
    /// that out).
    func latestSection(
        _ presentation: Presentation = .init(),
        limit: Int = 6,
        graph: Bool = true
    ) -> HTMLFragment {
        let copy = presentation.copy
        let feed = feed
        let figure = graph
            ? connected.flatMap { GraphFigure.figure($0, kinds: kinds, label: copy.howRecordsRelate, copy: copy) }
            : nil
        return [
            HTML.div(["class": "wc-docs-feed-head"]) {
                HTML.h2 { HTML.text(copy.latest) }
                if let href = presentation.latestHref {
                    HTML.a(href) { HTML.text(copy.filled(copy.allEntries, ["n": "\(feed.count)"])) }
                }
            },
            postFeed(presentation).list(limit: limit),
        ] + (figure.map { figure in
            [
                HTML.div(["class": "wc-docs-feed-head"]) {
                    HTML.h2 { HTML.text(copy.howRecordsRelate) }
                    HTML.span(["class": "wc-docs-note"]) { HTML.text(copy.graphHint) }
                },
                figure,
            ]
        } ?? [])
    }

    /// The whole feed with its filters (`postFeed`). A `<main id="content">`
    /// for the docs app's shell.
    func latestPage(
        title: String,
        lead: String,
        _ presentation: Presentation = .init()
    ) -> ReusableComponentNodes {
        .body(
            [
                HTML.main(["id": "content", "class": "wc-docs-latest"]) {
                    HTML.h1 { HTML.text(title) }
                    HTML.p(["class": "wc-docs-latest__lead"]) { HTML.text(lead) }
                    postFeed(presentation).node()
                }
            ],
            stylesheets: [Self.stylesheet()],
            scripts: [PostFeed.script]
        )
    }
}
