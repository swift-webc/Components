import Constructors
import HTML
import Provenance

// An inquiry as a page: the answer first once it is closed, its profile,
// why it is asked, the log, and where it went.

public extension DocsCompendium {
    func chapter(
        _ inquiry: Inquiry,
        _ presentation: Presentation = .init()
    ) -> DocsCategory {
        let compendium = self
        let copy = presentation.copy
        let words = copy.inquiries
        let entries = entries(on: inquiry.id)
        return DocsCategory(
            id: inquiry.id,
            label: inquiry.title,
            subtitle: "\(words.inquiry) · \(Self.standing(inquiry, copy))",
            description: inquiry.page.summary ?? inquiry.why ?? "",
            href: inquiry.page.href,
            notice: {
                [compendium.answerCard(inquiry, copy), compendium.profile(inquiry, copy, assess: presentation.assessHref)].compactMap { $0 }
            },
            sections: [
                why(inquiry, copy),
                claimsItem(
                    claims(answering: inquiry.id),
                    id: "expected-answers",
                    title: copy.claims.expectedAnswers,
                    summary: copy.claims.expectedAnswersSummary,
                    copy
                ).map { DocsSection.structural(id: "claims", items: [$0]) },
                studiesSection(on: inquiry.id, copy),
                DocsSection(
                    id: "log",
                    title: words.entries,
                    summary: entries.isEmpty ? words.entriesEmpty : words.entriesSummary,
                    items: entries.enumerated().map { item($0.element, number: $0.offset + 1, on: inquiry.id, answers: inquiry.answer == .entry($0.element.id), copy) },
                    contents: .itself
                ),
                outcome(inquiry, presentation),
            ].compactMap { $0 },
            entryCount: entries.count,
            visibility: inquiry.visibility
        )
    }

    /// `Open`, or how it ended (`Answered`).
    static func standing(
        _ inquiry: Inquiry,
        _ copy: Copy = .english
    ) -> String {
        let words = copy.inquiries
        guard let ending = inquiry.closing?.ending else { return words.statuses[inquiry.status.id] ?? inquiry.status.id }
        return words.endings[ending.id] ?? ending.id
    }

    // MARK: - The top

    /// What a closed inquiry came to, with the way to the entry or the
    /// article that says it in full. Nil while it is open.
    func answerCard(
        _ inquiry: Inquiry,
        _ copy: Copy = .english
    ) -> (any HTMLNode)? {
        guard let closing = inquiry.closing, let conclusion = conclusion(of: inquiry) else { return nil }
        let words = copy.inquiries
        let label: String
        let onward: String
        switch closing.ending {
        case .answered(.entry): (label, onward) = (words.answer, words.toEntry)
        case .answered(.article): (label, onward) = (words.answer, words.toArticle)
        case .answered(.claim): (label, onward) = (words.answer, copy.claims.toClaim)
        case .dropped: (label, onward) = (words.whyDropped, "")
        case .split: (label, onward) = (words.whySplit, "")
        }
        return HTML.section(["class": "wc-docs-answer wc-docs-answer--\(closing.ending.id)", "aria-label": label]) {
            HTML.p(["class": "wc-docs-answer__label"]) { HTML.text(label) }
            HTML.p(["class": "wc-docs-answer__text"]) { HTML.text(conclusion.text) }
            HTML.p(["class": "wc-docs-answer__foot"]) {
                if let href = conclusion.href {
                    HTML.a(href) { HTML.text(onward) }
                }
                HTML.span { HTML.text(copy.filled(words.closedBy, ["name": closing.by, "date": closing.day.label(copy)])) }
            }
        }
    }

