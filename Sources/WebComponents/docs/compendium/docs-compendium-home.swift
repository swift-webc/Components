import Constructors
import HTML
import Primitives

/// What of a compendium fills a block of a docs home. A site declares its
/// home as a list of these; the library's are in `DocsCompendium.Home`. A
/// site with content of its own conforms a type that picks it out and
/// returns any `DocsHomeBlock`, one of the library's or its own.
public protocol DocsCompendiumBlock: Sendable {
    /// Nil when the compendium holds nothing for it.
    func block(
        from compendium: DocsCompendium,
        _ presentation: DocsCompendium.Presentation
    ) -> (any DocsHomeBlock)?
}

public extension DocsCompendium {
    /// The blocks a site declares, filled, in order.
    func homeBlocks(
        _ declared: [any DocsCompendiumBlock],
        _ presentation: Presentation = .init()
    ) -> [any DocsHomeBlock] {
        declared.compactMap { $0.block(from: self, presentation) }.filter { !$0.isEmpty }
    }

    /// When something last happened on an inquiry.
    func lastActivity(
        on inquiry: Inquiry
    ) -> Day {
        ([inquiry.opened] + [inquiry.closing?.day].compactMap { $0 } + entries(on: inquiry.id).map(\.day)).max() ?? inquiry.opened
    }

    /// The library's ways to fill a home from a compendium.
    enum Home {
        /// A block that needs nothing from the compendium.
        public struct Fixed: DocsCompendiumBlock {
            public let content: any DocsHomeBlock

            public init(
                _ content: any DocsHomeBlock
            ) {
                self.content = content
            }

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                content
            }
        }

        /// Pages the site puts forward, each with why, in its own order: an
        /// editor's choice and not a rule. One the build does not hold is
        /// left out.
        public struct Pinned: DocsCompendiumBlock {
            public struct Item: Sendable {
                public let page: Site.Page
                public let reason: String?

                public init(
                    _ page: Site.Page,
                    _ reason: String? = nil
                ) {
                    self.page = page
                    self.reason = reason
                }
            }

            public let title: String
            public let items: [Item]

