import Constructors
import Foundation
import Primitives
import Provenance
import Research

/// A docs site's records and articles, and everything derived from them.
///
/// - A **record** states what is known about one thing and is edited in
///   place; its revisions say when and what changed.
/// - An **article** is dated, signed and not rewritten: what is learned
///   later is added under it as a dated **update**. It pins the records it
///   is about, optionally at the revision it was written against, and
///   is found from them without appearing in them.
/// - An **inquiry** is something not known yet: it grows by dated, signed
///   **entries** and is closed when it is answered, dropped or split.
/// - A **claim** is something we say is so: entries bear on it for or
///   against, and a reconciliation a person has assessed gives its verdict.
/// - A **study** is how we find something out ourselves, for an inquiry or
///   a claim: a plan made first, the data, the result. It reaches them as
///   entries.
/// - **Relations** between records are declared on one side and read from
///   both.
/// - The **feed** is derived from the revisions and the articles, never
///   written twice.
///
/// Pages: `chapter(_:)` turns a record or an article into a docs chapter,
/// `latestSection` and `latestPage` render the feed, `GraphFigure` draws
/// the relations.
public struct DocsCompendium: Sendable {
    public let records: [Record]
    public let articles: [Article]
    /// Things that happened to the site as a whole (a release, an
    /// announcement): in the feed, on no record.
    public let notices: [Notice]
    /// What we do not know yet, each a page that grows by entries.
    public let inquiries: [Inquiry]
    /// Dated, signed additions to inquiries, and evidence on claims.
    public let entries: [InquiryEntry]
    /// What we say is so, each a page with its evidence and its verdict.
    public let claims: [Claim]
    /// How we find things out ourselves, each for an inquiry or a claim.
    public let studies: [StudyPage]
    /// The findings and appraisals the studies rest on.
    public let research: Notebook

    public init(
        records: [Record],
        articles: [Article] = [],
        notices: [Notice] = [],
        inquiries: [Inquiry] = [],
        entries: [InquiryEntry] = [],
        claims: [Claim] = [],
        studies: [StudyPage] = [],
        research: Notebook = .init()
    ) {
        self.records = records
        self.articles = articles
        self.notices = notices
        self.inquiries = inquiries
        self.entries = entries
        self.claims = claims
        self.studies = studies
        self.research = research
    }
}

public extension DocsCompendium {
    /// A calendar day: when a record was revised, an article written.
    struct Day: Hashable, Comparable, Sendable {
        public let year: Int
        public let month: Int
        public let day: Int

        public init(
            _ year: Int,
            _ month: Int,
            _ day: Int
        ) {
            self.year = year
            self.month = month
            self.day = day
        }

        /// From `2026-01-24`; nil for anything else.
        public init?(
            iso: String
        ) {
            let parts = iso.split(separator: "-").compactMap { Int($0) }
            guard parts.count == 3, (1...12).contains(parts[1]), (1...31).contains(parts[2]) else { return nil }
            self.init(parts[0], parts[1], parts[2])
        }

        /// `2026-01-24`.
        public var iso: String {
            "\(year)-\(month < 10 ? "0" : "")\(month)-\(day < 10 ? "0" : "")\(day)"
        }

        /// `24 Jan 2026`, with the copy's month names.
        public func label(
            _ copy: Copy = .english
        ) -> String {
            let name = (1...12).contains(month) && copy.months.count == 12 ? copy.months[month - 1] : "\(month)"
            return "\(day) \(name) \(year)"
        }

        public var partial: PartialDate {
            (try? PartialDate(year: year, month: month, day: day)) ?? PartialDate(year: year)
        }

        public static func < (
            lhs: Day,
            rhs: Day
        ) -> Bool {
            (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
        }
    }

    /// What a record is a record of: a facet of the feed and a column of
    /// the graph. A site uses the ones below or declares its own.
    struct RecordKind: Hashable, Sendable {
        public let id: String
        public let label: String

