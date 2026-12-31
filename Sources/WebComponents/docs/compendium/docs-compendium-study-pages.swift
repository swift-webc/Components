import Constructors
import HTML
import Provenance
import References
import Research

// A study as a page: where it stands, its profile, what it is for, the plan
// with what could come out, then the data, the result and what followed.

public extension DocsCompendium {
    func chapter(
        _ held: StudyPage,
        _ presentation: Presentation = .init()
    ) -> DocsCategory {
        let compendium = self
        let copy = presentation.copy
        let study = held.study
        return DocsCategory(
            id: held.id,
            label: held.title,
            subtitle: "\(copy.studies.study) · \(Self.standing(held, copy))",
            description: held.page.summary ?? study.plan?.question ?? "",
            href: held.page.href,
            notice: {
                [Self.progress(study, copy), Self.profile(held, copy)]
            },
            sections: [compendium.purpose(study, copy)]
                + held.background
                + [
                    compendium.plan(study, copy),
                    Self.gathered(study, copy),
                    compendium.result(study, copy),
                    compendium.appraised(held, copy),
                ].compactMap { $0 }
                + held.discussion
                + [compendium.followed(study, copy)].compactMap { $0 },
            entryCount: 0,
            visibility: held.visibility
        )
    }

    /// The phase in a word.
    static func standing(
        _ held: StudyPage,
        _ copy: Copy = .english
    ) -> String {
        let phase = held.study.phase.rawValue
        return copy.studies.phases[phase] ?? phase
    }

    // MARK: - The top

    /// The phases in order, the ones behind it marked done. A stopped study
    /// shows how far it came.
    static func progress(
        _ study: Study,
        _ copy: Copy = .english
    ) -> any HTMLNode {
        let words = copy.studies
        let phase = study.phase
        let order: [Study.Phase] = [.question, .planned, .frozen, .collecting, .analysed, .reviewed, .closed]
        let reached = phase == .stopped ? study.reached : phase
        let position = order.firstIndex(of: reached) ?? 0
        return HTML.section(["class": "wc-docs-study", "aria-label": words.progress]) {
            HTML.ol(["class": "wc-docs-study__phases"]) {
                for (index, step) in order.enumerated() {
                    let current = index == position && phase != .stopped
                    let state = current ? "current" : index <= position ? "done" : "ahead"
                    let label = "wc-docs-study__phase wc-docs-study__phase--\(state)"
                    HTML.li(current ? ["class": label, "aria-current": "step"] : ["class": label]) {
                        HTML.text(words.phases[step.rawValue] ?? step.rawValue)
                    }
                }
                if phase == .stopped {
                    HTML.li(["class": "wc-docs-study__phase wc-docs-study__phase--stopped", "aria-current": "step"]) {
                        HTML.text(words.phases[phase.rawValue] ?? phase.rawValue)
                    }
                }
            }
            HTML.p(["class": "wc-docs-study__note"]) { HTML.text(words.phaseNotes[phase.rawValue] ?? "") }
        }
    }

    static func profile(
        _ held: StudyPage,
        _ copy: Copy = .english
    ) -> any HTMLNode {
        let words = copy.studies
        let study = held.study
        return HTML.el(.dl, ["class": "wc-docs-profile", "aria-label": words.profile]) {
            fact(words.design) { [HTML.text(designName(study.design, copy))] }
            fact(words.data) { [HTML.text(words.origins[study.data.rawValue] ?? study.data.rawValue)] }
            fact(words.instrument) { [HTML.text(study.instruments.map { words.instruments[$0.rawValue] ?? $0.rawValue }.joined(separator: ", "))] }
            fact(words.by) { [author(held.by, copy)] }
            fact(words.frozen) {
                guard let frozen = study.frozen else {
                    return [HTML.span(["class": "wc-docs-note"]) { HTML.text(words.notFrozen) }]
                }
                return [
                    date(Day(frozen.day), copy),
                    HTML.span { HTML.text(copy.filled(words.frozenBy, ["name": frozen.by])) },
                    HTML.span(["class": "wc-docs-note", "title": frozen.digest.raw]) { HTML.text(String(frozen.digest.raw.prefix(12))) },
                ]
            }
            if let interest = study.interest {
                fact(words.interest) { [HTML.text(interest)] }
            }
        }
    }

    internal static func designName(
        _ design: StudyDesign,
        _ copy: Copy
    ) -> String {
        copy.studies.designs[design.rawValue] ?? design.title
    }

    // MARK: - Sections

