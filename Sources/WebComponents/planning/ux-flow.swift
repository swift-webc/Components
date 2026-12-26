import Constructors
import Foundation
import Primitives

/// A UX flow: the screens a visitor sees and the moves between them, as
/// one Primitives `Graph`, with named pathways through it (one route a
/// visitor takes, such as one hero-picker choice). One object serves
/// every view of it: a figure inlined in a page (the whole flow, some
/// pathways cut out, or several with one highlighted; `UXFlowFigure`),
/// the flow designer (`designerJSON`), and a comparison with another
/// version of the same flow (`UXFlowComparison`).
///
/// Screen ids are stable across versions of a flow: the same screen in
/// the current flow and a proposal has the same id, so a comparison
/// says what was added, removed or changed.
public struct UXFlow: Sendable {
    /// What a screen does for the visitor; the flow designer's jobs.
    public enum Job: String, Sendable, CaseIterable {
        case enter, recognise, qualify, match, commit, person

        public var label: String {
            switch self {
            case .enter: "Enter"
            case .recognise: "Recognise"
            case .qualify: "Qualify"
            case .match: "Match"
            case .commit: "Commit"
            case .person: "Person"
            }
        }
    }

    public struct Screen: Sendable, Equatable {
        public var title: String
        public var job: Job
        /// Where it is: a live page or a mockup.
        public var href: String?
        public var note: String?

        public init(
            _ title: String,
            job: Job,
            href: String? = nil,
            note: String? = nil
        ) {
            self.title = title
            self.job = job
            self.href = href
            self.note = note
        }
    }

    public struct Move: Sendable, Equatable {
        /// What the visitor does, or what decides it ("reactiviteit, socialisatie").
        public var label: String
        /// Skippable: the visitor may go on without it.
        public var optional: Bool

        public init(
            _ label: String = "",
            optional: Bool = false
        ) {
            self.label = label
            self.optional = optional
        }
    }

    /// One route through the flow, as the screens in order.
    public struct Pathway: Sendable {
        public var id: String
        public var label: String
        public var screens: [String]
        public var color: String
    }

    public typealias Map = Graph<String, Screen, String, Move>

    public let id: String
    public let title: String
    public let graph: Map
    public let pathways: [Pathway]
    /// Where the flow starts; the layout counts its columns from here.
    public let entries: [String]

    /// The colours pathways get in order (on light and dark grounds).
    public static let palette = ["#0F4C81", "#2f7d6d", "#b4532a", "#7a4fa8", "#2d6a2f", "#8a6d1f", "#9c2f5a", "#3d6f9e"]

    /// A flow from screens, moves (`from → to`) and pathways; a move's id
    /// is `from>to`. Invalid input (an unknown screen) is a programming
    /// error in a declared flow, so it stops the build.
    public init(
        id: String,
        title: String,
        screens: [(id: String, screen: Screen)],
        moves: [(from: String, to: String, move: Move)],
        pathways: [(id: String, label: String, screens: [String])],
        entries: [String]
    ) {
        self.id = id
        self.title = title
        self.entries = entries
        do {
            graph = try Map(
                nodes: screens.map { Map.Node(id: $0.id, value: $0.screen) },
                edges: moves.map { Map.Edge(id: "\($0.from)>\($0.to)", source: $0.from, destination: $0.to, value: $0.move) }
            )
        } catch {
            fatalError("flow \(id): \(error)")
        }
        self.pathways = pathways.enumerated().map { index, pathway in
            Pathway(id: pathway.id, label: pathway.label, screens: pathway.screens, color: Self.palette[index % Self.palette.count])
        }
    }

    public func pathway(
        _ id: String
    ) -> Pathway? {
        pathways.first { $0.id == id }
    }

    /// The moves a pathway takes: each pair of consecutive screens.
    func moves(
        of pathway: Pathway
    ) -> Set<String> {
        Set(zip(pathway.screens, pathway.screens.dropFirst()).map { "\($0)>\($1)" })
    }

    // MARK: - layout

    /// Columns from the entries (the fewest moves to reach a screen),
    /// rows in the order screens are first reached; a move back keeps
    /// both columns and the figure loops it under the boxes. As grid
    /// points (`row` is the column), the shape `GraphDiagram` takes.
    func positions(
        of graph: Map
    ) -> [String: GraphDiagram<String, String>.Point] {
        let ids = graph.nodes.map(\.id)
        let starts = entries.filter(ids.contains) + ids.filter { id in
            !entries.contains(id) && !graph.edges.contains { $0.destination == id }
        }
        // moves that loop back (found depth-first from the starts) don't count
        var back: Set<String> = []
        var state: [String: Int] = [:]   // 1: on the path, 2: done
        func visit(_ id: String) {
            state[id] = 1
            for edge in graph.edges where edge.source == id {
                switch state[edge.destination] {
                case 1: back.insert(edge.id)
                case nil: visit(edge.destination)
                default: break
                }
            }
            state[id] = 2
        }
        for id in starts + ids where state[id] == nil { visit(id) }

        // a screen's column: the longest route to it from a start
        var column: [String: Int] = [:]
        for id in starts { column[id] = 0 }
        for _ in 0..<ids.count {
            var changed = false
            for edge in graph.edges where !back.contains(edge.id) {
                let next = (column[edge.source] ?? 0) + 1
                if next > (column[edge.destination] ?? -1) {
                    column[edge.destination] = next
                    changed = true
                }
            }
            if !changed { break }
        }

        // within a column, the order screens are first reached
        var order: [String] = []
        var queue = starts
        var seen = Set(starts)
        var index = 0
        while index < queue.count {
            let id = queue[index]
            index += 1
            order.append(id)
            for edge in graph.edges where edge.source == id && !seen.contains(edge.destination) {
                seen.insert(edge.destination)
                queue.append(edge.destination)
            }
        }
        order += ids.filter { !seen.contains($0) }

        var used: [Int: Int] = [:]
        var points: [String: GraphDiagram<String, String>.Point] = [:]
        for id in order {
            let row = column[id] ?? 0
            let lane = used[row, default: 0]
            used[row] = lane + 1
            points[id] = .init(row: row, lane: lane)
        }
        return points
    }

    // MARK: - the flow designer

    /// The flow in the flow designer's own format (`v: 2`: nodes,
    /// edges, the funnels as the pathways), to open as an editable copy.
    public var designerJSON: [String: Any] {
        let points = positions(of: graph)
        let nodes: [[String: Any]] = graph.nodes.map { node in
            let point = points[node.id] ?? .init(row: 0, lane: 0)
            let funnels = pathways.enumerated().compactMap { index, pathway in
                pathway.screens.contains(node.id) ? index + 1 : nil
            }
            return [
                "id": node.id,
                "x": 40 + point.row * 320,
                "y": 60 + point.lane * 220,
                "job": node.value.job.rawValue,
                "title": node.value.title,
                "funnels": funnels,
                "status": "building",
                "link": node.value.href ?? "",
                "notes": node.value.note ?? "",
                "blocks": [],
            ]
        }
        let edges: [[String: Any]] = graph.edges.map { edge in
            [
                "id": edge.id,
                "from": edge.source,
                "to": edge.destination,
                "label": edge.value.label,
                "when": "",
                "optional": edge.value.optional,
            ]
        }
        var funnels: [String: Any] = [:]
        for (index, pathway) in pathways.enumerated() {
            funnels[String(index + 1)] = ["label": pathway.label, "color": pathway.color]
        }
        return ["v": 2, "nodes": nodes, "edges": edges, "rules": [], "funnels": funnels]
    }
}
