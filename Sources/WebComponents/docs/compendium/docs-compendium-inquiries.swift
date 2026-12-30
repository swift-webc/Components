import Constructors
import Foundation
import HTML
import Primitives
import Provenance
import References

// Inquiries: a log beside the canon and the articles.
//
// The levels never mix. A record states what we hold and is edited in
// place. An inquiry is something we do not know yet: it grows by entries,
// each dated and signed, each a draft until a person has assessed it, and it
// ends when it is closed. An article argues at a date, is not rewritten, and
// pins the records and entries it rests on.
//
// A claim (`docs-compendium-claims.swift`) says that something is so; the
// entries here are its evidence too.
//
// An entry may hang on several inquiries; an inquiry may come out of another
// one or out of an entry on one.

public extension DocsCompendium {
    /// The feed's facet values for inquiries and their entries.
    static let inquiryKind = "inquiry"
    static let entryKind = "entry"

    /// The levels a page or a post belongs to.
    enum Level: String, CaseIterable, Sendable {
        /// Edited in place.
        case record
        /// Grows by entries until it is closed.
        case inquiry
        /// Asserted, with a verdict that evidence can change.
        case claim
        /// How we find something out, by a plan made first.
        case study
        /// Dated, signed, not rewritten.
        case article
    }

    struct Inquiry: Sendable {
        public enum Status: Sendable {
            case open
            case closed(Closing)

            /// `open` or `closed`.
            public var id: String {
                switch self {
                case .open: "open"
                case .closed: "closed"
                }
            }
        }

        /// When an inquiry was closed, by whom, and how it ended.
        public struct Closing: Sendable {
            public let day: Day
            public let by: String
            public let ending: Ending
            /// The answer (or why it was dropped) in a few sentences, shown
            /// at the top of the page. Nil takes the opening of what
            /// answers it.
            public let conclusion: String?

            public init(
                _ day: Day,
                by: String,
                _ ending: Ending,
                conclusion: String? = nil
            ) {
                self.day = day
                self.by = by
                self.ending = ending
                self.conclusion = conclusion
            }
        }

        public enum Ending: Sendable {
            case answered(Answer)
            /// Not pursued; the conclusion says why.
            case dropped
            /// Replaced by the inquiries that came out of it.
            case split

            public var id: String {
                switch self {
                case .answered: "answered"
                case .dropped: "dropped"
                case .split: "split"
                }
            }
        }

        /// What answers it, by id: an entry on this inquiry, an article, or
        /// a settled claim.
        public enum Answer: Sendable, Hashable {
            case entry(String)
            case article(String)
            case claim(String)
        }

        /// What sort of inquiry it is. A site declares its own.
        public struct Category: Hashable, Sendable {
            public let id: String
            public let label: String

            public init(
                _ id: String,
                _ label: String
            ) {
                self.id = id
                self.label = label
            }
        }

        /// What the answer would change, and how much.
        public struct Impact: Sendable {
            public enum Level: String, CaseIterable, Sendable {
                case low
                case moderate
                case high
            }

            public let level: Level
            public let text: String?

            public init(
                _ level: Level,
                _ text: String? = nil
            ) {
                self.level = level
                self.text = text
            }
        }

        public let id: String
        /// The question itself is the page's title.
        public let page: Site.Page
        public let category: Category
        /// Why it is asked.
        public let why: String?
        /// Nil when not known yet.
        public let impact: Impact?
        public let opened: Day
        public let by: Authorship
        public let status: Status
        public let subjects: [Subject]
        /// The records it is about, by id.
        public let about: [String]
        /// The sources (or other records) that raised it.
        public let prompted: [Pin]
        /// What it came out of: ids of inquiries, or of entries.
        public internal(set) var from: [String]
        /// The builds it exists in; its entries may be narrower still.
        public let visibility: Set<BuildEnvironment>

        public init(
            id: String,
            page: Site.Page,
            category: Category,
            why: String? = nil,
            impact: Impact? = nil,
            opened: Day,
            by: Authorship,
            status: Status = .open,
            subjects: [Subject] = [],
            about: [String] = [],
            prompted: [Pin] = [],
            from: [String] = [],
            visibility: Set<BuildEnvironment> = DocsVisibility.live
        ) {
            self.id = id
            self.page = page
            self.category = category
            self.why = why
            self.impact = impact
            self.opened = opened
            self.by = by
            self.status = status
            self.subjects = subjects
            self.about = about
            self.prompted = prompted
            self.from = from
            self.visibility = visibility
        }

