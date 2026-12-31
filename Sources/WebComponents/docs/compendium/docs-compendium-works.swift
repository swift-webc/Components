import HTML
import References

// The works a site rests on: its own source records and everything cited
// from outside, each with the pages that use it. Derived from the citations
// and links in the pages, never kept as a list of its own.
public extension DocsCompendium {
    /// Something the site rests on, and the pages that use it.
    struct Work: Sendable {
        public struct Use: Sendable, Hashable {
            public let title: String
            public let href: String
            /// The records the page is, or is about, by id.
            public let records: [String]
        }

        public enum Origin: Sendable {
            case record(Record)
            case outside(any Referencable)
        }

        public let origin: Origin
        public internal(set) var uses: [Use]
    }

    /// The records of `kind` in declared order, then the works cited from
    /// outside in the order they are first cited. A cited address that is a
    /// record's own counts as a use of the record.
    func works(
        of kind: RecordKind = .source
    ) -> [Work] {
        let held = records.filter { $0.kind == kind }
        var works = held.map { Work(origin: .record($0), uses: []) }
        var byHref: [String: Int] = [:]
        var byAddress: [String: Int] = [:]
        var byID: [String: Int] = [:]
        for (index, record) in held.enumerated() {
            byHref[record.page.href] = index
            if let url = record.origin?.url { byAddress[Self.address(url)] = index }
        }

        func use(
            _ index: Int,
            _ page: Work.Use
        ) {
            if !works[index].uses.contains(where: { $0.href == page.href }) { works[index].uses.append(page) }
        }
        func cite(
            _ work: any Referencable,
            _ page: Work.Use
        ) {
            let id = work.public_name_or_id
            if let index = byAddress[Self.address(work.url)] ?? byID[id] {
                use(index, page)
            } else {
                byID[id] = works.count
                works.append(Work(origin: .outside(work), uses: [page]))
            }
        }
        func read(
            _ sections: [DocsSection],
            _ page: Work.Use
        ) {
            for item in sections.flatMap(\.items) {
                let body = item.notice() + item.body()
                for citation in Self.citations(in: body) { cite(citation, page) }
                for href in Self.hrefs(in: body) {
                    if let index = byHref[String(href.prefix { $0 != "#" })] { use(index, page) }
                }
            }
        }
        func pin(
            _ pins: [Pin],
            _ page: Work.Use
        ) {
            for id in pins.compactMap(\.record) {
                if let index = held.firstIndex(where: { $0.id == id }) { use(index, page) }
            }
        }

        for record in records where record.kind != kind {
            read(record.sections, .init(title: record.title, href: record.page.href, records: [record.id]))
        }
        let pages = claims.map { (id: $0.id, use: Work.Use(title: $0.title, href: $0.page.href, records: $0.about)) }
            + inquiries.map { (id: $0.id, use: Work.Use(title: $0.title, href: $0.page.href, records: $0.about)) }
        for page in pages {
            for entry in entries where entry.inquiries.contains(page.id) || entry.bears.contains(where: { $0.claim == page.id }) {
                pin(entry.rests, page.use)
                for work in entry.cites.compactMap(\.work) { cite(work, page.use) }
            }
        }
        for held in studies {
            let page = Work.Use(title: held.title, href: held.page.href, records: [])
            for appraisal in appraisals(of: held) {
                if let work = held.works.first(where: { $0.public_name_or_id == appraisal.work }) { cite(work, page) }
            }
        }
        for article in articles {
            let page = Work.Use(title: article.page.title, href: article.page.href, records: article.pins.compactMap(\.record))
            pin(article.pins, page)
            read(article.sections, page)
        }
        return works
    }

    /// An address without the moment in a video it opens at.
    private static func address(
        _ url: String
    ) -> String {
        guard let moment = url.firstRange(of: "&t=") else { return url }
        return String(url[..<moment.lowerBound])
    }

    private static func citations(
        in nodes: HTMLFragment
    ) -> [any Referencable] {
        nodes.flatMap { node -> [any Referencable] in
            switch node {
            case let citation as WebComponents.Citation: [citation.reference]
            case let element as HTMLElement: citations(in: element.children)
            case let group as HTMLInlineGroup: citations(in: group.children)
            default: []
            }
        }
    }

    private static func hrefs(
        in nodes: HTMLFragment
    ) -> [String] {
        nodes.flatMap { node -> [String] in
            switch node {
            case let element as HTMLElement:
                (element.attrs.value(for: "href").map { [$0] } ?? []) + hrefs(in: element.children)
            case let group as HTMLInlineGroup: hrefs(in: group.children)
            default: []
            }
        }
    }
}

public extension ReferenceProviding {
    /// As it is named in a sentence: "Church (1963)", "Azrin & Holz
    /// (1966)", "Cobb et al. (2025)"; the title when nobody signed it.
    var shortName: String {
        let names = (data.authors?.values ?? []).compactMap { $0.family ?? $0.fullName }.filter { !$0.isEmpty }
        let who = switch names.count {
        case 0: data.authors?.original ?? title
        case 1: names[0]
        case 2: "\(names[0]) & \(names[1])"
        default: "\(names[0]) et al."
        }
        return year.map { "\(who) (\($0))" } ?? who
    }

    var year: String? {
        dateISO8601.map { String($0.prefix(4)) }
    }
}
