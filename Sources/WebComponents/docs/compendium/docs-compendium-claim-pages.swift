import Constructors
import HTML
import Provenance

// A claim as a page: the verdict first, its profile, why it matters, how it
// was weighed, the evidence for and against side by side, then in full.

public extension DocsCompendium {
    func chapter(
        _ claim: Claim,
        _ presentation: Presentation = .init()
    ) -> DocsCategory {
        let compendium = self
        let copy = presentation.copy
        let words = copy.claims
        let evidence = evidence(on: claim.id)
        return DocsCategory(
            id: claim.id,
            label: claim.title,
            subtitle: "\(words.claim) · \(standing(claim, copy))",
            description: claim.page.summary ?? claim.why ?? "",
            href: claim.page.href,
            notice: {
                [compendium.verdictCard(claim, copy), compendium.profile(claim, copy, assess: presentation.assessHref)]
            },
            sections: [
                why(claim, copy),
                claim.reconciliations.isEmpty ? nil : DocsSection(
                    id: "reconciliation",
                    title: words.reconciliation,
                    summary: words.reconciliationSummary,
                    items: claim.reconciliations.reversed().map { item($0, on: claim, copy) }
                ),
                board(evidence, copy),
                studiesSection(on: claim.id, copy),
                evidence.isEmpty ? nil : DocsSection(
                    id: "log",
                    title: words.log,
                    summary: words.logSummary,
                    items: evidence.enumerated().map { item($0.element.entry, number: $0.offset + 1, on: claim.id, bearing: $0.element.tie.bearing, copy) },
                    contents: .itself
                ),
                DocsSection.structural(
                    id: "ties",
                    items: [
                        DocsItem(
                            id: "ties-figure",
                            title: copy.howRecordsRelate,
                            summary: "",
                            body: {
                                [
                                    compendium.neighbourhood(of: claim.id).flatMap {
                                        GraphFigure.figure($0, kinds: compendium.kinds, focus: claim.id, label: copy.filled(copy.neighbourhood, ["title": claim.title]), copy: copy)
                                    } ?? HTML.blank(),
                                ]
                            }
                        ),
                    ]
                ),
            ].compactMap { $0 },
            entryCount: evidence.count,
            visibility: claim.visibility
        )
    }

    /// The verdict in a word.
    func standing(
        _ claim: Claim,
        _ copy: Copy = .english
    ) -> String {
        let verdict = verdict(of: claim).rawValue
        return copy.claims.verdicts[verdict] ?? verdict
    }

    // MARK: - The top

    /// The verdict, what it rests on in a few sentences, and whether newer
    /// evidence has come in since.
    func verdictCard(
        _ claim: Claim,
        _ copy: Copy = .english
    ) -> any HTMLNode {
        let words = copy.claims
        let verdict = verdict(of: claim)
        let standing = claim.standing
        let newer = unweighed(on: claim).count
        let text = standing?.text.first.map { Self.cropped($0, to: 420) } ?? (verdict == .contested ? words.disagrees : words.notWeighed)
        return HTML.section(["class": "wc-docs-answer wc-docs-answer--\(verdict.rawValue)", "aria-label": words.verdict]) {
            HTML.p(["class": "wc-docs-answer__label"]) { HTML.text(words.verdict) }
            HTML.p(["class": "wc-docs-answer__verdict"]) {
                HTML.text(standing.flatMap { words.outcomes[$0.outcome.id] } ?? words.verdicts[verdict.rawValue] ?? verdict.rawValue)
            }
            HTML.p(["class": "wc-docs-answer__text"]) { HTML.text(text) }
            if newer > 0 {
                HTML.p(["class": "wc-docs-answer__outdated"]) { HTML.text(copy.filled(words.outdated, ["n": "\(newer)"])) }
            }
            if let standing {
                HTML.p(["class": "wc-docs-answer__foot"]) {
                    HTML.a("#\(standing.id)") { HTML.text(words.toReconciliation) }
                    HTML.span { HTML.text(copy.filled(copy.inquiries.closedBy, ["name": standing.assessed?.by ?? standing.authorship.signature, "date": standing.day.label(copy)])) }
                }
            }
        }
    }

