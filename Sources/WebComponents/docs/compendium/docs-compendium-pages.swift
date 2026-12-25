import Constructors
import CSS
import HTML
import JS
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

        public init(
            copy: Copy = .english,
            latestHref: String? = nil,
            author: String? = nil
        ) {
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
        DocsCategory(
            id: record.id,
            label: record.title,
            subtitle: record.subtitle ?? record.kind.label,
            description: record.page.summary ?? "",
            href: record.page.href,
            sections: record.sections + [about(record, presentation)]
        )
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
        if !outgoing.isEmpty || !incoming.isEmpty {
            items.append(
                DocsItem(
                    id: "relations",
                    title: copy.relations,
                    summary: copy.relationsSummary,
                    body: {
                        [
                            compendium.neighbourhood(of: record).flatMap {
                                GraphFigure.figure($0, kinds: compendium.kinds, focus: id, label: copy.filled(copy.neighbourhood, ["title": record.title]))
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
        return DocsSection(
            id: "about-this-record",
            title: copy.aboutRecord,
            summary: copy.filled(copy.aboutRecordSummary, ["kind": record.kind.label]),
            items: items
        )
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
        return DocsSection.structural(
            id: "about-this-article",
            items: [
                DocsItem(
                    id: "written-against",
                    title: copy.aboutArticle,
                    summary: copy.filled(copy.aboutArticleSummary, ["by": article.provenance.label(copy), "date": day.label(copy)]),
                    body: {
                        [
                            HTML.ul(["class": "wc-docs-meta"]) {
                                for pin in pins {
                                    if let record = compendium.record(pin.record) {
                                        HTML.li {
                                            HTML.span(["class": "wc-docs-meta__label"]) { HTML.text(copy.pins + " ") }
                                            HTML.a(record.page.href) { HTML.text(record.title) }
                                            HTML.text(" ")
                                            HTML.span(["class": "wc-docs-tag"]) { HTML.text(record.kind.label) }
                                            if let at = pin.at {
                                                HTML.span(["class": "wc-docs-note"]) { HTML.text(" " + copy.filled(copy.asOf, ["date": at.label(copy)])) }
                                            }
                                        }
                                    }
                                }
                            },
                        ] + pins.compactMap { pin -> (any HTMLNode)? in
                            guard let record = compendium.record(pin.record) else { return nil }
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

    /// Two letters for a name's mark: "Ada Lovelace" is AL.
    internal static func initials(
        _ name: String
    ) -> String {
        let words = name.split(separator: " ").filter { $0.first?.isLetter ?? false }
        let letters = words.count > 1 ? [words.first, words.last].compactMap { $0?.first } : Array(name.filter(\.isLetter).prefix(2))
        return String(letters).uppercased()
    }

    /// A post: who, what they did and when; their words, or what changed;
    /// the page as a card.
    internal func entry(
        _ entry: FeedEntry,
        _ presentation: Presentation
    ) -> any HTMLNode {
        let copy = presentation.copy
        let names = entry.by.isEmpty ? [presentation.author ?? copy.unsigned] : entry.by
        let name = names.count > 1 ? names.dropLast().joined(separator: ", ") + " \(copy.and) " + names[names.count - 1] : names[0]
        let words = entry.comment ?? entry.text
        // under a comment the card still says what changed; else what the page is
        let detail = entry.comment == nil ? entry.summary : (entry.text.isEmpty ? entry.summary : entry.text)
        return HTML.li([
            "class": "wc-docs-post",
            "data-kind": entry.kind,
            "data-subjects": entry.subjects.map(\.id.rawValue).joined(separator: " "),
            "data-records": entry.records.joined(separator: " "),
            "data-provenance": entry.provenance ?? "",
        ]) {
            HTML.span(["class": "wc-docs-post__mark", "aria-hidden": "true"]) { HTML.text(Self.initials(names[0])) }
            HTML.div(["class": "wc-docs-post__main"]) {
                HTML.p(["class": "wc-docs-post__head"]) {
                    HTML.strong(["class": "wc-docs-post__name"]) { HTML.text(name) }
                    HTML.span(["class": "wc-docs-post__change"]) { HTML.text(copy.changes[entry.change.rawValue] ?? entry.change.rawValue) }
                    HTML.el(.time, ["class": "wc-docs-post__date", "datetime": entry.day.iso]) { HTML.text(entry.day.label(copy)) }
                    if let release = entry.release {
                        if let href = release.href {
                            HTML.a(href, ["class": "wc-docs-tag wc-docs-post__release"]) { HTML.text(release.label) }
                        } else {
                            HTML.span(["class": "wc-docs-tag wc-docs-post__release"]) { HTML.text(release.label) }
                        }
                    }
                    if entry.provenance == "agent" {
                        HTML.span(["class": "wc-docs-tag wc-docs-tag--agent"]) { HTML.text(copy.ai) }
                    }
                }
                if !words.isEmpty {
                    HTML.p(["class": "wc-docs-post__words"]) { HTML.text(words) }
                }
                HTML.a(entry.href, ["class": "wc-docs-post__card"]) {
                    HTML.span(["class": "wc-docs-tag wc-docs-tag--\(entry.kind)"]) { HTML.text(entry.recordKind?.label ?? copy.article) }
                    HTML.strong(["class": "wc-docs-post__title"]) { HTML.text(entry.title) }
                    if let detail, !detail.isEmpty, detail != words {
                        HTML.span(["class": "wc-docs-post__detail"]) { HTML.text(detail) }
                    }
                }
            }
        }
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
        let related = records.filter { record in
            !record.relations.isEmpty || records.contains { other in other.relations.contains { $0.target == record.id } }
        }
        let figure = graph
            ? DocsCompendium(records: related).graph.flatMap { GraphFigure.figure($0, kinds: kinds, label: copy.howRecordsRelate) }
            : nil
        return [
            HTML.div(["class": "wc-docs-feed-head"]) {
                HTML.h2 { HTML.text(copy.latest) }
                if let href = presentation.latestHref {
                    HTML.a(href) { HTML.text(copy.filled(copy.allEntries, ["n": "\(feed.count)"])) }
                }
            },
            HTML.ol(["class": "wc-docs-feed"]) {
                for entry in feed.prefix(limit) {
                    self.entry(entry, presentation)
                }
            },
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

    /// The whole feed with its facets: what kind of thing, which subject,
    /// who wrote it; and, from a record's page (`?record=`), that record
    /// alone. A `<main id="content">` for the docs app's shell.
    func latestPage(
        title: String,
        lead: String,
        _ presentation: Presentation = .init()
    ) -> ReusableComponentNodes {
        let copy = presentation.copy
        let feed = feed
        var kinds: [(String, String)] = []
        var subjects: [Subject] = []
        for entry in feed {
            if !kinds.contains(where: { $0.0 == entry.kind }) { kinds.append((entry.kind, entry.recordKind?.label ?? copy.article)) }
            for subject in entry.subjects where !subjects.contains(subject) { subjects.append(subject) }
        }
        let written = feed.contains { $0.provenance != nil }

        func chips(
            _ name: String,
            facet: String,
            _ values: [(String, String)]
        ) -> any HTMLNode {
            HTML.div(["class": "wc-docs-filters__row"]) {
                HTML.span(["class": "wc-docs-filters__name"]) { HTML.text(name) }
                for (value, label) in values {
                    HTML.el(.button, ["type": "button", "class": "wc-docs-chip", "data-facet": facet, "data-value": value, "aria-pressed": "false"]) {
                        HTML.text(label)
                    }
                }
            }
        }

        return .body(
            [
                HTML.main(["id": "content", "class": "wc-docs-latest"]) {
                    HTML.h1 { HTML.text(title) }
                    HTML.p(["class": "wc-docs-latest__lead"]) { HTML.text(lead) }
                    HTML.div(["class": "wc-docs-filters", "data-feed-filters": "", "data-count": copy.entries, "data-count-of": copy.entriesOf]) {
                        HTML.el(.input, ["type": "search", "class": "wc-docs-filters__search", "placeholder": copy.searchFeed, "aria-label": copy.searchFeed])
                        chips(copy.kind, facet: "kind", kinds)
                        if !subjects.isEmpty {
                            chips(copy.subject, facet: "subject", subjects.map { ($0.id.rawValue, $0.label) })
                        }
                        if written {
                            chips(copy.written, facet: "provenance", [("person", copy.byPerson), ("assisted", copy.assisted), ("agent", copy.byModel)])
                        }
                        HTML.div(HTML.attrs(["class": "wc-docs-filters__row", "data-record-filter": ""], .bool("hidden", true))) {
                            HTML.span(["class": "wc-docs-filters__name"]) { HTML.text(copy.record) }
                            HTML.span(["data-record-label": ""]) {}
                            HTML.el(.button, ["type": "button", "class": "wc-docs-chip", "data-record-clear": ""]) { HTML.text(copy.showEverything) }
                        }
                        for record in records {
                            HTML.span(HTML.attrs(["data-record-name": record.id, "data-label": record.title], .bool("hidden", true))) {}
                        }
                    }
                    HTML.ol(["class": "wc-docs-feed", "data-feed": ""]) {
                        for entry in feed {
                            self.entry(entry, presentation)
                        }
                    }
                    HTML.p(["class": "wc-docs-feed-count", "data-feed-count": ""]) { HTML.text(copy.filled(copy.entries, ["n": "\(feed.count)"])) }
                }
            ],
            stylesheets: [Self.stylesheet()],
            scripts: [Self.feedScript]
        )
    }
}