        public init(
            _ id: String,
            _ label: String
        ) {
            self.id = id
            self.label = label
        }

        public static let system = RecordKind("system", "System")
        public static let person = RecordKind("person", "Person")
        public static let topic = RecordKind("topic", "Topic")
        public static let source = RecordKind("source", "Source")
        public static let organization = RecordKind("organization", "Organization")
        public static let product = RecordKind("product", "Product")
        public static let decision = RecordKind("decision", "Decision")
        public static let policy = RecordKind("policy", "Policy")
        public static let register = RecordKind("register", "Register")
        public static let chapter = RecordKind("chapter", "Chapter")
        public static let tool = RecordKind("tool", "Tool")
        public static let release = RecordKind("release", "Release")
    }

    /// A subject a record or an article is about: a facet of the feed.
    typealias Subject = DocsArticleSubject

    /// The release a change shipped in: its label (`v0.1.10`) and where
    /// it is described.
    struct Release: Sendable, Hashable {
        public let label: String
        public let href: String?

        public init(
            _ label: String,
            href: String? = nil
        ) {
            self.label = label
            self.href = href
        }
    }

    /// One change to a record: when, what kind, what changed, and who made
    /// it. In the feed it is a post: `text` is what the post says unless
    /// the author adds a `comment`, which then leads, with `text` under it.
    struct Revision: Sendable {
        public let day: Day
        public let kind: Site.Revision.Kind
        /// What changed, as the record's history lists it.
        public let text: String
        /// The author's own words on it, for the feed.
        public let comment: String?
        /// Who made it, by name.
        public let by: [String]
        public let release: Release?

        public init(
            _ day: Day,
            _ kind: Site.Revision.Kind,
            _ text: String,
            comment: String? = nil,
            by: [String] = [],
            release: Release? = nil
        ) {
            self.day = day
            self.kind = kind
            self.text = text
            self.comment = comment
            self.by = by
            self.release = release
        }
    }

    /// A post about the site itself: a release, an announcement.
    struct Notice: Sendable {
        public let day: Day
        /// Its tag in the feed and its facet (`RecordKind("release", "Release")`).
        public let kind: RecordKind
        public let title: String
        public let href: String
        public let text: String
        public let comment: String?
        public let by: [String]
        public let release: Release?

        public init(
            day: Day,
            kind: RecordKind,
            title: String,
            href: String,
            text: String,
            comment: String? = nil,
            by: [String] = [],
            release: Release? = nil
        ) {
            self.day = day
            self.kind = kind
            self.title = title
            self.href = href
            self.text = text
            self.comment = comment
            self.by = by
            self.release = release
        }
    }

    /// How two records relate, named from each side. A site uses the ones
    /// below or declares its own.
    struct RelationKind: Hashable, Sendable {
        public let id: String
        /// From the record that declares it: "Created by".
        public let label: String
        /// From the target: "Created".
        public let inverse: String

        public init(
            _ id: String,
            _ label: String,
            inverse: String
        ) {
            self.id = id
            self.label = label
            self.inverse = inverse
        }

        public static let createdBy = RelationKind("created-by", "Created by", inverse: "Created")
        public static let mentoredBy = RelationKind("mentored-by", "Mentored by", inverse: "Mentor of")
        public static let certifiedBy = RelationKind("certified-by", "Certified by", inverse: "Certifies")
        public static let teaches = RelationKind("teaches", "Teaches", inverse: "Taught by")
        public static let rejects = RelationKind("rejects", "Rejects", inverse: "Rejected by")
        public static let partOf = RelationKind("part-of", "Part of", inverse: "Includes")
        public static let sells = RelationKind("sells", "Sells", inverse: "Sold by")
        public static let about = RelationKind("about", "About", inverse: "Covered by")
        public static let features = RelationKind("features", "Features", inverse: "Appears in")
        public static let comparesWith = RelationKind("compares-with", "Compared with", inverse: "Compared with")
        public static let supersedes = RelationKind("supersedes", "Supersedes", inverse: "Superseded by")
    }