    /// The facts of an inquiry, a row each.
    func profile(
        _ inquiry: Inquiry,
        _ copy: Copy = .english,
        assess: String? = nil
    ) -> any HTMLNode {
        let words = copy.inquiries
        let entries = entries(on: inquiry.id)
        let drafts = entries.filter { $0.assessed == nil }.count
        let counted = switch entries.count {
        case 0: words.noEntries
        case 1: words.oneEntry
        default: copy.filled(words.manyEntries, ["n": "\(entries.count)"])
        }
        return HTML.el(.dl, ["class": "wc-docs-profile", "aria-label": words.profile]) {
            Self.fact(words.status) {
                [
                    Self.chip(words.statuses[inquiry.status.id] ?? inquiry.status.id, "status-\(inquiry.status.id)"),
                    inquiry.closing.map { Self.chip(words.endings[$0.ending.id] ?? $0.ending.id, "ending") },
                ].compactMap { $0 }
            }
            Self.fact(words.openedOn) { [Self.date(inquiry.opened, copy)] }
            if let closing = inquiry.closing {
                Self.fact(words.closedOn) { [Self.date(closing.day, copy)] }
            }
            Self.fact(words.signed) { [Self.author(inquiry.by, copy)] }
            Self.fact(words.category) { [HTML.text(inquiry.category.label)] }
            if !inquiry.subjects.isEmpty {
                Self.fact(words.subjects) { [HTML.text(inquiry.subjects.map(\.label).joined(separator: ", "))] }
            }
            Self.fact(words.impact) { Self.impact(inquiry.impact, copy) }
            Self.fact(words.log) {
                [
                    HTML.a("#log") { HTML.text(counted) },
                    drafts > 0 ? Self.waiting(drafts, on: inquiry.id, assess, copy) : nil,
                ].compactMap { $0 }
            }
        }
    }

    internal static func impact(
        _ impact: Inquiry.Impact?,
        _ copy: Copy
    ) -> HTMLFragment {
        let words = copy.inquiries
        guard let impact else {
            return [HTML.span(["class": "wc-docs-note"]) { HTML.text(words.impactUnknown) }]
        }
        return [
            chip(words.impacts[impact.level.rawValue] ?? impact.level.rawValue, "impact-\(impact.level.rawValue)"),
            impact.text.map { text in HTML.span { HTML.text(text) } },
        ].compactMap { $0 }
    }

    /// How many are not assessed; with a page to assess them on
    /// (`Presentation.assessHref`), the way there.
    internal static func waiting(
        _ count: Int,
        on id: String,
        _ assess: String?,
        _ copy: Copy
    ) -> any HTMLNode {
        let label = copy.filled(copy.inquiries.unassessed, ["n": "\(count)"])
        guard let assess else { return chip(label, "draft") }
        return HTML.a("\(assess)?\(Index.Assess.facet)=\(id)", ["class": "wc-docs-chip wc-docs-chip--draft"]) { HTML.text(label) }
    }

    /// Who assessed it and when, or that nobody has.
    internal static func assessment(
        _ assessed: Assessment?,
        _ copy: Copy
    ) -> any HTMLNode {
        let words = copy.inquiries
        guard let assessed else { return chip(words.notAssessed, "draft") }
        return chip(copy.filled(words.assessed, ["name": assessed.by, "date": assessed.day.label(copy)]), "assessed")
    }

    internal static func fact(
        _ label: String,
        _ value: () -> HTMLFragment
    ) -> any HTMLNode {
        let value = value()
        return HTML.div(["class": "wc-docs-profile__row"]) {
            HTML.el(.dt) { HTML.text(label) }
            HTML.el(.dd) { value }
        }
    }

    // MARK: - Chips

    internal static func chip(
        _ label: String,
        _ kind: String
    ) -> any HTMLNode {
        HTML.span(["class": "wc-docs-chip wc-docs-chip--\(kind)"]) { HTML.text(label) }
    }

    internal static func date(
        _ day: Day,
        _ copy: Copy
    ) -> any HTMLNode {
        HTML.el(.time, ["class": "wc-docs-chip wc-docs-chip--date", "datetime": day.iso]) { HTML.text(day.label(copy)) }
    }

    /// Who signed it; a person and a model never look alike.
    internal static func author(
        _ authorship: Authorship,
        _ copy: Copy
    ) -> any HTMLNode {
        let model = authorship.person == nil
        return HTML.span(["class": "wc-docs-chip wc-docs-chip--\(model ? "model" : "person")", "title": authorship.line(copy.language)]) {
            if model {
                HTML.span(["class": "wc-docs-chip__mark"]) { HTML.text(copy.ai) }
            }
            HTML.text(authorship.signature)
        }
    }

    // MARK: - Sections

