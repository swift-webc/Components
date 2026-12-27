import Constructors
import Primitives
import Provenance
import Research

// Claims: what we say is so, set against the evidence.
//
// An inquiry asks and ends with an answer; a claim asserts and carries a
// verdict, which new evidence can put in doubt again. A claim may be one of
// several expected answers to an inquiry, or stand on its own.
//
// Evidence is an inquiry's entry, or one written for the claim alone. How it
// bears is said on the tie, never on the entry: one finding may support one
// claim and contradict another. The verdict is never counted from the
// evidence; a person's reconciliation gives it.
public extension DocsCompendium {
    /// The feed's facet value for claims and their reconciliations.
    static let claimKind = "claim"

    /// Supports, contradicts, qualifies, or context.
    typealias Bearing = Statement.Relation

    /// How an entry bears on a claim.
    struct Evidence: Sendable {
        public let claim: String
        public let bearing: Bearing
        /// Why it bears that way, where the entry does not say so itself.
        public let note: String?

        public init(
            _ bearing: Bearing,
            _ claim: String,
            _ note: String? = nil
        ) {
            self.claim = claim
            self.bearing = bearing
            self.note = note
        }

        public static func supports(
            _ claim: String,
            _ note: String? = nil
        ) -> Self {
            .init(.supports, claim, note)
        }

        public static func contradicts(
            _ claim: String,
            _ note: String? = nil
        ) -> Self {
            .init(.contradicts, claim, note)
        }

        /// Neither for nor against as it stands: a limit, a nuance.
        public static func qualifies(
            _ claim: String,
            _ note: String? = nil
        ) -> Self {
            .init(.qualifies, claim, note)
        }

        public static func context(
            _ claim: String,
            _ note: String? = nil
        ) -> Self {
            .init(.context, claim, note)
        }
    }

    struct Claim: Sendable {
        /// What we thought before the evidence was in. It is not changed
        /// afterwards.
        public enum Expectation: String, CaseIterable, Sendable {
            case plausible
            case implausible
        }

        public enum Verdict: String, CaseIterable, Sendable {
            /// Nobody has weighed the evidence, and it does not disagree.
            case undetermined
            /// Evidence on both sides, not reconciled.
            case contested
            case supported
            case refuted

            public var isSettled: Bool {
                self == .supported || self == .refuted
            }
        }

        /// The evidence weighed together, by whom, and what it comes to.
        /// It gives the verdict once a person has assessed it.
        public struct Reconciliation: Sendable {
            public enum Outcome: Sendable {
                case supported
                case refuted
                /// It holds as worded now, which is less than it said:
                /// `from` keeps the earlier wording.
                case narrowed(from: String)
                /// `settledBy` says what would decide it.
                case unresolved(settledBy: String)

                public var id: String {
                    switch self {
                    case .supported: "supported"
                    case .refuted: "refuted"
                    case .narrowed: "narrowed"
                    case .unresolved: "unresolved"
                    }
                }

                public var verdict: Verdict {
                    switch self {
                    case .supported, .narrowed: .supported
                    case .refuted: .refuted
                    case .unresolved: .contested
                    }
                }
            }

            public let id: String
            public let day: Day
            public let authorship: Authorship
            public let outcome: Outcome
            /// The entries weighed, by id.
            public internal(set) var weighs: [String]
            /// Paragraphs; the first one is shown with the verdict.
            public let text: [String]
            public let assessed: Assessment?

            public init(
                id: String,
                _ day: Day,
                _ outcome: Outcome,
                by authorship: Authorship,
                weighs: [String],
                assessed: Assessment? = nil,
                _ text: [String]
            ) {
                self.id = id
                self.day = day
                self.authorship = authorship
                self.outcome = outcome
                self.weighs = weighs
                self.text = text
                self.assessed = assessed
            }
        }

