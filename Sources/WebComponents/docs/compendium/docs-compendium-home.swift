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
                            by: compendium.targets(of: record, maker).map { .init($0.title) },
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
                            .init(record.title),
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
                            by: .init(entry.provenance.author, isModel: entry.provenance.person == nil),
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
                            by: .init(article.provenance.author, isModel: article.provenance.person == nil),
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
                let records = compendium.records.filter { $0.kind == kind }
                // by when they were first written; the later declared first within a day
                let newest = records.enumerated().sorted { lhs, rhs in
                    let (a, b) = (lhs.element.revisions.first?.day, rhs.element.revisions.first?.day)
                    guard let a, let b, a != b else { return lhs.offset > rhs.offset }
                    return a > b
                }.map(\.element)
                return DocsHome.Few(
                    .init(page.title, note: copy.home.newest, more: .init(copy.filled(copy.home.all, ["n": "\(records.count)"]), href: page.href)),
                    links: newest.prefix(limit).map { .init($0.title, href: $0.page.href) }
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
        let signed = records.compactMap(\.provenance) + articles.map(\.provenance) + inquiries.map(\.by) + entries.map(\.provenance)
        return Set(signed.filter { $0.person == nil }.map(\.author))
    }
}
