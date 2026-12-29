import Constructors
import HTML
import References

public extension DocsCompendium {
    /// Ways to fill the page that lists all of a kind: an overview in a view
    /// that suits what it lists, where cards make everything equal.
    enum Index {
        /// Every claim under its verdict, what is open first: what stands
        /// for and against it by name, never as a score.
        public struct Claims: DocsCompendiumBlock {
            /// How many pieces of evidence a side names.
            public let named: Int

            public init(
                named: Int = 3
            ) {
                self.named = named
            }

            static let order: [Claim.Verdict] = [.contested, .undetermined, .supported, .refuted]

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                guard !compendium.claims.isEmpty else { return nil }
                let copy = presentation.copy
                let words = copy.index
                let held = compendium.claims
                    .map { (claim: $0, verdict: compendium.verdict(of: $0), last: compendium.lastActivity(on: $0)) }
                    .sorted { $0.last > $1.last }
                let verdicts = Self.order.filter { verdict in held.contains { $0.verdict == verdict } }
                let topics = compendium.records.filter { $0.kind == .topic }
                    .filter { topic in held.contains { $0.claim.about.contains(topic.id) } }
                return DocsHome.Register(
                    words.claims,
                    groups: verdicts.map { verdict in
                        .init(
                            copy.claims.verdicts[verdict.rawValue] ?? verdict.rawValue,
                            note: words.verdicts[verdict.rawValue],
                            items: held.filter { $0.verdict == verdict }.map { row($0.claim, verdict, $0.last, compendium, presentation) }
                        )
                    },
                    facets: [
                        .init("verdict", words.verdict, verdicts.map { .init($0.rawValue, copy.claims.verdicts[$0.rawValue] ?? $0.rawValue) }),
                        .init("topic", RecordKind.topic.label, topics.map { .init($0.id, $0.title) }),
                    ],
                    copy: Index.copy(search: nil, words)
                )
            }

            private func row(
                _ claim: Claim,
                _ verdict: Claim.Verdict,
                _ last: Day,
                _ compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> DocsHome.Register.Item {
                let copy = presentation.copy
                let b = DocsHome.Register.block
                let evidence = compendium.evidence(on: claim.id)
                let drafts = evidence.filter { $0.entry.assessed == nil }.count
                func side(
                    _ bearing: Bearing
                ) -> any HTMLNode {
                    let pieces = evidence.filter { $0.tie.bearing == bearing }.map(\.entry)
                    return HTML.div(["class": "\(b)__side \(b)__side--\(bearing.rawValue)"]) {
                        HTML.strong { HTML.text(copy.claims.sides[bearing.rawValue] ?? bearing.rawValue) }
                        HTML.ul {
                            if pieces.isEmpty {
                                HTML.li { HTML.text(copy.claims.emptySides[bearing.rawValue] ?? "") }
                            }
                            for piece in pieces.prefix(named) {
                                HTML.li { HTML.a("\(claim.page.href)#\(piece.id)") { HTML.text(piece.title) } }
                            }
                            if pieces.count > named {
                                HTML.li {
                                    HTML.a("\(claim.page.href)#for-and-against") { HTML.text(copy.filled(copy.index.more, ["n": "\(pieces.count - named)"])) }
                                }
                            }
                        }
                    }
                }
                return .init(
                    values: ["verdict": [verdict.rawValue], "topic": claim.about],
                    text: claim.title,
                    [
                        HTML.a(claim.page.href, ["class": "\(b)__title \(b)__title--large"]) { HTML.text(claim.title) },
                        HTML.p(["class": "\(b)__lead"]) { HTML.text(claim.standing?.text.first.map { DocsCompendium.cropped($0, to: 220) } ?? claim.page.summary ?? "") },
                        HTML.div(["class": "\(b)__sides"]) {
                            side(.supports)
                            side(.contradicts)
                            if evidence.contains(where: { $0.tie.bearing == .qualifies }) {
                                side(.qualifies)
                            }
                        },
                        HTML.p(["class": "\(b)__facts"]) {
                            HTML.span { HTML.text(copy.filled(copy.index.lastActivity, ["date": last.label(copy)])) }
                            if drafts > 0 {
                                DocsCompendium.waiting(drafts, on: claim.id, presentation.assessHref, copy)
                            }
                        },
                    ]
                )
            }
        }

        /// Everything the site rests on (`works`), newest first: its own
        /// source records and the works cited from outside.
        public struct Works: DocsCompendiumBlock {
            public let kind: RecordKind
            /// The kinds of record to filter by: those that use a work, or
            /// that it is about.
            public let filters: [RecordKind]

            public init(
                _ kind: RecordKind = .source,
                filters: [RecordKind] = [.topic]
            ) {
                self.kind = kind
                self.filters = filters
            }