    /// The inquiries and claims it serves, what was known, and what its
    /// design can carry.
    internal func purpose(
        _ study: Study,
        _ copy: Copy
    ) -> DocsSection {
        let compendium = self
        let words = copy.studies
        return DocsSection.structural(
            id: "purpose",
            items: [
                DocsItem(
                    id: "serves",
                    title: words.serves,
                    summary: words.servesSummary,
                    body: {
                        [
                            HTML.ul(["class": "wc-docs-meta"]) {
                                for address in study.addresses {
                                    if let inquiry = compendium.inquiry(address.id.raw) {
                                        Self.linked(copy.inquiries.inquiry, inquiry.title, inquiry.page.href, tag: Self.standing(inquiry, copy), card: Self.card(inquiry, copy))
                                    } else if let claim = compendium.claim(address.id.raw) {
                                        Self.linked(copy.claims.claim, claim.title, claim.page.href, tag: compendium.standing(claim, copy), card: compendium.card(claim, copy))
                                    }
                                }
                            },
                        ]
                            + Self.part(words.known, study.known)
                            + (words.explainsDesign ? Self.part(words.shows, study.design.shows) + Self.part(words.cannotShow, study.design.cannotShow) : [])
                    }
                ),
            ]
        )
    }

    internal func plan(
        _ study: Study,
        _ copy: Copy
    ) -> DocsSection? {
        guard let plan = study.plan else { return nil }
        let compendium = self
        let words = copy.studies
        let claimed = !study.claims.isEmpty
        return DocsSection(
            id: "plan",
            title: words.plan,
            summary: study.frozen == nil ? words.planOpen : words.planSummary,
            items: [
                DocsItem(
                    id: "plan-question",
                    title: words.question,
                    summary: "",
                    body: {
                        [DocsProse.text(plan.question)]
                            + Self.part(words.units, plan.units + (plan.target.map { " (\(copy.filled(words.target, ["n": "\($0)"])))" } ?? ""))
                    }
                ),
                DocsItem(
                    id: "plan-method",
                    title: words.analysis,
                    summary: "",
                    body: {
                        plan.particulars.flatMap { Self.part(words.particulars[$0.kind.rawValue] ?? $0.kind.rawValue, $0.text) }
                            + (plan.exclusions.isEmpty ? [] : [Self.heading(words.exclusions), DocsProse.list(plan.exclusions)])
                            + [
                                Self.heading(words.measures),
                                HTML.ul {
                                    for measure in plan.measures {
                                        HTML.li {
                                            HTML.strong { HTML.text(measure.name) }
                                            if measure.role == .primary {
                                                HTML.text(" ")
                                                HTML.span(["class": "wc-docs-tag"]) { HTML.text(words.primary) }
                                            }
                                            HTML.text(" " + measure.how)
                                        }
                                    }
                                },
                            ]
                            + Self.part(words.analysis, plan.analysis)
                            + Self.part(words.stops, plan.stops)
                    }
                ),
                DocsItem(
                    id: "plan-outcomes",
                    title: words.outcomes,
                    summary: words.outcomesSummary,
                    body: {
                        [
                            DocsProse.table(
                                head: [words.outcomeWhen, words.outcomeMeans] + (claimed ? [words.outcomeBears] : []),
                                rows: plan.outcomes.map { outcome in
                                    [outcome.when, outcome.means] + (claimed ? [compendium.bearing(of: outcome, in: study, copy)] : [])
                                }
                            ),
                        ]
                    }
                ),
                study.deviations.isEmpty ? nil : DocsItem(
                    id: "deviations",
                    title: words.deviations,
                    summary: "",
                    body: {
                        [DocsProse.list(study.deviations.map { "\(Day($0.day).label(copy)): \($0.what) \($0.why)" })]
                    }
                ),
            ].compactMap { $0 }
        )
    }

    /// How an outcome would bear, naming the claim when there are several.
    private func bearing(
        of outcome: Study.Plan.Outcome,
        in study: Study,
        _ copy: Copy
    ) -> String {
        outcome.bears.map { tie in
            let relation = copy.claims.bearings[tie.relation.rawValue] ?? tie.relation.rawValue
            guard study.claims.count > 1, let claim = claim(tie.target.raw) else { return relation }
            return "\(relation): \(claim.title)"
        }.joined(separator: "; ")
    }

    internal static func gathered(
        _ study: Study,
        _ copy: Copy
    ) -> DocsSection? {
        guard let gathering = study.gathering else { return nil }
        let words = copy.studies
        let from = Day(gathering.from).label(copy)
        let span = gathering.until.map { copy.filled(words.gatheredSpan, ["date": from, "text": Day($0).label(copy)]) }
            ?? copy.filled(words.gatheredSince, ["date": from])
        return DocsSection.structural(
            id: "data",
            items: [
                DocsItem(
                    id: "gathered",
                    title: words.gathered,
                    summary: "",
                    body: {
                        [DocsProse.text(([span] + (gathering.count.map { [copy.filled(words.gatheredCount, ["n": "\($0)"])] } ?? [])).joined(separator: " "))]
                            + (gathering.lost.isEmpty ? [] : [heading(words.lost), DocsProse.list(gathering.lost.map { "\($0.count): \($0.reason)" })])
                    }
                ),
            ]
        )
    }