    internal static func linked(
        _ label: String,
        _ title: String,
        _ href: String,
        tag: String? = nil,
        note: String? = nil,
        card: HoverPreview? = nil
    ) -> any HTMLNode {
        HTML.li {
            HTML.span(["class": "wc-docs-meta__label"]) { HTML.text(label + " ") }
            if let card {
                HoverPreviewLink(href: href, label: [HTML.text(title)], preview: card).node()
            } else {
                HTML.a(href) { HTML.text(title) }
            }
            if let tag {
                HTML.text(" ")
                HTML.span(["class": "wc-docs-tag"]) { HTML.text(tag) }
            }
            if let note {
                HTML.span(["class": "wc-docs-note"]) { HTML.text(" " + note) }
            }
        }
    }

    /// A work outside the site as a line, with where in it.
    internal static func cited(
        _ work: Citation,
        _ label: String
    ) -> any HTMLNode {
        if let named = work.named, let title = work.work?.title {
            return HTML.li {
                HTML.span(["class": "wc-docs-meta__label"]) { HTML.text(label + " ") }
                named
                HTML.span(["class": "wc-docs-note"]) { HTML.text((work.place.map { ", \($0)" } ?? "") + ". " + title) }
            }
        }
        guard let url = work.url else {
            return HTML.li {
                HTML.span(["class": "wc-docs-meta__label"]) { HTML.text(label + " ") }
                HTML.text(work.reference)
                if let place = work.place {
                    HTML.span(["class": "wc-docs-note"]) { HTML.text(", " + place) }
                }
            }
        }
        return linked(label, work.reference, url, note: work.place)
    }

    /// A pin as a line: the record (and as of when), or the entry with who
    /// wrote it. Nil when its target is not here.
    internal func pinned(
        _ pin: Pin,
        _ label: String,
        _ copy: Copy
    ) -> (any HTMLNode)? {
        switch pin.target {
        case .record(let id):
            return record(id).map { record in
                Self.linked(label, record.title, record.page.href, tag: record.kind.label, note: pin.at.map { copy.filled(copy.asOf, ["date": $0.label(copy)]) }, card: Self.card(record))
            }
        case .entry(let id):
            guard let entry = entry(id), let href = href(of: entry) else { return nil }
            return Self.linked(label, entry.title, href, tag: copy.inquiries.entry, note: "\(entry.authorship.signature), \(entry.day.label(copy))", card: Self.card(entry, copy))
        }
    }

    internal func why(
        _ inquiry: Inquiry,
        _ copy: Copy
    ) -> DocsSection {
        let compendium = self
        let words = copy.inquiries
        return DocsSection.structural(
            id: "why-we-ask",
            items: [
                DocsItem(
                    id: "why",
                    title: words.why,
                    summary: words.whySummary,
                    body: {
                        (inquiry.why.map { why in [HTML.p { HTML.text(why) }] } ?? []) + [
                            HTML.ul(["class": "wc-docs-meta"]) {
                                for line in inquiry.prompted.compactMap({ compendium.pinned($0, words.prompted, copy) }) {
                                    line
                                }
                                for origin in inquiry.from {
                                    if let parent = compendium.inquiry(origin) {
                                        Self.linked(words.cameFrom, parent.title, parent.page.href, tag: Self.standing(parent, copy), card: Self.card(parent, copy))
                                    } else if let entry = compendium.entry(origin) {
                                        for parent in entry.inquiries.filter({ $0 != inquiry.id }).compactMap({ compendium.inquiry($0) }) {
                                            Self.linked("\(words.cameFrom) \(words.viaEntry)", parent.title, "\(parent.page.href)#\(entry.id)", note: "\(entry.authorship.signature), \(entry.day.label(copy))")
                                        }
                                    }
                                }
                                for record in inquiry.about.compactMap({ compendium.record($0) }) {
                                    Self.linked(words.concerns, record.title, record.page.href, tag: record.kind.label, card: Self.card(record))
                                }
                            },
                        ]
                    }
                ),
            ]
        )
    }