        public let id: String
        /// The claim itself is the page's title.
        public let page: Site.Page
        public let category: Inquiry.Category
        /// Why it matters whether it is so.
        public let why: String?
        public let impact: Inquiry.Impact?
        public let stated: Day
        public let by: Authorship
        /// Nil when nobody recorded one.
        public let expected: Expectation?
        /// What we would have to see to give it up.
        public let refutedBy: String
        public let subjects: [Subject]
        /// The records it is about, by id.
        public let about: [String]
        /// The inquiries it is an expected answer to, by id.
        public internal(set) var answers: [String]
        /// Oldest first.
        public internal(set) var reconciliations: [Reconciliation]
        public let visibility: Set<BuildEnvironment>

        public init(
            id: String,
            page: Site.Page,
            category: Inquiry.Category,
            why: String? = nil,
            impact: Inquiry.Impact? = nil,
            stated: Day,
            by: Authorship,
            expected: Expectation? = nil,
            refutedBy: String,
            subjects: [Subject] = [],
            about: [String] = [],
            answers: [String] = [],
            reconciliations: [Reconciliation] = [],
            visibility: Set<BuildEnvironment> = DocsVisibility.live
        ) {
            self.id = id
            self.page = page
            self.category = category
            self.why = why
            self.impact = impact
            self.stated = stated
            self.by = by
            self.expected = expected
            self.refutedBy = refutedBy
            self.subjects = subjects
            self.about = about
            self.answers = answers
            self.reconciliations = reconciliations
            self.visibility = visibility
        }

        public var title: String {
            page.title
        }

        /// The one that gives the verdict: the newest a person has assessed.
        public var standing: Reconciliation? {
            reconciliations.last { $0.assessed != nil }
        }
    }
}

// MARK: - Derived

public extension DocsCompendium {
    func claim(
        _ id: String
    ) -> Claim? {
        claims.first { $0.id == id }
    }

    /// The entries on a claim with how each bears on it, oldest first.
    func evidence(
        on id: String
    ) -> [(entry: InquiryEntry, tie: Evidence)] {
        entries.enumerated()
            .compactMap { offset, entry in
                entry.bears.first { $0.claim == id }.map { (offset: offset, entry: entry, tie: $0) }
            }
            .sorted { $0.entry.day != $1.entry.day ? $0.entry.day < $1.entry.day : $0.offset < $1.offset }
            .map { ($0.entry, $0.tie) }
    }

    func verdict(
        of claim: Claim
    ) -> Claim.Verdict {
        if let standing = claim.standing { return standing.outcome.verdict }
        let bearings = Set(evidence(on: claim.id).map(\.tie.bearing))
        return bearings.isSuperset(of: [.supports, .contradicts]) ? .contested : .undetermined
    }

    /// The evidence the standing reconciliation has not seen: with any, the
    /// verdict is out of date.
    func unweighed(
        on claim: Claim
    ) -> [InquiryEntry] {
        guard let standing = claim.standing else { return [] }
        return evidence(on: claim.id)
            .filter { $0.tie.bearing != .context && !standing.weighs.contains($0.entry.id) }
            .map(\.entry)
    }

    func claims(
        about id: String
    ) -> [Claim] {
        claims.filter { $0.about.contains(id) }
    }

    /// The expected answers to an inquiry.
    func claims(
        answering id: String
    ) -> [Claim] {
        claims.filter { $0.answers.contains(id) }
    }

    /// When something last happened on a claim.
    func lastActivity(
        on claim: Claim
    ) -> Day {
        ([claim.stated] + claim.reconciliations.map(\.day) + evidence(on: claim.id).map(\.entry.day)).max() ?? claim.stated
    }