        public var title: String {
            page.title
        }

        public var closing: Closing? {
            guard case .closed(let closing) = status else { return nil }
            return closing
        }

        public var isOpen: Bool {
            closing == nil
        }

        /// The entry or article that answers it, once it is answered.
        public var answer: Answer? {
            guard case .answered(let answer) = closing?.ending else { return nil }
            return answer
        }
    }

    /// A person's verdict on an entry: that they read it against what it
    /// rests on and it stands.
    struct Assessment: Sendable {
        public let by: String
        public let day: Day

        public init(
            by: String,
            _ day: Day
        ) {
            self.by = by
            self.day = day
        }
    }

    /// A work outside the site: a paper, a book. One from a catalogue
    /// (`References`) is cited by name, with its card and its place in the
    /// page's references.
    struct Citation: Sendable {
        /// The catalogued work; nil for one written out by hand.
        public let work: (any Referencable)?
        /// As a reference line ("Perone (2003): Negative effects …").
        public let reference: String
        /// Nil for a work without a page of its own.
        public let url: String?
        /// Where in it ("p. 9").
        public let place: String?

        public init(
            _ reference: String,
            url: String? = nil,
            at place: String? = nil
        ) {
            self.work = nil
            self.reference = reference
            self.url = url
            self.place = place
        }

        public init(
            _ work: any Referencable,
            at place: String? = nil
        ) {
            self.work = work
            self.reference = work.formatted(.apa_like)
            self.url = work.url
            self.place = place
        }

        /// Cited by name in the text; nil without a catalogued work.
        public var named: WebComponents.Citation? {
            work.map { $0.cited($0.shortName, comment: place) }
        }
    }

    /// A dated, signed addition to one or more inquiries.
    struct InquiryEntry: Sendable {
        public enum Kind: String, CaseIterable, Sendable {
            /// What a source says.
            case reading
            /// Something established: checked, counted, tried.
            case finding
            /// What we make of it.
            case interpretation
            /// Seen in practice.
            case observation
            case objection
            /// A proposed answer.
            case answer
        }

        public let id: String
        public let day: Day
        public let kind: Kind
        /// What it says, in a few words: its heading and its line in the
        /// contents.
        public let title: String
        public let authorship: Authorship
        /// Paragraphs.
        public let text: [String]
        /// The inquiries it hangs on, by id; the first is where its feed
        /// post leads.
        public internal(set) var inquiries: [String]
        /// The claims it is evidence on, and how it bears on each.
        public internal(set) var bears: [Evidence]
        /// The records (sources, topics) it rests on.
        public let rests: [Pin]
        /// The works outside the site it rests on.
        public let cites: [Citation]
        /// Nil until a person has assessed it: a draft.
        public let assessed: Assessment?
        public let visibility: Set<BuildEnvironment>

        public init(
            id: String,
            _ day: Day,
            _ kind: Kind,
            _ title: String,
            by authorship: Authorship,
            on inquiries: [String] = [],
            bears: [Evidence] = [],
            rests: [Pin] = [],
            cites: [Citation] = [],
            assessed: Assessment? = nil,
            visibility: Set<BuildEnvironment> = DocsVisibility.live,
            _ text: [String]
        ) {
            self.id = id
            self.day = day
            self.kind = kind
            self.title = title
            self.authorship = authorship
            self.text = text
            self.inquiries = inquiries
            self.bears = bears
            self.rests = rests
            self.cites = cites
            self.assessed = assessed
            self.visibility = visibility
        }
    }
}

// MARK: - Derived

public extension DocsCompendium {
    func inquiry(
        _ id: String
    ) -> Inquiry? {
        inquiries.first { $0.id == id }
    }

    func entry(
        _ id: String
    ) -> InquiryEntry? {
        entries.first { $0.id == id }
    }

    /// An inquiry's entries, oldest first.
    func entries(
        on id: String
    ) -> [InquiryEntry] {
        entries.enumerated().filter { $0.element.inquiries.contains(id) }
            .sorted { $0.element.day != $1.element.day ? $0.element.day < $1.element.day : $0.offset < $1.offset }
            .map(\.element)
    }