    /// Where a record stands, for its reader: whether there is something
    /// to decide, and whether it still holds.
    enum Stage: String, CaseIterable, Sendable {
        /// Written, not ready to decide on.
        case draft
        /// Ready: waiting for whoever decides.
        case proposed
        case decided
        /// Replaced by a later page.
        case superseded
        /// Kept for the record, no longer used.
        case archived
        /// To read; nothing to decide.
        case reference
        /// Kept up as things happen (a bug list, open questions).
        case living
    }

    struct Relation: Sendable {
        public let kind: RelationKind
        /// The other record's id.
        public let target: String
        public let note: String?

        public init(
            _ kind: RelationKind,
            _ target: String,
            note: String? = nil
        ) {
            self.kind = kind
            self.target = target
            self.note = note
        }
    }

    /// The canon: a page that states what is known about one thing and is
    /// edited in place, with its history. Never an essay; that is an
    /// article.
    struct Record: Sendable {
        /// What a source's record is a record of: whose work, from when, in
        /// what form ("Video").
        public struct Origin: Sendable {
            public let by: [String]
            public let year: Int?
            public let form: String
            /// Where the work itself is.
            public let url: String?
            /// What else tells it apart, a few words each.
            public let details: [String]

            public init(
                by: [String],
                year: Int?,
                form: String,
                url: String? = nil,
                details: [String] = []
            ) {
                self.by = by
                self.year = year
                self.form = form
                self.url = url
                self.details = details
            }
        }

        public let id: String
        public let kind: RecordKind
        public let page: Site.Page
        public let subtitle: String?
        public let subjects: [Subject]
        /// Oldest first.
        public let revisions: [Revision]
        public let relations: [Relation]
        /// Who made it and what a model did in it; nil says nothing.
        public let authorship: Authorship?
        /// Where it stands; nil says nothing.
        public let stage: Stage?
        /// Who decides it, by name.
        public let decides: [String]
        /// A person's portrait, by address.
        public let portrait: String?
        /// Nil for a record that is no source.
        public let origin: Origin?
        public let sections: [DocsSection]

        public init(
            id: String,
            kind: RecordKind,
            page: Site.Page,
            subtitle: String? = nil,
            stage: Stage? = nil,
            decides: [String] = [],
            subjects: [Subject] = [],
            revisions: [Revision],
            relations: [Relation] = [],
            authorship: Authorship? = nil,
            portrait: String? = nil,
            origin: Origin? = nil,
            sections: [DocsSection]
        ) {
            self.authorship = authorship
            self.portrait = portrait
            self.origin = origin
            self.stage = stage
            self.decides = decides
            self.id = id
            self.kind = kind
            self.page = page
            self.subtitle = subtitle
            self.subjects = subjects
            self.revisions = revisions
            self.relations = relations
            self.sections = sections
        }

        public var title: String {
            page.title
        }
    }

    /// A tie to what a piece rests on: a record, optionally at the day of
    /// the revision it was written against, or an entry of an inquiry.
    struct Pin: Sendable {
        public enum Target: Hashable, Sendable {
            case record(String)
            case entry(String)
        }

        public let target: Target
        public let at: Day?

        public init(
            _ record: String,
            at: Day? = nil
        ) {
            self.target = .record(record)
            self.at = at
        }

        private init(
            entry: String
        ) {
            self.target = .entry(entry)
            self.at = nil
        }

        /// An entry is not rewritten, so it needs no day.
        public static func entry(
            _ id: String
        ) -> Pin {
            Pin(entry: id)
        }

        public var record: String? {
            guard case .record(let id) = target else { return nil }
            return id
        }

        public var entry: String? {
            guard case .entry(let id) = target else { return nil }
            return id
        }
    }