            private struct Row {
                let title: String
                let href: String
                let by: String
                /// The first author's family name, to order by.
                let family: String
                let year: String?
                let form: String
                let details: [String]
                let uses: [Work.Use]
                let records: [String]
            }

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                let copy = presentation.copy
                let words = copy.index
                let rows = compendium.works(of: kind).map { row($0, words) }
                    .enumerated()
                    .sorted { lhs, rhs in
                        let (a, b) = (lhs.element.year ?? "", rhs.element.year ?? "")
                        return a != b ? a > b : lhs.offset < rhs.offset
                    }
                    .map(\.element)
                guard !rows.isEmpty else { return nil }
                var forms: [String] = []
                for row in rows where !forms.contains(row.form) { forms.append(row.form) }
                return DocsHome.Register(
                    words.works,
                    groups: [.init(items: rows.map { item($0, words, copy) })],
                    facets: [
                        .init("kind", words.kind, forms.sorted().map { .init(Self.token($0), $0) }),
                    ] + filters.map { filter in
                        .init(
                            filter.id,
                            filter.label,
                            compendium.records
                                .filter { record in record.kind == filter && rows.contains { $0.records.contains(record.id) } }
                                .map { .init($0.id, $0.title) }
                        )
                    },
                    orders: [
                        .init("year", words.newest, descending: true),
                        .init("year", words.oldest),
                        .init("author", words.byAuthor),
                        .init("uses", words.mostUsed, descending: true),
                    ],
                    copy: Index.copy(search: words.searchWorks, words)
                )
            }

            private func row(
                _ work: Work,
                _ words: IndexCopy
            ) -> Row {
                let used = work.uses.flatMap(\.records)
                switch work.origin {
                case .record(let record):
                    return Row(
                        title: record.title,
                        href: record.page.href,
                        by: record.origin?.by.joined(separator: ", ") ?? "",
                        family: Self.family(record.origin?.by.first ?? ""),
                        year: record.origin?.year.map(String.init),
                        form: record.origin?.form ?? record.kind.label,
                        details: record.origin?.details ?? [],
                        uses: work.uses,
                        records: used + record.relations.map(\.target)
                    )
                case .outside(let reference):
                    return Row(
                        title: reference.title,
                        href: reference.url,
                        by: reference.authorLine ?? "",
                        family: reference.data.authors?.values.first?.family ?? Self.family(reference.authorLine ?? ""),
                        year: reference.year,
                        form: words.kinds[reference.data.kind.rawValue] ?? words.otherWork,
                        details: [reference.data.container?.title, reference.isRetracted ? words.retracted : nil].compactMap { $0 },
                        uses: work.uses,
                        records: used
                    )
                }
            }

            private func item(
                _ row: Row,
                _ words: IndexCopy,
                _ copy: Copy
            ) -> DocsHome.Register.Item {
                let b = DocsHome.Register.block
                let count = switch row.uses.count {
                case 0: words.unused
                case 1: words.usedOnOne
                default: copy.filled(words.usedOnMany, ["n": "\(row.uses.count)"])
                }
                var values = ["kind": [Self.token(row.form)]]
                for filter in filters { values[filter.id] = row.records }
                return .init(
                    values: values,
                    keys: ["year": row.year ?? "", "author": row.family, "uses": "\(row.uses.count)"],
                    text: ([row.title, row.by, row.year ?? ""] + row.details).joined(separator: " "),
                    [
                        row.href.isEmpty
                            ? HTML.span(["class": "\(b)__title"]) { HTML.text(row.title) }
                            : HTML.a(row.href, ["class": "\(b)__title"]) { HTML.text(row.title) },
                        HTML.p(["class": "\(b)__facts"]) {
                            for fact in [row.by, row.year ?? words.undated, row.form] + row.details where !fact.isEmpty {
                                HTML.span { HTML.text(fact) }
                            }
                        },
                        row.uses.isEmpty
                            ? HTML.p(["class": "\(b)__cited"]) { HTML.text(count) }
                            : HTML.el(.details, ["class": "\(b)__cited"]) {
                                HTML.el(.summary) { HTML.text(count) }
                                HTML.ul {
                                    for use in row.uses {
                                        HTML.li { HTML.a(use.href) { HTML.text(use.title) } }
                                    }
                                }
                            },
                    ]
                )
            }

            /// "Ivan Balabanov" is ordered under Balabanov.
            private static func family(
                _ name: String
            ) -> String {
                name.split(separator: " ").last.map(String.init) ?? ""
            }

            /// A form as a filter value: "Web page" is `web-page`.
            private static func token(
                _ form: String
            ) -> String {
                form.lowercased().split(separator: " ").joined(separator: "-")
            }
        }

        private static func copy(
            search: String?,
            _ words: IndexCopy
        ) -> DocsHome.Register.Copy {
            .init(search: search, all: words.all, order: words.order, shown: words.shown, nothing: words.nothing)
        }
    }
}
