import Foundation
import HTML
import Primitives

public extension DocsCompendium {
    /// What the graph holds: a record, an article, an inquiry or a claim.
    /// Entries are not nodes; they live on their inquiries and claims.
    enum Node: Sendable {
        case record(Record)
        case article(Article)
        case inquiry(Inquiry)
        case claim(Claim)

        public var id: String {
            switch self {
            case .record(let record): record.id
            case .article(let article): article.id
            case .inquiry(let inquiry): inquiry.id
            case .claim(let claim): claim.id
            }
        }

        public var title: String {
            switch self {
            case .record(let record): record.title
            case .article(let article): article.page.title
            case .inquiry(let inquiry): inquiry.title
            case .claim(let claim): claim.title
            }
        }

        public var href: String {
            switch self {
            case .record(let record): record.page.href
            case .article(let article): article.page.href
            case .inquiry(let inquiry): inquiry.page.href
            case .claim(let claim): claim.page.href
            }
        }

        /// The column it is drawn in: a record's kind, or one column for
        /// articles, one for inquiries and one for claims.
        public func lane(
            _ copy: Copy = .english
        ) -> RecordKind {
            switch self {
            case .record(let record): record.kind
            case .article: RecordKind(DocsCompendium.articleKind, copy.article)
            case .inquiry: RecordKind(DocsCompendium.inquiryKind, copy.inquiries.inquiry)
            case .claim: RecordKind(DocsCompendium.claimKind, copy.claims.claim)
            }
        }
    }

    /// How two nodes tie: a declared relation between records, or one of
    /// the ties articles and inquiries have by what they are.
    enum Link: Sendable {
        case relation(Relation)
        /// Article to a record it was written against, or to the inquiry
        /// whose entry it pins.
        case pins
        /// Article to an inquiry it answers.
        case answers
        /// Inquiry or claim to a record it is about.
        case concerns
        /// Claim to an inquiry it is an expected answer to.
        case proposes
        /// Inquiry to the inquiry it came out of (`entry`: out of an
        /// entry on it).
        case from(entry: Bool)

        public func label(
            _ copy: Copy = .english
        ) -> String {
            switch self {
            case .relation(let relation): relation.kind.label.lowercased()
            case .pins: copy.inquiries.linkPins
            case .answers: copy.inquiries.linkAnswers
            case .concerns: copy.inquiries.linkConcerns
            case .proposes: copy.claims.linkProposes
            case .from(let entry): entry ? copy.inquiries.linkFromEntry : copy.inquiries.linkFrom
            }
        }
    }

    /// Records, articles and inquiries as nodes, their ties as edges
    /// (Primitives' `Graph`: ordered, directed, parallel edges allowed).
    typealias KnowledgeGraph = Graph<String, Node, String, Link>

    /// Everything and every tie. Nil only when the declarations are
    /// unsound (`diagnostics` says how).
    var graph: KnowledgeGraph? {
        graph(of: nil)
    }

    /// Only what is tied to something: for a picture of how the pages
    /// hang together.
    var connected: KnowledgeGraph? {
        var ids: Set<String> = []
        for edge in edges(among: nil) {
            ids.insert(edge.source)
            ids.insert(edge.destination)
        }
        return graph(of: ids)
    }

    /// A node with the nodes one tie away, either way, and the ties among
    /// them.
    func neighbourhood(
        of id: String
    ) -> KnowledgeGraph? {
        var ids: Set<String> = [id]
        for edge in edges(among: nil) where edge.source == id || edge.destination == id {
            ids.insert(edge.source)
            ids.insert(edge.destination)
        }
        return graph(of: ids)
    }

    func neighbourhood(
        of record: Record
    ) -> KnowledgeGraph? {
        neighbourhood(of: record.id)
    }

    private var nodes: [Node] {
        records.map(Node.record) + articles.map(Node.article) + inquiries.map(Node.inquiry) + claims.map(Node.claim)
    }