            public init(
                _ title: String,
                _ items: [Item]
            ) {
                self.title = title
                self.items = items
            }

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                let records = Dictionary(compendium.records.map { ($0.page.href, $0.kind.label) }, uniquingKeysWith: { first, _ in first })
                let articles = Set(compendium.articles.map(\.page.href))
                return DocsHome.Row(
                    title,
                    cards: items.compactMap { item in
                        guard let kind = records[item.page.href] ?? (articles.contains(item.page.href) ? presentation.copy.article : nil) else { return nil }
                        return .init(
                            kicker: item.reason ?? kind,
                            title: item.page.title,
                            lead: item.page.summary,
                            href: item.page.href,
                            meta: item.reason == nil ? nil : kind
                        )
                    }
                )
            }
        }

        /// Blocks side by side.
        public struct Beside: DocsCompendiumBlock {
            public let parts: [any DocsCompendiumBlock]

            public init(
                _ parts: [any DocsCompendiumBlock]
            ) {
                self.parts = parts
            }

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                DocsHome.Strip(compendium.homeBlocks(parts, presentation))
            }
        }

        /// The newest of the feed, at a fixed height.
        public struct Latest: DocsCompendiumBlock {
            public let page: Site.Page
            public let limit: Int

            public init(
                _ page: Site.Page,
                limit: Int = 12
            ) {
                self.page = page
                self.limit = limit
            }

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                let copy = presentation.copy
                let feed = compendium.feed
                return DocsHome.Feed(
                    Home.heading(page, count: feed.count, copy),
                    items: feed.prefix(limit).map { entry in
                        let name = entry.by.first ?? presentation.author ?? copy.unsigned
                        return .init(
                            title: entry.title,
                            href: entry.href,
                            kind: DocsCompendium.label(of: entry, copy),
                            action: DocsCompendium.action(of: entry, copy),
                            // an entry says it in its heading
                            detail: entry.kind == DocsCompendium.entryKind ? entry.summary : entry.comment ?? entry.text,
                            by: .init(name, isModel: compendium.models.contains(name)),
                            date: entry.day.label(copy),
                            datetime: entry.day.iso
                        )
                    }
                )
            }
        }

        /// The main records of a kind, each with whose it is and what it
        /// covers, read from their relations.
        public struct Shelf: DocsCompendiumBlock {
            public let kind: RecordKind
            public let page: Site.Page
            public let maker: RelationKind
            public let covers: RelationKind

            public init(
                _ kind: RecordKind,
                _ page: Site.Page,
                maker: RelationKind = .createdBy,
                covers: RelationKind = .teaches
            ) {
                self.kind = kind
                self.page = page
                self.maker = maker
                self.covers = covers
            }

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                DocsHome.Shelf(
                    .init(page.title),
                    items: compendium.records.filter { $0.kind == kind }.map { record in
                        .init(
                            title: record.title,
                            href: record.page.href,
                            lead: record.page.summary,
                            by: compendium.targets(of: record, maker).map { .init($0.title, portrait: $0.portrait) },
                            covers: compendium.targets(of: record, covers).map { .init($0.title, href: $0.page.href) }
                        )
                    }
                )
            }
        }

        /// Records of one kind against those that cover them: which topic
        /// is taught by whom, and which by nobody we have on record.
        public struct Coverage: DocsCompendiumBlock {
            public let kind: RecordKind
            public let page: Site.Page
            public let by: RelationKind
            public let maker: RelationKind

            public init(
                _ kind: RecordKind,
                _ page: Site.Page,
                by: RelationKind = .teaches,
                maker: RelationKind = .createdBy
            ) {
                self.kind = kind
                self.page = page
                self.by = by
                self.maker = maker
            }

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                let rows = compendium.records.filter { $0.kind == kind }
                let ids = Set(rows.map(\.id))
                let columns = compendium.records.filter { record in
                    record.relations.contains { $0.kind == by && ids.contains($0.target) }
                }
                return DocsHome.Matrix(
                    .init(page.title),
                    corner: kind.label,
                    // a column is headed by whose it is, and leads to the record
                    columns: columns.map { .init(compendium.targets(of: $0, maker).first?.title ?? $0.title, href: $0.page.href) },
                    rows: rows.map { row in
                        .init(
                            .init(row.title, href: row.page.href),
                            marks: Set(columns.indices.filter { index in
                                columns[index].relations.contains { $0.kind == by && $0.target == row.id }
                            })
                        )
                    },
                    present: presentation.copy.home.present,
                    absent: presentation.copy.home.absent
                )
            }
        }

        /// People as badges: what each made, else how they tie to another.
        public struct People: DocsCompendiumBlock {
            public let kind: RecordKind
            public let page: Site.Page
            public let made: RelationKind

            public init(
                _ page: Site.Page,
                kind: RecordKind = .person,
                made: RelationKind = .createdBy
            ) {
                self.kind = kind
                self.page = page
                self.made = made
            }

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                DocsHome.Badges(
                    .init(page.title),
                    items: compendium.records.filter { $0.kind == kind }.map { record in
                        let works = compendium.incoming(of: record).filter { $0.relation.kind == made }.map(\.record.title)
                        let tie = compendium.outgoing(of: record).first.map { "\($0.relation.kind.label) \($0.record.title)" }
                        return .init(
                            .init(record.title, portrait: record.portrait),
                            href: record.page.href,
                            line: works.isEmpty ? tie ?? record.page.summary : works.joined(separator: ", ")
                        )
                    }
                )
            }
        }

        /// Inquiries with their newest entries: open, recent, closed.
        public struct Inquiries: DocsCompendiumBlock {
            public let page: Site.Page
            public let limit: Int
            public let entries: Int

            /// `limit` per view, `entries` per inquiry.
            public init(
                _ page: Site.Page,
                limit: Int = 5,
                entries: Int = 2
            ) {
                self.page = page
                self.limit = limit
                self.entries = entries
            }

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                let copy = presentation.copy
                let words = copy.home
                let asked = compendium.inquiries
                    .map { (inquiry: $0, last: compendium.lastActivity(on: $0)) }
                    .sorted { $0.last > $1.last }
                    .map(\.inquiry)
                let open = Set(asked.filter(\.isOpen).prefix(limit).map(\.id))
                let recent = Set(asked.prefix(limit).map(\.id))
                let closed = Set(asked.filter { !$0.isOpen }.prefix(limit).map(\.id))
                return DocsHome.Threads(
                    Home.heading(page, count: asked.count, copy),
                    views: [
                        .init("open", words.open, empty: words.nothingOpen),
                        .init("recent", words.recent, empty: words.nothingRecent),
                        .init("closed", words.closed, empty: words.nothingClosed),
                    ],
                    items: asked.compactMap { inquiry in
                        let views = [("open", open), ("recent", recent), ("closed", closed)].filter { $0.1.contains(inquiry.id) }.map(\.0)
                        return views.isEmpty ? nil : item(inquiry, views: Set(views), compendium, copy)
                    }
                )
            }

            private func item(
                _ inquiry: Inquiry,
                views: Set<String>,
                _ compendium: DocsCompendium,
                _ copy: Copy
            ) -> DocsHome.Threads.Item {
                let words = copy.inquiries
                let log = compendium.entries(on: inquiry.id)
                let earlier = max(0, log.count - entries)
                return .init(
                    title: inquiry.title,
                    href: inquiry.page.href,
                    chips: [
                        .init(DocsCompendium.standing(inquiry, copy), strong: inquiry.isOpen),
                        .init(inquiry.category.label),
                    ] + (inquiry.impact.map { [.init("\(words.impact): \((words.impacts[$0.level.rawValue] ?? $0.level.rawValue).lowercased())")] } ?? []),
                    answer: compendium.conclusion(of: inquiry, limit: 220)?.text,
                    replies: log.suffix(entries).map { entry in
                        .init(
                            by: .init(entry.authorship.signature, isModel: entry.authorship.person == nil),
                            kind: words.kinds[entry.kind.rawValue] ?? entry.kind.rawValue,
                            title: entry.title,
                            href: "\(inquiry.page.href)#\(entry.id)",
                            date: entry.day.label(copy),
                            datetime: entry.day.iso
                        )
                    },
                    earlier: earlier == 0 ? nil : earlier == 1 ? copy.home.oneEarlier : copy.filled(copy.home.manyEarlier, ["n": "\(earlier)"]),
                    views: views
                )
            }
        }

        /// Claims with their verdicts and newest evidence: open, recent,
        /// settled.
        public struct Claims: DocsCompendiumBlock {
            public let page: Site.Page
            public let limit: Int
            public let entries: Int

            /// `limit` per view, `entries` per claim.
            public init(
                _ page: Site.Page,
                limit: Int = 5,
                entries: Int = 2
            ) {
                self.page = page
                self.limit = limit
                self.entries = entries
            }

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                let copy = presentation.copy
                let words = copy.home
                let held = compendium.claims
                    .map { (claim: $0, last: compendium.lastActivity(on: $0)) }
                    .sorted { $0.last > $1.last }
                    .map(\.claim)
                guard !held.isEmpty else { return nil }
                let settled = Set(held.filter { compendium.verdict(of: $0).isSettled }.map(\.id))
                let views: [(id: String, claims: Set<String>)] = [
                    ("open", Set(held.filter { !settled.contains($0.id) }.prefix(limit).map(\.id))),
                    ("recent", Set(held.prefix(limit).map(\.id))),
                    ("settled", Set(held.filter { settled.contains($0.id) }.prefix(limit).map(\.id))),
                ]
                return DocsHome.Threads(
                    Home.heading(page, count: held.count, copy),
                    views: [
                        .init("open", words.open, empty: words.nothingOpen),
                        .init("recent", words.recent, empty: words.nothingRecent),
                        .init("settled", copy.claims.settled, empty: copy.claims.nothingSettled),
                    ],
                    items: held.compactMap { claim in
                        let shown = views.filter { $0.claims.contains(claim.id) }.map(\.id)
                        return shown.isEmpty ? nil : item(claim, views: Set(shown), compendium, copy)
                    }
                )
            }

            private func item(
                _ claim: Claim,
                views: Set<String>,
                _ compendium: DocsCompendium,
                _ copy: Copy
            ) -> DocsHome.Threads.Item {
                let evidence = compendium.evidence(on: claim.id)
                let earlier = max(0, evidence.count - entries)
                return .init(
                    title: claim.title,
                    href: claim.page.href,
                    chips: [
                        .init(compendium.standing(claim, copy), strong: true),
                        .init(claim.category.label),
                    ],
                    answer: claim.standing?.text.first.map { DocsCompendium.cropped($0, to: 220) },
                    replies: evidence.suffix(entries).map { piece in
                        .init(
                            by: .init(piece.entry.authorship.signature, isModel: piece.entry.authorship.person == nil),
                            kind: copy.claims.bearings[piece.tie.bearing.rawValue] ?? piece.tie.bearing.rawValue,
                            title: piece.entry.title,
                            href: "\(claim.page.href)#\(piece.entry.id)",
                            date: piece.entry.day.label(copy),
                            datetime: piece.entry.day.iso
                        )
                    },
                    earlier: earlier == 0 ? nil : earlier == 1 ? copy.home.oneEarlier : copy.filled(copy.home.manyEarlier, ["n": "\(earlier)"]),
                    views: views
                )
            }
        }

        /// The newest articles, with what each is on.
        public struct Articles: DocsCompendiumBlock {
            public let page: Site.Page
            public let limit: Int

            public init(
                _ page: Site.Page,
                limit: Int = 5
            ) {
                self.page = page
                self.limit = limit
            }

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                let copy = presentation.copy
                let articles = compendium.articles.sorted { $0.day > $1.day }
                return DocsHome.Dated(
                    Home.heading(page, count: articles.count, copy),
                    items: articles.prefix(limit).map { article in
                        let pinned = article.pins.compactMap(\.record).compactMap { compendium.record($0)?.title }
                        return .init(
                            title: article.page.title,
                            href: article.page.href,
                            date: article.day.label(copy),
                            datetime: article.day.iso,
                            by: .init(article.authorship.signature, isModel: article.authorship.person == nil),
                            note: pinned.isEmpty ? nil : copy.filled(copy.home.on, ["title": pinned.prefix(3).joined(separator: ", ")])
                        )
                    }
                )
            }
        }

        /// The newest few of a kind that is looked up, not read through.
        public struct Newest: DocsCompendiumBlock {
            public let kind: RecordKind
            public let page: Site.Page
            public let limit: Int

            public init(
                _ kind: RecordKind,
                _ page: Site.Page,
                limit: Int = 4
            ) {
                self.kind = kind
                self.page = page
                self.limit = limit
            }

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                let copy = presentation.copy
                let newest = compendium.records(of: [kind])
                return DocsHome.Few(
                    .init(page.title, note: copy.home.newest, more: .init(copy.filled(copy.home.all, ["n": "\(newest.count)"]), href: page.href)),
                    links: newest.prefix(limit).map { .init($0.title, href: $0.page.href) }
                )
            }
        }

        /// Records with a stage (decisions, proposals): what still waits
        /// first, then the newest.
        public struct Standing: DocsCompendiumBlock {
            public let kinds: [RecordKind]
            public let page: Site.Page

            public init(
                _ kinds: [RecordKind],
                _ page: Site.Page
            ) {
                self.kinds = kinds
                self.page = page
            }

            private static func names(
                _ names: [String],
                _ copy: Copy
            ) -> String {
                guard names.count > 1, let last = names.last else { return names.first ?? "" }
                return names.dropLast().joined(separator: ", ") + " \(copy.and) " + last
            }

            /// A draft and a proposal wait; a living page is never done.
            static let order: [Stage] = [.proposed, .draft, .living, .decided, .reference, .superseded, .archived]

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                let copy = presentation.copy
                func place(_ record: Record) -> Int { record.stage.flatMap { Self.order.firstIndex(of: $0) } ?? Self.order.count }
                let records = compendium.records(of: kinds).sorted { place($0) < place($1) }
                return DocsHome.Standing(
                    .init(page.title),
                    items: records.map { record in
                        let open = record.stage == .proposed || record.stage == .draft
                        let who = open && !record.decides.isEmpty
                            ? copy.filled(record.decides.count == 1 ? copy.decidesOne : copy.decidesMany, ["name": Self.names(record.decides, copy)])
                            : nil
                        let when = record.revisions.map(\.day).max().map { copy.filled(copy.lastRevised, ["date": $0.label(copy)]) }
                        return .init(
                            title: record.title,
                            href: record.page.href,
                            stage: record.stage.map { copy.stages[$0.rawValue] ?? $0.rawValue },
                            open: open,
                            note: [who, when].compactMap { $0 }.joined(separator: " · ")
                        )
                    }
                )
            }
        }

        /// Records to pick from, in the order they are declared.
        public struct Pages: DocsCompendiumBlock {
            public let kinds: [RecordKind]
            public let page: Site.Page
            public let title: String?

            /// `page` is the section they are in, never one of them. A
            /// `title` of its own heads them, with the section as the link.
            public init(
                _ kinds: [RecordKind],
                _ page: Site.Page,
                title: String? = nil
            ) {
                self.kinds = kinds
                self.page = page
                self.title = title
            }

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                DocsHome.Pages(
                    title.map { .init($0, more: .init(page.title, href: page.href)) } ?? .init(page.title),
                    items: compendium.records.filter { kinds.contains($0.kind) && $0.page.href != page.href }.map { .init(.init($0.title, href: $0.page.href), lead: $0.page.summary) }
                )
            }
        }

        /// Dated records, newest first by when they were written. `title`
        /// where no one page lists them; the feed then does, by kind.
        public struct Written: DocsCompendiumBlock {
            public let kind: RecordKind
            public let title: String
            public let limit: Int

            public init(
                _ kind: RecordKind,
                title: String,
                limit: Int = 6
            ) {
                self.kind = kind
                self.title = title
                self.limit = limit
            }

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                let copy = presentation.copy
                let records = compendium.records(of: [kind])
                return DocsHome.Dated(
                    .init(title, more: presentation.latestHref.map { .init(copy.filled(copy.home.all, ["n": "\(records.count)"]), href: "\($0)?kind=\(kind.id)") }),
                    items: records.prefix(limit).compactMap { record in
                        record.revisions.first.map { first in
                            .init(
                                title: record.title,
                                href: record.page.href,
                                date: first.day.label(copy),
                                datetime: first.day.iso,
                                note: record.subjects.isEmpty ? nil : record.subjects.map(\.label).joined(separator: ", ")
                            )
                        }
                    }
                )
            }
        }

        /// The way to the graph's own page, with its size.
        public struct Graph: DocsCompendiumBlock {
            public let page: Site.Page

            public init(
                _ page: Site.Page
            ) {
                self.page = page
            }

            public func block(
                from compendium: DocsCompendium,
                _ presentation: Presentation
            ) -> (any DocsHomeBlock)? {
                guard let graph = compendium.connected, !graph.edges.isEmpty else { return nil }
                let copy = presentation.copy
                return DocsHome.Pointer(
                    .init(copy.howRecordsRelate, href: page.href),
                    note: copy.filled(copy.home.graphSize, ["n": "\(graph.nodes.count)", "ties": "\(graph.edges.count)"])
                )
            }
        }

        static func heading(
            _ page: Site.Page,
            count: Int,
            _ copy: Copy
        ) -> DocsHome.Heading {
            .init(page.title, more: .init(copy.filled(copy.home.all, ["n": "\(count)"]), href: page.href))
        }
    }

    /// Records of some kinds, newest first by when they were first written;
    /// the later declared first within a day.
    internal func records(
        of kinds: [RecordKind]
    ) -> [Record] {
        records.filter { kinds.contains($0.kind) }.enumerated().sorted { lhs, rhs in
            guard let a = lhs.element.revisions.first?.day, let b = rhs.element.revisions.first?.day, a != b else { return lhs.offset > rhs.offset }
            return a > b
        }.map(\.element)
    }

    /// The records a record ties to by one kind of relation.
    internal func targets(
        of record: Record,
        _ kind: RelationKind
    ) -> [Record] {
        outgoing(of: record).filter { $0.relation.kind == kind }.map(\.record)
    }

    /// The models that signed something here, by name: a name in the feed is
    /// a model's when it is one of these.
    internal var models: Set<String> {
        let signed = records.compactMap(\.authorship) + articles.map(\.authorship) + inquiries.map(\.by) + entries.map(\.authorship)
            + claims.map(\.by) + claims.flatMap(\.reconciliations).map(\.authorship)
        return Set(signed.filter { $0.person == nil }.map(\.signature))
    }
}