    func profile(
        _ claim: Claim,
        _ copy: Copy = .english,
        assess: String? = nil
    ) -> any HTMLNode {
        let words = copy.claims
        let shared = copy.inquiries
        let evidence = evidence(on: claim.id)
        let drafts = evidence.filter { $0.entry.assessed == nil }.count
        let counted = switch evidence.count {
        case 0: shared.noEntries
        case 1: shared.oneEntry
        default: copy.filled(shared.manyEntries, ["n": "\(evidence.count)"])
        }
        return HTML.el(.dl, ["class": "wc-docs-profile", "aria-label": words.profile]) {
            Self.fact(words.expected) {
                guard let expected = claim.expected?.rawValue else {
                    return [HTML.span(["class": "wc-docs-note"]) { HTML.text(words.expectedUnknown) }]
                }
                return [Self.chip(words.expectations[expected] ?? expected, "expected")]
            }
            Self.fact(words.refutedBy) { [HTML.text(claim.refutedBy)] }
            Self.fact(words.statedOn) { [Self.date(claim.stated, copy)] }
            Self.fact(words.statedBy) { [Self.author(claim.by, copy)] }
            Self.fact(shared.category) { [HTML.text(claim.category.label)] }
            if !claim.subjects.isEmpty {
                Self.fact(shared.subjects) { [HTML.text(claim.subjects.map(\.label).joined(separator: ", "))] }
            }
            Self.fact(shared.impact) { Self.impact(claim.impact, copy) }
            Self.fact(words.evidence) {
                [
                    evidence.isEmpty ? HTML.text(counted) : HTML.a("#log") { HTML.text(counted) },
                    drafts > 0 ? Self.waiting(drafts, on: claim.id, assess, copy) : nil,
                ].compactMap { $0 }
            }
        }
    }

    // MARK: - Sections

    internal func why(
        _ claim: Claim,
        _ copy: Copy
    ) -> DocsSection {
        let compendium = self
        let words = copy.claims
        return DocsSection.structural(
            id: "why-it-matters",
            items: [
                DocsItem(
                    id: "why",
                    title: words.why,
                    summary: words.whySummary,
                    body: {
                        (claim.why.map { why in [HTML.p { HTML.text(why) }] } ?? []) + [
                            HTML.ul(["class": "wc-docs-meta"]) {
                                for inquiry in claim.answers.compactMap({ compendium.inquiry($0) }) {
                                    Self.linked(words.answers, inquiry.title, inquiry.page.href, tag: Self.standing(inquiry, copy), card: Self.card(inquiry, copy))
                                }
                                for record in claim.about.compactMap({ compendium.record($0) }) {
                                    Self.linked(copy.inquiries.concerns, record.title, record.page.href, tag: record.kind.label, card: Self.card(record))
                                }
                            },
                        ]
                    }
                ),
            ]
        )
    }

    internal func item(
        _ reconciliation: Claim.Reconciliation,
        on claim: Claim,
        _ copy: Copy
    ) -> DocsItem {
        let compendium = self
        let words = copy.claims
        return DocsItem(
            id: reconciliation.id,
            title: words.outcomes[reconciliation.outcome.id] ?? reconciliation.outcome.id,
            summary: "",
            visibility: claim.visibility,
            notice: {
                [
                    HTML.div(["class": "wc-docs-entry"]) {
                        Self.date(reconciliation.day, copy)
                        Self.author(reconciliation.authorship, copy)
                        Self.assessment(reconciliation.assessed, copy)
                    },
                ]
            },
            body: {
                var closing: String?
                switch reconciliation.outcome {
                case .narrowed(let from): closing = copy.filled(words.earlier, ["text": from])
                case .unresolved(let settledBy): closing = copy.filled(words.settledBy, ["text": settledBy])
                case .supported, .refuted: break
                }
                return reconciliation.text.map { paragraph in HTML.p { HTML.text(paragraph) } }
                    + (closing.map { closing in [HTML.p(["class": "wc-docs-note"]) { HTML.text(closing) }] } ?? [])
                    + [
                        HTML.ul(["class": "wc-docs-meta"]) {
                            for entry in reconciliation.weighs.compactMap({ compendium.entry($0) }) {
                                Self.linked(words.weighs, entry.title, "#\(entry.id)", card: Self.card(entry, copy))
                            }
                        },
                    ]
            }
        )
    }