    /// Every tie whose two ends exist (and are in `ids`, when given).
    private func edges(
        among ids: Set<String>?
    ) -> [KnowledgeGraph.Edge] {
        let known = Set(nodes.map(\.id))
        var edges: [KnowledgeGraph.Edge] = []
        func add(
            _ id: String,
            _ source: String,
            _ destination: String,
            _ link: Link
        ) {
            guard known.contains(source), known.contains(destination), source != destination else { return }
            if let ids, !(ids.contains(source) && ids.contains(destination)) { return }
            edges.append(.init(id: id, source: source, destination: destination, value: link))
        }
        for record in records {
            for (index, relation) in record.relations.enumerated() {
                add("\(record.id)#\(index)", record.id, relation.target, .relation(relation))
            }
        }
        for article in articles {
            for (index, pin) in article.pins.enumerated() {
                if let target = pin.record ?? pin.entry.flatMap({ entry($0) }).flatMap({ $0.inquiries.first ?? $0.bears.first?.claim }) {
                    add("\(article.id)>pin\(index)", article.id, target, .pins)
                }
            }
            for (index, inquiry) in article.answers.enumerated() {
                add("\(article.id)>answer\(index)", article.id, inquiry, .answers)
            }
        }
        for inquiry in inquiries {
            for (index, record) in inquiry.about.enumerated() {
                add("\(inquiry.id)>about\(index)", inquiry.id, record, .concerns)
            }
            for (index, origin) in inquiry.from.enumerated() {
                if known.contains(origin) {
                    add("\(inquiry.id)>from\(index)", inquiry.id, origin, .from(entry: false))
                } else if let entry = entry(origin) {
                    for (other, parent) in entry.inquiries.enumerated() {
                        add("\(inquiry.id)>from\(index).\(other)", inquiry.id, parent, .from(entry: true))
                    }
                }
            }
        }
        for claim in claims {
            for (index, record) in claim.about.enumerated() {
                add("\(claim.id)>about\(index)", claim.id, record, .concerns)
            }
            for (index, inquiry) in claim.answers.enumerated() {
                add("\(claim.id)>answer\(index)", claim.id, inquiry, .proposes)
            }
        }
        return edges
    }

    private func graph(
        of ids: Set<String>?
    ) -> KnowledgeGraph? {
        let chosen = nodes.filter { ids?.contains($0.id) ?? true }
        return try? KnowledgeGraph(nodes: chosen.map { .init(id: $0.id, value: $0) }, edges: edges(among: ids))
    }
}

public extension DocsCompendium {
    /// A record graph drawn as SVG at build time: a column per kind of record
    /// (placed through `GraphDiagram`, a lane per kind and a row per record), each node a link to its record, each edge a curve from the
    /// record that declares the relation to its target, named on hover. No
    /// script.
    enum GraphFigure {
        static let nodeWidth = 216.0
        static let nodeHeight = 44.0
        static let columnGap = 96.0
        static let rowGap = 14.0
        static let margin = 12.0

