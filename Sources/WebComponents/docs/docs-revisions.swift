import Constructors
import CSS
import HTML
import Primitives
import Version

/// One entry in a page's history, derived from the release notes (or, on
/// pages without releases, written by hand): when, which release, what
/// kind of change, what it says, the topics it touched and who made it.
public struct DocsRevision: Sendable {
    public let date: PartialDate
    public let dateValue: String
    public let dateLabel: String
    /// `v0.1.10`, and where the release is described.
    public let version: String?
    public let releaseHref: String?
    public let kind: Site.Revision.Kind
    public let text: String
    /// The topics it touched on this page (item ids).
    public let topics: [String]
    /// Author ids (the site's registry).
    public let by: [String]
    /// Why it changed, in its author's words.
    public let why: String?

    public init(
        date: PartialDate,
        dateValue: String,
        dateLabel: String,
        version: String? = nil,
        releaseHref: String? = nil,
        kind: Site.Revision.Kind,
        text: String,
        topics: [String] = [],
        by: [String] = [],
        why: String? = nil
    ) {
        self.why = why
        self.date = date
        self.dateValue = dateValue
        self.dateLabel = dateLabel
        self.version = version
        self.releaseHref = releaseHref
        self.kind = kind
        self.text = text
        self.topics = topics
        self.by = by
    }

    /// `page`'s history from the release notes, newest first: every change
    /// that names it (or a topic on it). The first change that adds to the
    /// page is its publication; later additions expand it, changes revise
    /// it, removals revise it too.
    public static func history(
        of page: Site.Page,
        in entries: [DocsReleaseNotesPage.Entry],
        releaseNotesHref: String
    ) -> [DocsRevision] {
        let releases = Dictionary(entries.map { ($0.anchor, $0) }, uniquingKeysWith: { first, _ in first })
        return Site.Revisions(entries).notices(of: page).reversed().compactMap { change in
            guard let entry = change.release.flatMap({ releases[$0] }) else { return nil }
            return DocsRevision(
                date: entry.date,
                dateValue: entry.dateValue,
                dateLabel: entry.dateLabel,
                version: entry.versionLabel,
                releaseHref: releaseNotesHref + "#" + entry.anchor,
                kind: change.kind,
                text: change.revision.text,
                topics: change.topics(on: page),
                by: change.revision.by,
                why: change.revision.why
            )
        }
    }
}

public extension Site.Revisions {
    /// Release notes as the site's revisions: every note is a public notice,
    /// live since its release. An addition expands a page (the first one is
    /// its publication), a change or removal revises it.
    init(
        _ notes: [DocsReleaseNotesPage.Entry]
    ) {
        self.init(
            releases: notes.sorted { $0.release < $1.release }.map { entry in
                Release(
                    entry.anchor,
                    title: entry.title,
                    published: try? Site.Profile.Day(entry.dateValue),
                    entry.changes.map { change in
                        Site.Revision(
                            change.affects,
                            change.mutation == .added ? .expanded : .revised,
                            change.text,
                            why: change.why,
                            notice: .public,
                            by: change.by
                        )
                    }
                )
            }
        )
    }
}

/// A page's Revisies at the end of the article, as the research memos
/// list theirs: newest first, the date, the release (a link to its notes),
/// the kind and the text; the topics a revision touched link to them.
public struct DocsRevisionList: Sendable {
    public static let block = "wc-docs-revisions"

    public struct Words: Sendable {
        public var title: String
        public var kinds: [Site.Revision.Kind: String]
        public var topics: String

        public init(
            title: String,
            kinds: [Site.Revision.Kind: String],
            topics: String
        ) {
            self.title = title
            self.kinds = kinds
            self.topics = topics
        }

        public static let dutch = Words(
            title: "Revisies",
            kinds: [.published: "Gepubliceerd", .revised: "Herzien", .updated: "Bijgewerkt", .corrected: "Gecorrigeerd", .expanded: "Aangevuld", .commentary: "Toelichting"],
            topics: "Onderdelen"
        )
        public static let english = Words(
            title: "Revisions",
            kinds: [.published: "Published", .revised: "Revised", .updated: "Updated", .corrected: "Corrected", .expanded: "Expanded", .commentary: "Commentary"],
            topics: "Topics"
        )
    }

    public let revisions: [DocsRevision]
    public let words: Words
    /// Topic id → its title, to name the links.
    public let topicTitles: [String: String]

    public init(
        _ revisions: [DocsRevision],
        words: Words = .dutch,
        topicTitles: [String: String] = [:]
    ) {
        self.revisions = revisions
        self.words = words
        self.topicTitles = topicTitles
    }