    /// Dated, signed, not rewritten: an essay, a comparison, a reading of
    /// the records.
    struct Article: Sendable {
        public let id: String
        public let page: Site.Page
        public let day: Day
        public let authorship: Authorship
        public let subjects: [Subject]
        public internal(set) var pins: [Pin]
        /// The inquiries it answers, by id: each must have an assessed
        /// entry to rest on.
        public internal(set) var answers: [String]
        /// The author's own words on it, for the feed; the page's summary
        /// when nil.
        public let comment: String?
        public let sections: [DocsSection]
        /// What was added or corrected after publication, oldest first
        /// (`ArticleUpdate`).
        public let updates: [ArticleUpdate]

        public init(
            id: String,
            page: Site.Page,
            day: Day,
            authorship: Authorship,
            subjects: [Subject] = [],
            pins: [Pin],
            answers: [String] = [],
            comment: String? = nil,
            sections: [DocsSection],
            updates: [ArticleUpdate] = []
        ) {
            self.updates = updates
            self.answers = answers
            self.id = id
            self.page = page
            self.day = day
            self.authorship = authorship
            self.subjects = subjects
            self.pins = pins
            self.comment = comment
            self.sections = sections
        }
    }

    /// One post of the feed: derived from a revision, an article or a
    /// notice.
    struct FeedEntry: Sendable {
        public let day: Day
        public let change: Site.Revision.Kind
        /// The facet: a record or notice kind's id, or `article`.
        public let kind: String
        /// Nil for an article: the copy names it.
        public let recordKind: RecordKind?
        public let title: String
        public let href: String
        /// What changed; the post's words when there is no comment.
        public let text: String
        /// The author's own words; nil shows `text`.
        public let comment: String?
        /// The target page's summary, for its card.
        public let summary: String?
        public let by: [String]
        public let release: Release?
        public let subjects: [Subject]
        /// The records it concerns: the record itself, or an article's pins.
        public let records: [String]
        /// The `Authorship.facet` of the article, or of the record changed.
        public let authorship: String?
        /// An entry nobody has assessed yet.
        public var draft: Bool = false
        /// The post that closes its inquiry, or weighs its claim.
        public var closes: Bool = false
        /// An entry written for a claim alone, on no inquiry.
        public var isEvidence: Bool = false
        /// Which step of a study it is about.
        public var step: Study.Phase? = nil

        /// Which of the levels it is on; nil for a notice.
        public var level: Level? {
            switch kind {
            case DocsCompendium.articleKind: .article
            case DocsCompendium.claimKind: .claim
            case DocsCompendium.studyKind: .study
            case DocsCompendium.inquiryKind, DocsCompendium.entryKind: isEvidence ? .claim : .inquiry
            default: records.isEmpty ? nil : .record
            }
        }
    }
}

// MARK: - Derived

public extension DocsCompendium {
    /// The feed's facet value for articles.
    static let articleKind = "article"

    func record(
        _ id: String
    ) -> Record? {
        records.first { $0.id == id }
    }

    /// The relations a record declares, with their targets.
    func outgoing(
        of record: Record
    ) -> [(relation: Relation, record: Record)] {
        record.relations.compactMap { relation in
            self.record(relation.target).map { (relation, $0) }
        }
    }

    /// The relations other records declare to this one.
    func incoming(
        of record: Record
    ) -> [(relation: Relation, record: Record)] {
        records.flatMap { other in
            other.relations.filter { $0.target == record.id }.map { ($0, other) }
        }
    }

    /// The articles that pin a record, newest first.
    func articles(
        pinning id: String
    ) -> [Article] {
        articles.filter { article in article.pins.contains { $0.record == id } }
            .sorted { $0.day > $1.day }
    }

    /// A record's revisions after `day`, oldest first: what an article
    /// pinned at `day` has not seen.
    func changes(
        to record: Record,
        since day: Day
    ) -> [Revision] {
        record.revisions.filter { $0.day > day }
    }