    internal func result(
        _ study: Study,
        _ copy: Copy
    ) -> DocsSection? {
        guard let result = study.result else { return nil }
        let compendium = self
        let words = copy.studies
        let outcomes = (study.plan?.outcomes ?? []).filter { result.outcomes.contains($0.id) }
        return DocsSection(
            id: "result",
            title: words.result,
            summary: copy.filled(words.resultOn, ["date": Day(result.day).label(copy)]),
            items: [
                DocsItem(
                    id: "found",
                    title: words.result,
                    summary: "",
                    body: {
                        [DocsProse.text(result.summary)]
                            + (outcomes.isEmpty ? [] : [DocsProse.list(outcomes.map(\.means))])
                            + (result.estimates.isEmpty ? [] : [
                                DocsProse.table(
                                    head: [words.estimate, words.result, words.range, words.cases],
                                    rows: result.estimates.map { [$0.measure, "\(Self.number($0.value)) \($0.unit)", Self.range($0.spread), "\($0.cases)"] }
                                ),
                            ])
                            + (result.exploratory.isEmpty ? [] : [Self.heading(words.exploratory), DocsProse.list(result.exploratory)])
                            + [Self.heading(words.materials), DocsProse.list([result.dataset, result.analysis].map { "\($0.place) (\($0.digest.raw.prefix(12)))" })]
                    }
                ),
                result.gaps.isEmpty ? nil : DocsItem(
                    id: "gaps",
                    title: words.gaps,
                    summary: words.gapsSummary,
                    body: {
                        [
                            HTML.ul {
                                for gap in result.gaps {
                                    HTML.li(["id": gap.id.raw]) {
                                        HTML.text(gap.text)
                                        if let fill = gap.fill {
                                            HTML.text(" ")
                                            HTML.span(["class": "wc-docs-tag"]) { HTML.text(Self.designName(fill, copy)) }
                                        }
                                        if let inquiry = gap.inquiry.flatMap({ compendium.inquiry($0.raw) }) {
                                            HTML.text(" \(words.became): ")
                                            HTML.a(inquiry.page.href) { HTML.text(inquiry.title) }
                                        }
                                    }
                                }
                            },
                        ]
                    }
                ),
            ].compactMap { $0 }
        )
    }

    /// The appraisals the study names, in its order.
    internal func appraisals(
        of held: StudyPage
    ) -> [Appraisal] {
        (held.study.gathering?.appraisals ?? []).compactMap { id in research.appraisals.first { $0.id == id } }
    }

    /// The studies it rests on, each as we read it: in whom, what came out,
    /// in whose words, and what that cannot carry.
    internal func appraised(
        _ held: StudyPage,
        _ copy: Copy
    ) -> DocsSection? {
        let read = appraisals(of: held)
        guard !read.isEmpty else { return nil }
        let compendium = self
        let words = copy.studies
        return DocsSection(
            id: "appraised",
            title: words.appraised,
            summary: words.appraisedSummary,
            items: read.map { appraisal in
                let work = held.works.first { $0.public_name_or_id == appraisal.work }
                return DocsItem(
                    id: appraisal.id.raw,
                    title: work?.shortName ?? appraisal.work,
                    summary: "",
                    body: {
                        let sample = (appraisal.sample.count.map { "\($0) " } ?? "") + appraisal.sample.kind
                        let rests = Set(appraisal.outcomes.flatMap(\.findings))
                        let quoted = compendium.research.findings.filter { rests.contains($0.id) }.compactMap { finding in
                            finding.quote?.shown.map { "“\($0)”" + (finding.locator.map { " (\($0))" } ?? "") }
                        }
                        return [HTML.ul(["class": "wc-docs-meta"]) { Self.cited(work.map { Citation($0) } ?? Citation(appraisal.work), words.work) }]
                            + Self.part(words.design, Self.designName(appraisal.design, copy))
                            + Self.part(words.units, sample + (appraisal.sample.selection.map { ". \($0)" } ?? ""))
                            + Self.part(words.compared, appraisal.comparison)
                            + [
                                DocsProse.table(
                                    head: [words.estimate, words.direction, words.result],
                                    rows: appraisal.outcomes.map { [$0.measure, words.directions[$0.direction.rawValue] ?? $0.direction.rawValue, $0.size ?? ""] }
                                ),
                            ]
                            + (quoted.isEmpty ? [] : [Self.heading(words.quoted), DocsProse.list(quoted)])
                            + [Self.heading(words.limits), DocsProse.list(appraisal.limits)]
                            + Self.part(words.funding, appraisal.funding)
                    }
                )
            }
        )
    }