    /// An entry of the log: what kind, when, by whom and whether assessed,
    /// as chips over its heading; its text; what it rests on.
    internal func item(
        _ entry: InquiryEntry,
        number: Int,
        on page: String,
        answers: Bool = false,
        bearing: Bearing? = nil,
        _ copy: Copy
    ) -> DocsItem {
        let compendium = self
        let words = copy.inquiries
        let others = entry.inquiries.filter { $0 != page }.compactMap { self.inquiry($0) }
        let claims = entry.bears.filter { $0.claim != page }.compactMap { tie in self.claim(tie.claim).map { (tie: tie, claim: $0) } }
        return DocsItem(
            id: entry.id,
            title: entry.title,
            summary: "",
            visibility: entry.visibility,
            notice: {
                [
                    HTML.div(["class": "wc-docs-entry\(answers ? " wc-docs-entry--answer" : "")"]) {
                        HTML.a("#\(entry.id)", ["class": "wc-docs-entry__number"]) { HTML.text("#\(number)") }
                        if answers {
                            Self.chip(words.answer, "answer")
                        }
                        if let bearing {
                            Self.chip(copy.claims.bearings[bearing.rawValue] ?? bearing.rawValue, "bearing-\(bearing.rawValue)")
                        }
                        Self.chip(words.kinds[entry.kind.rawValue] ?? entry.kind.rawValue, "kind")
                        Self.date(entry.day, copy)
                        Self.author(entry.authorship, copy)
                        Self.assessment(entry.assessed, copy)
                    },
                ]
            },
            body: {
                let lines = entry.rests.compactMap { compendium.pinned($0, words.restsOn, copy) }
                    + entry.cites.map { Self.cited($0, words.restsOn) }
                    + others.map { Self.linked(words.alsoOn, $0.title, "\($0.page.href)#\(entry.id)", tag: Self.standing($0, copy), card: Self.card($0, copy)) }
                    + claims.map { Self.linked(copy.claims.bearings[$0.tie.bearing.rawValue] ?? $0.tie.bearing.rawValue, $0.claim.title, "\($0.claim.page.href)#\(entry.id)", tag: compendium.standing($0.claim, copy), card: compendium.card($0.claim, copy)) }
                return entry.text.map { paragraph in HTML.p { HTML.text(paragraph) } }
                    + (lines.isEmpty ? [] : [HTML.ul(["class": "wc-docs-meta"]) { lines }])
            }
        )
    }

    internal func outcome(
        _ inquiry: Inquiry,
        _ presentation: Presentation
    ) -> DocsSection {
        let compendium = self
        let copy = presentation.copy
        let words = copy.inquiries
        let followUps = followUps(of: inquiry)
        let used = articles(answering: inquiry.id)
        return DocsSection.structural(
            id: "where-it-went",
            items: [
                DocsItem(
                    id: "outcome",
                    title: words.outcome,
                    summary: words.outcomeSummary,
                    body: {
                        (inquiry.isOpen && followUps.isEmpty && used.isEmpty ? [HTML.p { HTML.text(words.nothingYet) }] : [])
                            + [
                                HTML.ul(["class": "wc-docs-meta"]) {
                                    for other in followUps {
                                        Self.linked(words.ledTo, other.title, other.page.href, tag: Self.standing(other, copy), card: Self.card(other, copy))
                                    }
                                    for article in used {
                                        Self.linked(words.usedIn, article.page.title, article.page.href, tag: copy.article, note: article.day.label(copy))
                                    }
                                },
                                compendium.neighbourhood(of: inquiry.id).flatMap {
                                    GraphFigure.figure($0, kinds: compendium.kinds, focus: inquiry.id, label: copy.filled(copy.neighbourhood, ["title": inquiry.title]), copy: copy)
                                } ?? HTML.blank(),
                            ]
                    }
                ),
            ]
        )
    }

    /// For a record's derived section: the inquiries about it, one line
    /// each. Nil when there are none.
    internal func inquiriesItem(
        about record: Record,
        _ copy: Copy
    ) -> DocsItem? {
        let asked = inquiries(about: record.id)
        guard !asked.isEmpty else { return nil }
        let words = copy.inquiries
        return DocsItem(
            id: "inquiries-on-this",
            title: words.onThis,
            summary: words.onThisSummary,
            body: {
                [
                    HTML.ul(["class": "wc-docs-meta"]) {
                        for inquiry in asked {
                            Self.linked(words.inquiry, inquiry.title, inquiry.page.href, tag: Self.standing(inquiry, copy), card: Self.card(inquiry, copy))
                        }
                    },
                ]
            }
        )
    }
}