    /// The record kinds in use, in order of first appearance.
    var kinds: [RecordKind] {
        var kinds: [RecordKind] = []
        for record in records where !kinds.contains(record.kind) {
            kinds.append(record.kind)
        }
        return kinds
    }

    /// Everything that happened, newest first.
    var feed: [FeedEntry] {
        var entries: [FeedEntry] = []
        for record in records {
            for revision in record.revisions {
                entries.append(
                    FeedEntry(
                        day: revision.day,
                        change: revision.kind,
                        kind: record.kind.id,
                        recordKind: record.kind,
                        title: record.title,
                        href: record.page.href,
                        text: revision.text,
                        comment: revision.comment,
                        summary: record.page.summary,
                        by: revision.by,
                        release: revision.release,
                        subjects: record.subjects,
                        records: [record.id],
                        authorship: record.authorship?.facet
                    )
                )
            }
        }
        for notice in notices {
            entries.append(
                FeedEntry(
                    day: notice.day,
                    change: .published,
                    kind: notice.kind.id,
                    recordKind: notice.kind,
                    title: notice.title,
                    href: notice.href,
                    text: notice.text,
                    comment: notice.comment,
                    summary: nil,
                    by: notice.by,
                    release: notice.release,
                    subjects: [],
                    records: [],
                    authorship: nil
                )
            )
        }
        for article in articles {
            entries.append(
                FeedEntry(
                    day: article.day,
                    change: .published,
                    kind: Self.articleKind,
                    recordKind: nil,
                    title: article.page.title,
                    href: article.page.href,
                    text: article.page.summary ?? "",
                    comment: article.comment,
                    summary: article.comment == nil ? nil : article.page.summary,
                    by: [article.authorship.signature],
                    release: nil,
                    subjects: article.subjects,
                    records: article.pins.compactMap(\.record) + article.pins.compactMap(\.entry).flatMap { entry($0)?.inquiries ?? [] } + article.answers,
                    authorship: article.authorship.facet
                )
            )
        }
        entries += articleUpdatePosts
        entries += claimPosts
        entries += studyPosts
        entries += inquiryPosts
        // newest first; within a day, later declarations above earlier ones
        return entries.enumerated().sorted { lhs, rhs in
            lhs.element.day != rhs.element.day ? lhs.element.day > rhs.element.day : lhs.offset > rhs.offset
        }.map(\.element)
    }

    /// What is wrong with the declarations; empty when sound.
    var diagnostics: [String] {
        var problems: [String] = []
        var seen: Set<String> = []
        for id in records.map(\.id) + articles.map(\.id) + inquiries.map(\.id) + claims.map(\.id) where !seen.insert(id).inserted {
            problems.append("duplicate id \(id)")
        }
        for record in records {
            if record.revisions.isEmpty {
                problems.append("\(record.id): no revisions")
            }
            if record.revisions.map(\.day) != record.revisions.map(\.day).sorted() {
                problems.append("\(record.id): revisions not oldest first")
            }
            for relation in record.relations where self.record(relation.target) == nil {
                problems.append("\(record.id): relation to unknown record \(relation.target)")
            }
            for relation in record.relations where relation.target == record.id {
                problems.append("\(record.id): relation to itself")
            }
        }
        for article in articles {
            if article.pins.isEmpty {
                problems.append("\(article.id): pins nothing")
            }
            for pin in article.pins {
                if let problem = problem(with: pin) { problems.append("\(article.id): pins \(problem)") }
            }
            problems += Self.updateDiagnostics(of: article)
        }
        return problems + inquiryDiagnostics + claimDiagnostics + studyDiagnostics
    }
}

public extension DocsArticleSubject {
    /// `DocsArticleSubject("play", "Play")`.
    init(
        _ id: String,
        _ label: String
    ) {
        self.init(id: DocsArticleSubjectIdentifier(rawValue: id), label: label)
    }
}
