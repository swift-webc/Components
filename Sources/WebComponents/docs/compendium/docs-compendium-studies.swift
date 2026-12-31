import Constructors
import Primitives
import Provenance
import References
import Research

// Studies: how we find something out ourselves. The study is Research's
// `Study`, which knows its phases and rules; here it gets a page, and its
// ids are held against the inquiries, claims and entries around it.
//
// A study answers nothing and carries no verdict. What it finds is written
// as entries, and those are weighed as any other evidence.
public extension DocsCompendium {
    /// The feed's facet value for studies.
    static let studyKind = "study"

    struct StudyPage: Sendable {
        public let page: Site.Page
        public let study: Study
        public let by: Authorship
        /// The catalogued works its appraisals read, so the page can cite
        /// them: an appraisal names its work by id alone.
        public let works: [any Referencable]
        /// What raised the question, before the plan. Outside the frozen plan,
        /// so it can grow; written after the result, it should say so.
        public let background: [DocsSection]
        /// What we make of the result, after the studies it rests on.
        public let discussion: [DocsSection]
        public let subjects: [Subject]
        public let visibility: Set<BuildEnvironment>

        public init(
            page: Site.Page,
            study: Study,
            by: Authorship,
            works: [any Referencable] = [],
            background: [DocsSection] = [],
            discussion: [DocsSection] = [],
            subjects: [Subject] = [],
            visibility: Set<BuildEnvironment> = DocsVisibility.live
        ) {
            self.page = page
            self.study = study
            self.by = by
            self.works = works
            self.background = background
            self.discussion = discussion
            self.subjects = subjects
            self.visibility = visibility
        }

        public var id: String {
            study.id.raw
        }

        public var title: String {
            page.title
        }
    }

    func study(
        _ id: String
    ) -> StudyPage? {
        studies.first { $0.id == id }
    }

    /// The studies that serve an inquiry or a claim, the unfinished first.
    func studies(
        on id: String
    ) -> [StudyPage] {
        let serving = studies.filter { $0.study.addresses.contains { $0.id.raw == id } }
        return serving.filter { $0.study.ending == nil } + serving.filter { $0.study.ending != nil }
    }
}

// MARK: - Derived

extension DocsCompendium.Day {
    /// A research day is an existing day: always convertible.
    init(
        _ day: ResearchDay
    ) {
        self = Self(iso: day.raw)!
    }
}

extension DocsCompendium {
    /// A post per step that is dated: planned, frozen, reported, ended.
    var studyPosts: [FeedEntry] {
        studies.flatMap { held -> [FeedEntry] in
            let study = held.study
            func post(
                _ day: Day,
                _ step: Study.Phase,
                _ text: String,
                by: String,
                authorship: String? = nil
            ) -> FeedEntry {
                FeedEntry(
                    day: day,
                    change: step == .planned ? .published : .updated,
                    kind: Self.studyKind,
                    recordKind: nil,
                    title: held.title,
                    href: held.page.href,
                    text: text,
                    comment: nil,
                    summary: nil,
                    by: [by],
                    release: nil,
                    subjects: held.subjects,
                    records: [held.id] + study.addresses.map(\.id.raw),
                    authorship: authorship,
                    closes: step == .closed || step == .stopped,
                    step: step
                )
            }
            var posts: [FeedEntry] = []
            if let day = Day(iso: study.provenance.date) {
                posts.append(post(day, .planned, held.page.summary ?? study.plan?.question ?? "", by: held.by.signature, authorship: held.by.facet))
            }
            if let frozen = study.frozen {
                posts.append(post(Day(frozen.day), .frozen, study.plan?.question ?? "", by: frozen.by))
            }
            if let result = study.result {
                posts.append(post(Day(result.day), .analysed, result.summary, by: held.by.signature, authorship: held.by.facet))
            }
            switch study.ending {
            case .closed(let closing): posts.append(post(Day(closing.day), .closed, study.result?.summary ?? "", by: closing.by))
            case .stopped(let day, let by, let reason): posts.append(post(Day(day), .stopped, reason, by: by))
            case nil: break
            }
            return posts
        }
    }

    /// Research's own rules, and every id a study names held against what
    /// is declared here.
    var studyDiagnostics: [String] {
        var problems = Notebook.merged([research, Notebook(studies: studies.map(\.study))])
            .diagnostics()
            .filter { $0.severity == .error }
            .map { "\($0.id): \($0.message)" }
        var seen = Set(records.map(\.id) + articles.map(\.id) + inquiries.map(\.id) + claims.map(\.id) + entries.map(\.id) + claims.flatMap(\.reconciliations).map(\.id))
        for held in studies {
            let study = held.study
            func report(
                _ problem: String
            ) {
                problems.append("\(held.id): \(problem)")
            }
            if !seen.insert(held.id).inserted { report("duplicate id") }
            if Day(iso: study.provenance.date) == nil { report("made on no day (\(study.provenance.date))") }
            for address in study.addresses {
                switch address {
                case .inquiry(let id): if inquiry(id.raw) == nil { report("serves unknown inquiry \(id)") }
                case .claim(let id): if claim(id.raw) == nil { report("serves unknown claim \(id)") }
                }
            }
            for appraisal in appraisals(of: held) where !held.works.contains(where: { $0.public_name_or_id == appraisal.work }) {
                report("rests on \(appraisal.work), which it does not hold as a work")
            }
            for gap in study.result?.gaps ?? [] {
                if let id = gap.inquiry, inquiry(id.raw) == nil { report("the gap \(gap.id) became unknown inquiry \(id)") }
            }
            guard case .closed(let closing) = study.ending else { continue }
            let entered = closing.entries.compactMap { entry($0.raw) }
            for id in closing.entries where entry(id.raw) == nil { report("entered as unknown entry \(id)") }
            for address in study.addresses {
                let id = address.id.raw
                if !entered.contains(where: { $0.inquiries.contains(id) || $0.bears.contains { $0.claim == id } }) {
                    report("closed, and no entry of it is on \(id)")
                }
            }
            for weighing in closing.weighed {
                guard let reconciliation = claim(weighing.claim.raw)?.reconciliations.first(where: { $0.id == weighing.reconciliation.raw }) else {
                    report("weighed in \(weighing.reconciliation), which \(weighing.claim) does not have")
                    continue
                }
                if !entered.contains(where: { reconciliation.weighs.contains($0.id) }) {
                    report("weighed in \(weighing.reconciliation), which leaves its entries out")
                }
            }
            for consequence in closing.consequences {
                if case .inquiryOpened(let id) = consequence, inquiry(id.raw) == nil { report("opened unknown inquiry \(id)") }
            }
        }
        return problems
    }
}