    /// For and against side by side; nuances and context under them.
    internal func board(
        _ evidence: [(entry: InquiryEntry, tie: Evidence)],
        _ copy: Copy
    ) -> DocsSection {
        let compendium = self
        let words = copy.claims
        @Sendable func side(
            _ bearing: Bearing
        ) -> any HTMLNode {
            let id = bearing.rawValue
            let pieces = evidence.filter { $0.tie.bearing == bearing }
            return HTML.section(["class": "wc-docs-evidence__side wc-docs-evidence__side--\(id)", "aria-label": words.sides[id] ?? id]) {
                HTML.p(["class": "wc-docs-evidence__heading"]) { HTML.text(words.sides[id] ?? id) }
                if pieces.isEmpty {
                    HTML.p(["class": "wc-docs-note"]) { HTML.text(words.emptySides[id] ?? "") }
                }
                for piece in pieces {
                    HTML.div(["class": "wc-docs-evidence__piece"]) {
                        HTML.a("#\(piece.entry.id)") { HTML.text(piece.entry.title) }
                        HTML.p { HTML.text(piece.tie.note ?? Self.cropped(piece.entry.text.first ?? "", to: 200)) }
                        let works = compendium.worksLine(piece.entry)
                        if !works.isEmpty {
                            HTML.p(["class": "wc-docs-evidence__works"]) {
                                for work in works {
                                    HTML.span { work }
                                }
                            }
                        }
                        HTML.div(["class": "wc-docs-entry"]) {
                            Self.chip(copy.inquiries.kinds[piece.entry.kind.rawValue] ?? piece.entry.kind.rawValue, "kind")
                            Self.author(piece.entry.authorship, copy)
                            if piece.entry.assessed == nil {
                                Self.chip(copy.inquiries.notAssessed, "draft")
                            }
                        }
                    }
                }
            }
        }
        let below = [Bearing.qualifies, .context].filter { bearing in evidence.contains { $0.tie.bearing == bearing } }
        return DocsSection.structural(
            id: "evidence",
            items: [
                DocsItem(
                    id: "for-and-against",
                    title: words.board,
                    summary: words.boardSummary,
                    body: {
                        [
                            HTML.div(["class": "wc-docs-evidence"]) {
                                side(.supports)
                                side(.contradicts)
                                for bearing in below {
                                    side(bearing)
                                }
                            },
                        ]
                    }
                ),
            ]
        )
    }

    /// Claims as lines with their verdicts: under a record, or as the
    /// expected answers to an inquiry. Nil when there are none.
    internal func claimsItem(
        _ claims: [Claim],
        id: String,
        title: String,
        summary: String,
        _ copy: Copy
    ) -> DocsItem? {
        guard !claims.isEmpty else { return nil }
        let compendium = self
        return DocsItem(
            id: id,
            title: title,
            summary: summary,
            body: {
                [
                    HTML.ul(["class": "wc-docs-meta"]) {
                        for claim in claims {
                            Self.linked(copy.claims.claim, claim.title, claim.page.href, tag: compendium.standing(claim, copy), card: compendium.card(claim, copy))
                        }
                    },
                ]
            }
        )
    }
}
