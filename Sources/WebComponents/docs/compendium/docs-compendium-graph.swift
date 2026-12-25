import Foundation
import HTML
import Primitives

public extension DocsCompendium {
    /// Records as nodes, their declared relations as edges (Primitives'
    /// `Graph`: ordered, directed, parallel edges allowed).
    typealias RecordGraph = Graph<String, Record, String, Relation>

    /// Every record and relation. Nil only when the declarations are
    /// unsound (`diagnostics` says how).
    var graph: RecordGraph? {
        graph(of: records)
    }

    /// A record with the records one relation away, either way, and the
    /// relations among them.
    func neighbourhood(
        of record: Record
    ) -> RecordGraph? {
        var ids: Set<String> = [record.id]
        ids.formUnion(record.relations.map(\.target))
        ids.formUnion(records.filter { other in other.relations.contains { $0.target == record.id } }.map(\.id))
        return graph(of: records.filter { ids.contains($0.id) })
    }

    private func graph(
        of chosen: [Record]
    ) -> RecordGraph? {
        let ids = Set(chosen.map(\.id))
        var edges: [RecordGraph.Edge] = []
        for record in chosen {
            for (index, relation) in record.relations.enumerated() where ids.contains(relation.target) {
                edges.append(
                    .init(
                        id: "\(record.id)#\(index)",
                        source: record.id,
                        destination: relation.target,
                        value: relation
                    )
                )
            }
        }
        return try? RecordGraph(nodes: chosen.map { .init(id: $0.id, value: $0) }, edges: edges)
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
        /// in order of appearance); `focus` is the record the page is about:
        /// drawn filled, not linked.
        static func figure(
            _ graph: DocsCompendium.RecordGraph,
            kinds order: [DocsCompendium.RecordKind] = [],
            focus: String? = nil,
            label: String
        ) -> (any HTMLNode)? {
            typealias Diagram = GraphDiagram<String, String>
            guard graph.nodes.count > 1, !graph.edges.isEmpty else { return nil }

            // a lane per kind that is present, a row per record in it
            var kinds = order.filter { kind in graph.nodes.contains { $0.value.kind == kind } }
            for node in graph.nodes where !kinds.contains(node.value.kind) {
                kinds.append(node.value.kind)
            }
            var positions: [String: Diagram.Point] = [:]
            var heights: [Int: Int] = [:]
            for node in graph.nodes {
                let lane = kinds.firstIndex(of: node.value.kind) ?? 0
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

            var svg = "<svg class=\"wc-docs-graph__svg\" viewBox=\"0 0 \(number(width)) \(number(height))\" width=\"\(number(width))\" height=\"\(number(height))\" role=\"img\" aria-label=\"\(escaped(label))\">"
            svg += "<defs><marker id=\"wc-docs-graph-arrow\" viewBox=\"0 0 8 8\" refX=\"7\" refY=\"4\" markerWidth=\"7\" markerHeight=\"7\" orient=\"auto-start-reverse\"><path d=\"M0 0 8 4 0 8z\" class=\"wc-docs-graph__arrow\"/></marker></defs>"

            for (lane, kind) in kinds.enumerated() {
                let x = margin + Double(lane) * (nodeWidth + columnGap)
                svg += "<text class=\"wc-docs-graph__kind\" x=\"\(number(x))\" y=\"\(number(margin + 10))\">\(escaped(kind.label))</text>"
            }

            // edges under the nodes
            for edge in diagram.edges {
                guard let from = diagram.position(of: edge.source), let to = diagram.position(of: edge.destination),
                      let relation = graph.edges.first(where: { $0.id == edge.id })?.value,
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
                svg += "<path class=\"wc-docs-graph__edge\(touches ? "" : " wc-docs-graph__edge--far")\" d=\"\(path)\" marker-end=\"url(#wc-docs-graph-arrow)\"><title>\(escaped("\(source.title): \(relation.kind.label.lowercased()) \(target.title)"))</title></path>"
            }

            for node in diagram.nodes {
                guard let record = graph.nodes.first(where: { $0.id == node.id })?.value else { continue }
                let at = origin(node.position)
                let current = record.id == focus
                let box = "<rect class=\"wc-docs-graph__box\" x=\"\(number(at.x))\" y=\"\(number(at.y))\" width=\"\(number(nodeWidth))\" height=\"\(number(nodeHeight))\" rx=\"9\"/>"
                    + "<text class=\"wc-docs-graph__label\" x=\"\(number(at.x + 12))\" y=\"\(number(at.y + nodeHeight / 2 + 5))\">\(escaped(short(record.title)))</text>"
                    + "<title>\(escaped(record.title))</title>"
                svg += current
                    ? "<g class=\"wc-docs-graph__node wc-docs-graph__node--current\">\(box)</g>"
                    : "<a class=\"wc-docs-graph__node\" href=\"\(escaped(record.page.href))\">\(box)</a>"
            }
            svg += "</svg>"

            return HTML.el(.figure, ["class": "wc-docs-graph"]) {
                HTML.raw(svg)
            }
        }
    }
}