    /// The inquiries about a record, open ones first.
    func inquiries(
        about id: String
    ) -> [Inquiry] {
        let asked = inquiries.filter { $0.about.contains(id) }
        return asked.filter(\.isOpen) + asked.filter { !$0.isOpen }
    }

    /// The inquiries that came out of this one or out of an entry on it.
    func followUps(
        of inquiry: Inquiry
    ) -> [Inquiry] {
        let entries = Set(entries(on: inquiry.id).map(\.id))
        return inquiries.filter { other in
            other.id != inquiry.id && other.from.contains { $0 == inquiry.id || entries.contains($0) }
        }
    }

    /// The articles that answer an inquiry, newest first.
    func articles(
        answering id: String
    ) -> [Article] {
        articles.filter { $0.answers.contains(id) }.sorted { $0.day > $1.day }
    }

    /// Where an entry is read: its anchor on its first inquiry's page, or
    /// on its first claim's.
    func href(
        of entry: InquiryEntry
    ) -> String? {
        (entry.inquiries.compactMap { inquiry($0)?.page.href } + entry.bears.compactMap { claim($0.claim)?.page.href })
            .first.map { "\($0)#\(entry.id)" }
    }

    /// What a closed inquiry says at the top: its conclusion, or the
    /// opening of what answers it, and where to read on.
    struct Conclusion: Sendable, Equatable {
        public let text: String
        /// The entry (`#id`, on the same page) or the article; nil when it
        /// ended without an answer.
        public let href: String?
    }

    /// Nil for an open inquiry, and for a closed one with nothing to say.
    func conclusion(
        of inquiry: Inquiry,
        limit: Int = 420
    ) -> Conclusion? {
        guard let closing = inquiry.closing else { return nil }
        var text = closing.conclusion
        var href: String?
        switch inquiry.answer {
        case .entry(let id):
            if let entry = entry(id) {
                text = text ?? entry.text.first
                href = "#\(entry.id)"
            }
        case .article(let id):
            if let article = articles.first(where: { $0.id == id }) {
                text = text ?? article.page.summary
                href = article.page.href
            }
        case .claim(let id):
            if let claim = claim(id) {
                text = text ?? "\(claim.title) \(claim.standing?.text.first ?? "")".trimmingCharacters(in: .whitespaces)
                href = claim.page.href
            }
        case nil:
            break
        }
        return text.map { Conclusion(text: Self.cropped($0, to: limit), href: href) }
    }

    /// `text` cut at a word, with an ellipsis, when longer than `limit`.
    internal static func cropped(
        _ text: String,
        to limit: Int
    ) -> String {
        guard text.count > limit else { return text }
        let head = text.prefix(limit)
        let end = head.lastIndex(of: " ") ?? head.endIndex
        return head[..<end].trimmingCharacters(in: CharacterSet(charactersIn: " ,;:.")) + "…"
    }

    /// What exists in a build: inquiries and entries outside it are gone,
    /// and so is every mention of them.
    func visible(
        in environment: BuildEnvironment
    ) -> DocsCompendium {
        let kept = inquiries.filter { $0.visibility.contains(environment) }
        let ids = Set(kept.map(\.id))
        let claimed = claims.filter { $0.visibility.contains(environment) }
        let claimIDs = Set(claimed.map(\.id))
        let entries = entries.compactMap { entry -> InquiryEntry? in
            guard entry.visibility.contains(environment) else { return nil }
            var entry = entry
            entry.inquiries.removeAll { !ids.contains($0) }
            entry.bears.removeAll { !claimIDs.contains($0.claim) }
            return entry.inquiries.isEmpty && entry.bears.isEmpty ? nil : entry
        }
        let logged = Set(entries.map(\.id))
        return DocsCompendium(
            records: records,
            articles: articles.map { article in
                var article = article
                article.answers.removeAll { !ids.contains($0) }
                article.pins.removeAll { pin in pin.entry.map { !logged.contains($0) } ?? false }
                return article
            },
            notices: notices,
            inquiries: kept.map { inquiry in
                var inquiry = inquiry
                inquiry.from.removeAll { !ids.contains($0) && !logged.contains($0) }
                return inquiry
            },
            entries: entries,
            claims: claimed.map { claim in
                var claim = claim
                claim.answers.removeAll { !ids.contains($0) }
                for index in claim.reconciliations.indices {
                    claim.reconciliations[index].weighs.removeAll { !logged.contains($0) }
                }
                return claim
            },
            studies: studies.filter { $0.visibility.contains(environment) },
            research: research
        )
    }