    public var element: any HTMLNode {
        let b = Self.block
        guard !revisions.isEmpty else { return HTML.blank() }

        return HTML.el(.section, ["id": "revisions", "class": b, "aria-labelledby": "revisions-title", "data-docs-section": "revisions"]) {
            HTML.h2(["id": "revisions-title", "class": "\(b)__title"]) { HTML.text(words.title) }
            HTML.el(.ol, ["class": "\(b)__list", "role": "list"]) {
                for revision in revisions {
                    HTML.li(["class": "\(b)__item"]) {
                        HTML.div(["class": "\(b)__when"]) {
                            HTML.el(.time, ["datetime": revision.dateValue]) { HTML.text(revision.dateLabel) }
                            if let version = revision.version {
                                if let href = revision.releaseHref {
                                    HTML.a(["class": "\(b)__version", "href": href]) { HTML.text(version) }
                                } else {
                                    HTML.span(["class": "\(b)__version"]) { HTML.text(version) }
                                }
                            }
                        }
                        HTML.div(["class": "\(b)__what"]) {
                            HTML.span(["class": "\(b)__kind \(b)__kind--\(revision.kind.rawValue)"]) { HTML.text(words.kinds[revision.kind] ?? revision.kind.rawValue) }
                            HTML.p(["class": "\(b)__text"]) { HTML.text(revision.text) }
                            if let why = revision.why {
                                HTML.p(["class": "\(b)__why"]) { HTML.text(why) }
                            }
                            if !revision.topics.isEmpty {
                                HTML.p(["class": "\(b)__topics"]) {
                                    HTML.span { HTML.text(words.topics + ": ") }
                                    for (index, topic) in revision.topics.enumerated() {
                                        if index > 0 { HTML.text(", ") }
                                        HTML.a(["href": "#" + topic]) { HTML.text(topicTitles[topic] ?? topic) }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    public static func stylesheet() -> CSSStyleSheet {
        let b = "." + block
        let ink = CSSTheme.value(.color(.text), legacy: "--text-color").description
        let soft = CSSTheme.value(.color(.text_muted), legacy: "--muted-text-color").description
        let line = CSSTheme.value(.color(.border_subtle), legacy: "--border-color").description
        let link = CSSTheme.value(.color(.link), legacy: "--link-color").description
        let tint = "var(--wc-color-brand-soft, color-mix(in oklab, \(link) 10%, transparent))"

        return CSSStyleSheet(
            rules: [
                themedRule(b, "margin-top: 48px; padding-top: 28px; border-top: 1px solid \(line); color: \(ink); scroll-margin-top: calc(var(--wc-docs-sticky-offset, 112px) + 24px)"),
                themedRule("\(b)__title", "margin: 0 0 8px; font-size: 1.35rem; letter-spacing: -.02em"),
                themedRule("\(b)__list", "margin: 0; padding: 0; list-style: none"),
                themedRule("\(b)__item", "display: grid; grid-template-columns: 9.5em minmax(0, 1fr); gap: 6px 18px; padding: 14px 0; border-bottom: 1px solid \(line)"),
                themedRule("\(b)__item:last-child", "border-bottom-color: transparent"),
                themedRule("\(b)__when", "display: grid; gap: 4px; align-content: start; color: \(soft); font-size: .88rem; font-variant-numeric: tabular-nums"),
                themedRule("\(b)__version", "justify-self: start; padding: 0 .45em; border-radius: var(--wc-radius-s, 4px); background: \(tint); color: \(ink); font-family: var(--wc-font-mono); font-size: .78rem; line-height: 1.6; text-decoration: none"),
                themedRule("a\(b)__version:hover", "text-decoration: underline"),
                themedRule("\(b)__what", "display: grid; gap: 4px; min-width: 0"),
                themedRule("\(b)__kind", "color: \(soft); font-size: var(--wc-label-size, .72rem); font-weight: var(--wc-label-weight, 650); letter-spacing: var(--wc-label-tracking, .08em); text-transform: var(--wc-label-case, uppercase)"),
                themedRule("\(b)__text", "margin: 0; font-size: .95rem; line-height: 1.55"),
                themedRule("\(b)__why", "margin: 0; padding-left: 12px; border-left: 2px solid \(line); color: \(soft); font-size: .92rem; line-height: 1.55"),
                themedRule("\(b)__topics", "margin: 0; color: \(soft); font-size: .88rem"),
                themedRule("\(b)__topics a", "color: \(link)"),
            ],
            media: [
                CSSMedia(query: "(max-width: 640px)", rules: [themedRule("\(b)__item", "grid-template-columns: 1fr")]),
            ]
        )
    }
}