    /// A post per claim stated and per reconciliation.
    internal var claimPosts: [FeedEntry] {
        claims.flatMap { claim -> [FeedEntry] in
            func post(
                _ day: Day,
                _ change: Site.Revision.Kind,
                href: String,
                text: String,
                by: Authorship,
                draft: Bool = false,
                closes: Bool = false
            ) -> FeedEntry {
                FeedEntry(
                    day: day,
                    change: change,
                    kind: Self.claimKind,
                    recordKind: nil,
                    title: claim.title,
                    href: href,
                    text: text,
                    comment: nil,
                    summary: nil,
                    by: [by.signature],
                    release: nil,
                    subjects: claim.subjects,
                    records: [claim.id] + claim.about + claim.answers,
                    authorship: by.facet,
                    draft: draft,
                    closes: closes
                )
            }
            return [post(claim.stated, .published, href: claim.page.href, text: claim.why ?? claim.page.summary ?? "", by: claim.by)]
                + claim.reconciliations.map {
                    post($0.day, .updated, href: "\(claim.page.href)#\($0.id)", text: $0.text.first ?? "", by: $0.authorship, draft: $0.assessed == nil, closes: true)
                }
        }
    }

    internal var claimDiagnostics: [String] {
        var problems: [String] = []
        for claim in claims {
            func report(
                _ problem: String
            ) {
                problems.append("\(claim.id): \(problem)")
            }
            if claim.refutedBy.isEmpty { report("does not say what would refute it") }
            for id in claim.about where record(id) == nil { report("about unknown record \(id)") }
            for id in claim.answers where inquiry(id) == nil { report("answers unknown inquiry \(id)") }

            let evidence = evidence(on: claim.id).filter { $0.tie.bearing != .context }
            if claim.expected != nil, let early = evidence.first(where: { $0.entry.day < claim.stated }) {
                report("expects an outcome after \(early.entry.id) was in")
            }
            if claim.reconciliations.map(\.day) != claim.reconciliations.map(\.day).sorted() {
                report("reconciliations not oldest first")
            }
            for reconciliation in claim.reconciliations {
                problems += self.problems(with: reconciliation, on: claim, evidence).map { "\(reconciliation.id): \($0)" }
            }
        }
        for entry in entries {
            var seen: Set<String> = []
            for tie in entry.bears {
                if claim(tie.claim) == nil { problems.append("\(entry.id): bears on unknown claim \(tie.claim)") }
                if !seen.insert(tie.claim).inserted { problems.append("\(entry.id): bears twice on \(tie.claim)") }
            }
        }
        return problems
    }

    private func problems(
        with reconciliation: Claim.Reconciliation,
        on claim: Claim,
        _ evidence: [(entry: InquiryEntry, tie: Evidence)]
    ) -> [String] {
        var problems: [String] = []
        if reconciliation.text.isEmpty { problems.append("no text") }
        if reconciliation.weighs.isEmpty { problems.append("weighs nothing") }
        if reconciliation.day < claim.stated { problems.append("older than its claim") }
        for id in reconciliation.weighs {
            guard let weighed = evidence.first(where: { $0.entry.id == id })?.entry else {
                problems.append("weighs \(id), which is no evidence on \(claim.id)")
                continue
            }
            if weighed.day > reconciliation.day { problems.append("weighs \(id), which is newer") }
            if reconciliation.assessed != nil, weighed.assessed == nil {
                problems.append("assessed, but weighs \(id), which nobody has assessed")
            }
        }
        // what was already there has to be in it: leaving it out would hide it
        for item in evidence where item.entry.day < reconciliation.day && !reconciliation.weighs.contains(item.entry.id) {
            problems.append("leaves out \(item.entry.id), which was there")
        }
        if let assessed = reconciliation.assessed {
            if assessed.by.isEmpty { problems.append("assessed by nobody") }
            if assessed.day < reconciliation.day { problems.append("assessed before it was written") }
        }
        let bearings = Set(evidence.filter { reconciliation.weighs.contains($0.entry.id) }.map(\.tie.bearing))
        switch reconciliation.outcome {
        case .supported, .narrowed:
            if !bearings.contains(.supports) { problems.append("finds it supported with no support") }
        case .refuted:
            if !bearings.contains(.contradicts) { problems.append("finds it refuted with nothing against it") }
        case .unresolved(let settledBy):
            if settledBy.isEmpty { problems.append("unresolved without saying what would settle it") }
        }
        return problems
    }
}