        static func escaped(
            _ text: String
        ) -> String {
            text.replacingOccurrences(of: "&", with: "&amp;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
                .replacingOccurrences(of: "\"", with: "&quot;")
        }

        static func short(
            _ text: String,
            _ limit: Int = 29
        ) -> String {
            text.count <= limit ? text : String(text.prefix(limit - 1)).trimmingCharacters(in: .whitespaces) + "…"
        }

        static func number(
            _ value: Double
        ) -> String {
            String(Int(value.rounded()))
        }

        /// `kinds` orders the columns, left to right (kinds not named follow
        /// in order of appearance, articles and inquiries among them);
        /// `focus` is what the page is about: drawn filled, not linked;
        /// `explorable` adds what the graph page's script reads.
        static func figure(
            _ graph: DocsCompendium.KnowledgeGraph,
            kinds order: [DocsCompendium.RecordKind] = [],
            focus: String? = nil,
            label: String,
            copy: DocsCompendium.Copy = .english,
            explorable: Bool = false
        ) -> (any HTMLNode)? {
            typealias Diagram = GraphDiagram<String, String>
            guard graph.nodes.count > 1, !graph.edges.isEmpty else { return nil }

            // a lane per kind that is present, a row per record in it
            var kinds = order.filter { kind in graph.nodes.contains { $0.value.lane(copy) == kind } }
            for node in graph.nodes where !kinds.contains(node.value.lane(copy)) {
                kinds.append(node.value.lane(copy))
            }
            var positions: [String: Diagram.Point] = [:]
            var heights: [Int: Int] = [:]
            for node in graph.nodes {
                let lane = kinds.firstIndex(of: node.value.lane(copy)) ?? 0
                positions[node.id] = .init(row: heights[lane, default: 0], lane: lane)
                heights[lane, default: 0] += 1
            }
            guard let diagram = try? graph.diagram(positions: positions) else { return nil }

            let tallest = heights.values.max() ?? 1
            let step = nodeHeight + rowGap
            let header = 22.0
            let width = margin * 2 + Double(kinds.count) * nodeWidth + Double(kinds.count - 1) * columnGap
            let height = margin * 2 + header + Double(tallest) * step - rowGap

            func origin(
                _ point: Diagram.Point
            ) -> (x: Double, y: Double) {
                // shorter columns sit in the middle of the tallest
                let offset = Double(tallest - (heights[point.lane] ?? 1)) * step / 2
                return (margin + Double(point.lane) * (nodeWidth + columnGap), margin + header + offset + Double(point.row) * step)
            }

            let layout = explorable
                ? " data-graph-layout=\"\([nodeWidth, nodeHeight, columnGap, rowGap, margin, header].map(number).joined(separator: " "))\""
                : ""
            var svg = "<svg class=\"wc-docs-graph__svg\" viewBox=\"0 0 \(number(width)) \(number(height))\" width=\"\(number(width))\" height=\"\(number(height))\" role=\"\(explorable ? "group" : "img")\" aria-label=\"\(escaped(label))\"\(layout)>"
            svg += "<defs><marker id=\"wc-docs-graph-arrow\" viewBox=\"0 0 8 8\" refX=\"7\" refY=\"4\" markerWidth=\"7\" markerHeight=\"7\" orient=\"auto-start-reverse\"><path d=\"M0 0 8 4 0 8z\" class=\"wc-docs-graph__arrow\"/></marker></defs>"

            for (lane, kind) in kinds.enumerated() {
                let x = margin + Double(lane) * (nodeWidth + columnGap)
                let hook = explorable ? " data-lane-label=\"\(escaped(kind.id))\"" : ""
                svg += "<text class=\"wc-docs-graph__kind\"\(hook) x=\"\(number(x))\" y=\"\(number(margin + 10))\">\(escaped(kind.label))</text>"
            }

            // edges under the nodes
            for edge in diagram.edges {
                guard let from = diagram.position(of: edge.source), let to = diagram.position(of: edge.destination),
                      let link = graph.edges.first(where: { $0.id == edge.id })?.value,
                      let source = graph.nodes.first(where: { $0.id == edge.source })?.value,
                      let target = graph.nodes.first(where: { $0.id == edge.destination })?.value
                else { continue }
                let a = origin(from)
                let b = origin(to)
                let path: String
                if from.lane == to.lane {
                    // within a column: out and back in on the right
                    let x = a.x + nodeWidth
                    let bend = 34.0 + 6.0 * Double(abs(from.row - to.row))
                    path = "M\(number(x)) \(number(a.y + nodeHeight / 2)) C\(number(x + bend)) \(number(a.y + nodeHeight / 2)) \(number(x + bend)) \(number(b.y + nodeHeight / 2)) \(number(x + 2)) \(number(b.y + nodeHeight / 2))"
                } else {
                    let rightward = from.lane < to.lane
                    let x1 = rightward ? a.x + nodeWidth : a.x
                    let x2 = rightward ? b.x - 2 : b.x + nodeWidth + 2
                    let middle = (x1 + x2) / 2
                    path = "M\(number(x1)) \(number(a.y + nodeHeight / 2)) C\(number(middle)) \(number(a.y + nodeHeight / 2)) \(number(middle)) \(number(b.y + nodeHeight / 2)) \(number(x2)) \(number(b.y + nodeHeight / 2))"
                }
                let touches = focus == nil || edge.source == focus || edge.destination == focus
                let hook = explorable ? " data-from=\"\(escaped(edge.source))\" data-to=\"\(escaped(edge.destination))\"" : ""
                svg += "<path class=\"wc-docs-graph__edge\(touches ? "" : " wc-docs-graph__edge--far")\"\(hook) d=\"\(path)\" marker-end=\"url(#wc-docs-graph-arrow)\"><title>\(escaped("\(source.title): \(link.label(copy)) \(target.title)"))</title></path>"
            }

            for node in diagram.nodes {
                guard let value = graph.nodes.first(where: { $0.id == node.id })?.value else { continue }
                let at = origin(node.position)
                let current = value.id == focus
                let box = "<rect class=\"wc-docs-graph__box\" x=\"\(number(at.x))\" y=\"\(number(at.y))\" width=\"\(number(nodeWidth))\" height=\"\(number(nodeHeight))\" rx=\"9\"/>"
                    + "<text class=\"wc-docs-graph__label\" x=\"\(number(at.x + 12))\" y=\"\(number(at.y + nodeHeight / 2 + 5))\">\(escaped(short(value.title)))</text>"
                    + "<title>\(escaped(value.title))</title>"
                let hook = explorable
                    ? " data-node=\"\(escaped(value.id))\" data-lane=\"\(escaped(value.lane(copy).id))\" data-x=\"\(number(at.x))\" data-y=\"\(number(at.y))\""
                    : ""
                svg += current
                    ? "<g class=\"wc-docs-graph__node wc-docs-graph__node--current\">\(box)</g>"
                    : "<a class=\"wc-docs-graph__node\" href=\"\(escaped(value.href))\"\(hook)>\(box)</a>"
            }
            svg += "</svg>"

            return HTML.el(.figure, ["class": "wc-docs-graph"]) {
                HTML.raw(svg)
            }
        }
    }
}