    internal func followed(
        _ study: Study,
        _ copy: Copy
    ) -> DocsSection? {
        guard let ending = study.ending else { return nil }
        let compendium = self
        let words = copy.studies
        return DocsSection.structural(
            id: "followed",
            items: [
                DocsItem(
                    id: "ending",
                    title: words.followed,
                    summary: "",
                    body: {
                        switch ending {
                        case .stopped(let day, let by, let reason):
                            return [DocsProse.text(copy.filled(words.stoppedBy, ["name": by, "date": Day(day).label(copy), "text": reason]))]
                        case .closed(let closing):
                            return [
                                DocsProse.text(copy.filled(words.closedBy, ["name": closing.by, "date": Day(closing.day).label(copy)])),
                                HTML.ul(["class": "wc-docs-meta"]) {
                                    for entry in closing.entries.compactMap({ compendium.entry($0.raw) }) {
                                        if let href = compendium.href(of: entry) {
                                            Self.linked(words.enteredAs, entry.title, href, card: Self.card(entry, copy))
                                        }
                                    }
                                    for weighing in closing.weighed {
                                        if let claim = compendium.claim(weighing.claim.raw) {
                                            Self.linked(words.weighedIn, claim.title, "\(claim.page.href)#\(weighing.reconciliation)", tag: compendium.standing(claim, copy))
                                        }
                                    }
                                    for consequence in closing.consequences {
                                        compendium.line(consequence, copy)
                                    }
                                },
                            ]
                        }
                    }
                ),
            ]
        )
    }

    private func line(
        _ consequence: Study.Consequence,
        _ copy: Copy
    ) -> any HTMLNode {
        let words = copy.studies
        func said(
            _ label: String,
            _ text: String
        ) -> any HTMLNode {
            HTML.li {
                HTML.span(["class": "wc-docs-meta__label"]) { HTML.text(label + " ") }
                HTML.text(text)
            }
        }
        switch consequence {
        case .pageRevised(let href): return Self.linked(words.revised, records.first { $0.page.href == href }?.title ?? href, href)
        case .practiceChanged(let text): return said(words.practice, text)
        case .nothing(let reason): return said(words.nothing, reason)
        case .inquiryOpened(let id):
            guard let inquiry = inquiry(id.raw) else { return said(words.opened, id.raw) }
            return Self.linked(words.opened, inquiry.title, inquiry.page.href)
        }
    }

    /// The studies that serve an inquiry or a claim, as lines with their
    /// phase. Nil when there are none.
    internal func studiesSection(
        on id: String,
        _ copy: Copy
    ) -> DocsSection? {
        let serving = studies(on: id)
        guard !serving.isEmpty else { return nil }
        let words = copy.studies
        return DocsSection.structural(
            id: "studies",
            items: [
                DocsItem(
                    id: "studies-on-this",
                    title: words.onThis,
                    summary: words.onThisSummary,
                    body: {
                        [
                            HTML.ul(["class": "wc-docs-meta"]) {
                                for held in serving {
                                    Self.linked(Self.designName(held.study.design, copy), held.title, held.page.href, tag: Self.standing(held, copy), card: Self.card(held, copy))
                                }
                            },
                        ]
                    }
                ),
            ]
        )
    }

    // MARK: - Parts

    private static func heading(
        _ text: String
    ) -> any HTMLNode {
        HTML.p(["class": "wc-docs-study__heading"]) { HTML.strong { HTML.text(text) } }
    }

    /// A small heading with its text; nothing without text. A blank line
    /// in the text starts a new paragraph.
    private static func part(
        _ label: String,
        _ text: String?
    ) -> HTMLFragment {
        guard let text, !text.isEmpty else { return [] }
        return [heading(label)] + text.components(separatedBy: "\n\n").map { DocsProse.text($0) }
    }

    private static func number(
        _ value: Double
    ) -> String {
        value == value.rounded() && abs(value) < 1e15 ? "\(Int(value))" : "\(value)"
    }

    private static func range(
        _ spread: Study.Estimate.Spread
    ) -> String {
        switch spread {
        case .interval(let low, let high, let level): "\(number(low)) – \(number(high)) (\(number((level * 1000).rounded() / 10))%)"
        case .none(let reason): reason
        }
    }
}

private extension Study {
    /// How far it came, its ending left aside.
    var reached: Phase {
        if result != nil { return standing == .reviewed ? .reviewed : .analysed }
        if gathering != nil { return .collecting }
        if frozen != nil { return .frozen }
        return plan == nil ? .question : .planned
    }
}