    /// A post per inquiry opened, per entry added and per inquiry closed.
    internal var inquiryPosts: [FeedEntry] {
        var posts: [FeedEntry] = []
        for inquiry in inquiries {
            posts.append(
                FeedEntry(
                    day: inquiry.opened,
                    change: .published,
                    kind: Self.inquiryKind,
                    recordKind: nil,
                    title: inquiry.title,
                    href: inquiry.page.href,
                    text: inquiry.why ?? inquiry.page.summary ?? "",
                    comment: nil,
                    summary: nil,
                    by: [inquiry.by.signature],
                    release: nil,
                    subjects: inquiry.subjects,
                    records: [inquiry.id] + inquiry.about,
                    authorship: inquiry.by.facet
                )
            )
        }
        for entry in entries {
            let inquiry = entry.inquiries.compactMap { self.inquiry($0) }.first
            let claim = entry.bears.compactMap { self.claim($0.claim) }.first
            guard let title = inquiry?.title ?? claim?.title, let href = href(of: entry) else { continue }
            posts.append(
                FeedEntry(
                    day: entry.day,
                    change: .commentary,
                    kind: Self.entryKind,
                    recordKind: nil,
                    title: title,
                    href: href,
                    text: entry.text.first ?? "",
                    comment: nil,
                    summary: entry.title,
                    by: [entry.authorship.signature],
                    release: nil,
                    subjects: inquiry?.subjects ?? claim?.subjects ?? [],
                    records: entry.inquiries + entry.bears.map(\.claim) + entry.rests.compactMap(\.record),
                    authorship: entry.authorship.facet,
                    draft: entry.assessed == nil,
                    isEvidence: inquiry == nil
                )
            )
        }
        for inquiry in inquiries {
            guard let closing = inquiry.closing else { continue }
            posts.append(
                FeedEntry(
                    day: closing.day,
                    change: .updated,
                    kind: Self.inquiryKind,
                    recordKind: nil,
                    title: inquiry.title,
                    href: inquiry.page.href,
                    text: conclusion(of: inquiry)?.text ?? "",
                    comment: nil,
                    summary: nil,
                    by: [closing.by],
                    release: nil,
                    subjects: inquiry.subjects,
                    records: [inquiry.id] + inquiry.about,
                    authorship: nil,
                    closes: true
                )
            )
        }
        return posts
    }

    /// What is wrong with a pin: an unknown target, or a day that is not
    /// one of the record's revisions.
    internal func problem(
        with pin: Pin
    ) -> String? {
        switch pin.target {
        case .record(let id):
            guard let record = record(id) else { return "unknown record \(id)" }
            guard let day = pin.at, !record.revisions.contains(where: { $0.day == day }) else { return nil }
            return "\(id) at \(day.iso), which is not one of its revisions"
        case .entry(let id):
            guard let entry = entry(id) else { return "unknown entry \(id)" }
            return entry.assessed == nil ? "\(id), which nobody has assessed" : nil
        }
    }

