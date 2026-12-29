import Constructors
import HTML

public extension DocsCompendium.Index {
    /// Every entry nobody has assessed, once each, under the claim or the
    /// inquiry where it matters most: its text, what it rests on, and room
    /// to mark it.
    struct Assess: DocsCompendiumBlock {
        /// The marks' key in the browser.
        public let key: String

        public init(
            key: String
        ) {
            self.key = key
        }

        /// The facet that narrows it to one claim or inquiry
        /// (`?on=<id>`).
        public static let facet = "on"

        private struct Matter {
            let id: String
            let title: String
            let note: String
            let weight: Int
            let entries: [(entry: DocsCompendium.InquiryEntry, tie: DocsCompendium.Evidence?)]
        }

        public func block(
            from compendium: DocsCompendium,
            _ presentation: DocsCompendium.Presentation
        ) -> (any DocsHomeBlock)? {
            let copy = presentation.copy
            let words = copy.index
            let matters = matters(in: compendium, copy)
            guard !matters.isEmpty else { return nil }

            var placed: Set<String> = []
            var rows: [(matter: Int, item: HTMLFragment, entry: DocsCompendium.InquiryEntry)] = []
            for (index, matter) in matters.enumerated() {
                for piece in matter.entries where placed.insert(piece.entry.id).inserted {
                    rows.append((index, content(piece.entry, piece.tie, compendium, copy), piece.entry))
                }
            }
            // one pass over the page, so every card has an id of its own
            let resolved = CitationResolver.resolve(from: rows.map { HTMLInlineGroup($0.item) }, lexicon: copy.language == .dutch ? .dutch : .english).body
            let kinds = DocsCompendium.InquiryEntry.Kind.allCases.filter { kind in rows.contains { $0.entry.kind == kind } }

            return DocsHome.Assess(
                .init(
                    words.assess,
                    groups: matters.enumerated().map { index, matter in
                        .init(
                            matter.title,
                            note: matter.note,
                            items: zip(rows, resolved).filter { $0.0.matter == index }.map { row, node in
                                .init(
                                    values: [
                                        Self.facet: row.entry.bears.map(\.claim) + row.entry.inquiries,
                                        "kind": [row.entry.kind.rawValue],
                                    ],
                                    text: ([row.entry.title] + row.entry.text + row.entry.cites.map(\.reference)).joined(separator: " "),
                                    [node]
                                )
                            }
                        )
                    },
                    facets: [
                        .init(Self.facet, words.assessOn, matters.map { .init($0.id, $0.title) }),
                        .init("kind", words.kind, kinds.map { .init($0.rawValue, copy.inquiries.kinds[$0.rawValue] ?? $0.rawValue) }),
                    ],
                    copy: .init(search: words.searchEntries, all: words.all, order: words.order, shown: words.shown, nothing: words.nothing)
                ),
                key: key,
                copy: words.assessing
            )
        }

        /// The claims and inquiries with something waiting: the highest
        /// impact first, a contested claim before the others, claims before
        /// inquiries.
        private func matters(
            in compendium: DocsCompendium,
            _ copy: DocsCompendium.Copy
        ) -> [Matter] {
            func weight(
                _ impact: DocsCompendium.Inquiry.Impact?
            ) -> Int {
                (impact.flatMap { DocsCompendium.Inquiry.Impact.Level.allCases.firstIndex(of: $0.level) } ?? -1) * 4
            }
            func note(
                _ kind: String,
                _ standing: String,
                _ impact: DocsCompendium.Inquiry.Impact?
            ) -> String {
                ([kind, standing] + (impact.map { ["\(copy.inquiries.impact): \((copy.inquiries.impacts[$0.level.rawValue] ?? $0.level.rawValue).lowercased())"] } ?? [])).joined(separator: " · ")
            }
            let sides: [DocsCompendium.Bearing] = [.supports, .contradicts, .qualifies, .context]
            let claims = compendium.claims.map { claim in
                Matter(
                    id: claim.id,
                    title: claim.title,
                    note: note(copy.claims.claim, compendium.standing(claim, copy), claim.impact),
                    weight: weight(claim.impact) + 1 + (compendium.verdict(of: claim) == .contested ? 1 : 0),
                    entries: sides.flatMap { side in
                        compendium.evidence(on: claim.id).filter { $0.tie.bearing == side && $0.entry.assessed == nil }.map { ($0.entry, $0.tie) }
                    }
                )
            }
            let inquiries = compendium.inquiries.map { inquiry in
                Matter(
                    id: inquiry.id,
                    title: inquiry.title,
                    note: note(copy.inquiries.inquiry, DocsCompendium.standing(inquiry, copy), inquiry.impact),
                    weight: weight(inquiry.impact),
                    entries: compendium.entries(on: inquiry.id).filter { $0.assessed == nil }.map { ($0, nil) }
                )
            }
            return (claims + inquiries).filter { !$0.entries.isEmpty }.enumerated()
                .sorted { $0.element.weight != $1.element.weight ? $0.element.weight > $1.element.weight : $0.offset < $1.offset }
                .map(\.element)
        }

        private func content(
            _ entry: DocsCompendium.InquiryEntry,
            _ tie: DocsCompendium.Evidence?,
            _ compendium: DocsCompendium,
            _ copy: DocsCompendium.Copy
        ) -> HTMLFragment {
            let b = DocsHome.Register.block
            let works = compendium.worksLine(entry, listed: false)
            return [
                HTML.a(compendium.href(of: entry) ?? "#", ["class": "\(b)__title"]) { HTML.text(entry.title) },
                HTML.div(["class": "wc-docs-entry"]) {
                    if let tie {
                        DocsCompendium.chip(copy.claims.bearings[tie.bearing.rawValue] ?? tie.bearing.rawValue, "bearing-\(tie.bearing.rawValue)")
                    }
                    DocsCompendium.chip(copy.inquiries.kinds[entry.kind.rawValue] ?? entry.kind.rawValue, "kind")
                    DocsCompendium.date(entry.day, copy)
                    DocsCompendium.author(entry.authorship, copy)
                },
                HTML.div(["class": "\(DocsHome.Assess.block)__text"]) {
                    if let note = tie?.note {
                        HTML.p { HTML.strong { HTML.text(note) } }
                    }
                    if let first = entry.text.first {
                        HTML.p { HTML.text(first) }
                    }
                    if entry.text.count > 1 {
                        HTML.el(.details) {
                            HTML.el(.summary) { HTML.text(copy.index.readOn) }
                            for paragraph in entry.text.dropFirst() {
                                HTML.p { HTML.text(paragraph) }
                            }
                        }
                    }
                },
                works.isEmpty ? HTML.blank() : HTML.p(["class": "\(b)__cited"]) {
                    HTML.text(copy.inquiries.restsOn + " ")
                    for (index, work) in works.enumerated() {
                        if index > 0 { HTML.text("; ") }
                        work
                    }
                },
                DocsHome.Assess.controls(for: entry.id, copy.index.assessing),
            ]
        }
    }
}