    internal var inquiryDiagnostics: [String] {
        var problems: [String] = []
        var seen: Set<String> = Set(records.map(\.id) + articles.map(\.id) + inquiries.map(\.id) + claims.map(\.id))
        for id in entries.map(\.id) + claims.flatMap(\.reconciliations).map(\.id) where !seen.insert(id).inserted {
            problems.append("duplicate id \(id)")
        }
        for inquiry in inquiries {
            for record in inquiry.about where self.record(record) == nil {
                problems.append("\(inquiry.id): about unknown record \(record)")
            }
            for pin in inquiry.prompted {
                if let problem = problem(with: pin) { problems.append("\(inquiry.id): prompted by \(problem)") }
            }
            for origin in inquiry.from {
                if origin == inquiry.id {
                    problems.append("\(inquiry.id): came out of itself")
                } else if self.inquiry(origin) == nil, entry(origin) == nil {
                    problems.append("\(inquiry.id): came out of unknown \(origin)")
                }
            }
            if let closing = inquiry.closing {
                problems += self.problems(closing, of: inquiry).map { "\(inquiry.id): \($0)" }
            }
        }
        // a line of inquiry never leads back to where it started (an entry
        // may hang on the inquiry it gave rise to as well: that is not the
        // inquiry coming out of itself)
        func parents(
            _ inquiry: Inquiry
        ) -> [String] {
            inquiry.from.flatMap { origin in
                self.inquiry(origin) != nil ? [origin] : (entry(origin)?.inquiries.filter { $0 != inquiry.id } ?? [])
            }
        }
        for inquiry in inquiries {
            var reached: Set<String> = []
            var next = parents(inquiry)
            while let id = next.popLast() {
                guard reached.insert(id).inserted else { continue }
                if id == inquiry.id {
                    problems.append("\(inquiry.id): its line of inquiry leads back to itself")
                    break
                }
                next += self.inquiry(id).map(parents) ?? []
            }
        }
        for entry in entries {
            if entry.inquiries.isEmpty, entry.bears.isEmpty {
                problems.append("\(entry.id): on no inquiry and no claim")
            }
            if entry.title.isEmpty || entry.text.isEmpty {
                problems.append("\(entry.id): no \(entry.title.isEmpty ? "title" : "text")")
            }
            for id in entry.inquiries {
                guard let inquiry = inquiry(id) else {
                    problems.append("\(entry.id): on unknown inquiry \(id)")
                    continue
                }
                // the one an inquiry came out of was there first
                if entry.day < inquiry.opened, !inquiry.from.contains(entry.id) {
                    problems.append("\(entry.id): older than \(id), which it is on")
                }
            }
            for work in entry.cites where work.reference.isEmpty || work.url.map({ !$0.hasPrefix("https://") }) ?? false {
                problems.append("\(entry.id): cites a work without a reference or with a link that is not https")
            }
            for pin in entry.rests {
                if let problem = problem(with: pin) { problems.append("\(entry.id): rests on \(problem)") }
            }
            if let assessed = entry.assessed {
                if assessed.day < entry.day {
                    problems.append("\(entry.id): assessed before it was written")
                }
                if assessed.by.isEmpty {
                    problems.append("\(entry.id): assessed by nobody")
                }
            }
        }
        for article in articles {
            for id in article.answers {
                guard inquiry(id) != nil else {
                    problems.append("\(article.id): answers unknown inquiry \(id)")
                    continue
                }
                if !entries(on: id).contains(where: { $0.assessed != nil }) {
                    problems.append("\(article.id): answers \(id), which has no assessed entry to rest on")
                }
            }
        }
        return problems
    }

    private func problems(
        _ closing: Inquiry.Closing,
        of inquiry: Inquiry
    ) -> [String] {
        var problems: [String] = []
        if closing.day < inquiry.opened {
            problems.append("closed before it was opened")
        }
        if closing.by.isEmpty {
            problems.append("closed by nobody")
        }
        switch closing.ending {
        case .answered(.entry(let id)):
            guard let entry = entry(id), entry.inquiries.contains(inquiry.id) else {
                problems.append("answered by \(id), which is not an entry on it")
                break
            }
            if entry.assessed == nil { problems.append("answered by \(id), which nobody has assessed") }
            if closing.day < entry.day { problems.append("closed before \(id), which answers it") }
        case .answered(.article(let id)):
            guard let article = articles.first(where: { $0.id == id }) else {
                problems.append("answered by unknown article \(id)")
                break
            }
            if !article.answers.contains(inquiry.id) { problems.append("answered by \(id), which does not say it answers it") }
            if closing.day < article.day { problems.append("closed before \(id), which answers it") }
        case .answered(.claim(let id)):
            guard let claim = claim(id) else {
                problems.append("answered by unknown claim \(id)")
                break
            }
            if !claim.answers.contains(inquiry.id) { problems.append("answered by \(id), which does not say it answers it") }
            if !verdict(of: claim).isSettled { problems.append("answered by \(id), which is not settled") }
            if let standing = claim.standing, closing.day < standing.day { problems.append("closed before \(id) was settled") }
        case .dropped:
            if closing.conclusion == nil { problems.append("dropped without saying why") }
        case .split:
            if followUps(of: inquiry).isEmpty { problems.append("split, but no inquiry came out of it") }
        }
        return problems
    }
}
