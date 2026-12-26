import Constructors
import CSS
import Foundation
import HTML
import Difference
import Primitives

/// One view of a `UXFlow`, drawn on the server as an SVG figure with a
/// legend: no script, so it works in any page. What it
/// shows is a selection of the one flow; the flow itself never changes.
public struct UXFlowFigure: Sendable {
    public enum Show: Sendable {
        /// Every screen and move.
        case all
        /// Only the screens of these pathways (the rest cut away).
        case pathways([String])
        /// One screen and what lies within `depth` moves of it, either way.
        case around(String, depth: Int)
    }

    /// A screen's or move's state in a comparison (`UXFlowComparison`).
    public enum Mark: String, Sendable {
        case added, removed, modified
    }

    let flow: UXFlow
    var show: Show = .all
    /// Pathways drawn in their colour; every other move is muted. Empty:
    /// every pathway in its colour.
    var highlight: [String] = []
    var caption: String
    /// The moves' labels on the arrows.
    var labels: Bool = true
    /// Comparison marks, by screen id and move id.
    var screenMarks: [String: Mark] = [:]
    var moveMarks: [String: Mark] = [:]
    /// Where screens go, when not the flow's own layout (a comparison
    /// places both versions' screens).
    var placement: [String: GraphDiagram<String, String>.Point]? = nil

    public init(
        flow: UXFlow,
        show: Show = .all,
        highlight: [String] = [],
        caption: String,
        labels: Bool = true
    ) {
        self.flow = flow
        self.show = show
        self.highlight = highlight
        self.caption = caption
        self.labels = labels
    }

    public var node: any HTMLNode { HTML.raw(html) }

    // MARK: - selection

    var graph: UXFlow.Map {
        let full = flow.graph
        let keep: Set<String>
        switch show {
        case .all:
            return full
        case .pathways(let ids):
            keep = Set(ids.compactMap(flow.pathway).flatMap(\.screens))
        case .around(let center, let depth):
            var reached: Set<String> = [center]
            var frontier: Set<String> = [center]
            for _ in 0..<max(0, depth) {
                var next: Set<String> = []
                for edge in full.edges {
                    if frontier.contains(edge.source) { next.insert(edge.destination) }
                    if frontier.contains(edge.destination) { next.insert(edge.source) }
                }
                frontier = next.subtracting(reached)
                reached.formUnion(next)
            }
            keep = reached
        }
        return (try? full.induced_subgraph(selecting_nodes: { keep.contains($0.id) })) ?? full
    }

    // MARK: - drawing

    static let column = 236.0, row = 84.0, width = 176.0, height = 54.0, pad = 18.0, loop = 56.0, arc = 44.0

    /// Columns left to right (`UXFlow.positions`), each column centred on
    /// the tallest; a move is a curve from its screen's right edge to the
    /// next one's left edge, a move back loops under the boxes.
    var svg: String {
        let graph = self.graph
        let points = placement ?? flow.positions(of: graph)
        guard !graph.nodes.isEmpty else { return "" }

        let highlighted = highlight.isEmpty ? flow.pathways : highlight.compactMap(flow.pathway)
        var colourOfMove: [String: String] = [:]
        // the last highlighted pathway wins a shared move: it is drawn on top
        for pathway in highlighted {
            for move in flow.moves(of: pathway) { colourOfMove[move] = pathway.color }
        }
        let screensLit = Set(highlighted.flatMap(\.screens))

        // a move that skips a column arcs over the boxes between: room above
        let skips = graph.edges.contains { (points[$0.destination]?.row ?? 0) - (points[$0.source]?.row ?? 0) > 1 }
        let top = skips ? Self.arc : 0
        var perColumn: [Int: Int] = [:]
        for point in points.values { perColumn[point.row, default: 0] += 1 }
        let columns = (perColumn.keys.max() ?? 0) + 1
        let lanes = perColumn.values.max() ?? 1
        func centre(_ id: String) -> (x: Double, y: Double) {
            let point = points[id] ?? .init(row: 0, lane: 0)
            let shift = Double(lanes - (perColumn[point.row] ?? 1)) / 2
            return (Self.pad + Double(point.row) * Self.column + Self.width / 2, top + Self.pad + (Double(point.lane) + shift) * Self.row + Self.height / 2)
        }
        let backwards = graph.edges.contains { (points[$0.destination]?.row ?? 0) <= (points[$0.source]?.row ?? 0) }
        let w = Self.pad * 2 + Double(columns - 1) * Self.column + Self.width
        let h = top + Self.pad * 2 + Double(lanes - 1) * Self.row + Self.height + (backwards ? Self.loop : 0)

        var out = "<svg class=\"wc-ux-flow__svg\" viewBox=\"0 0 \(Int(w)) \(Int(h))\" width=\"\(Int(w))\" role=\"img\" aria-label=\"\(Self.escape(flow.title))\">"
        out += "<defs><marker id=\"wc-ux-flow__arrow-\(flow.id)\" viewBox=\"0 0 10 10\" refX=\"9\" refY=\"5\" markerWidth=\"7\" markerHeight=\"7\" orient=\"auto-start-reverse\"><path d=\"M0 0 10 5 0 10z\" fill=\"context-stroke\"/></marker></defs>"

        // moves first, under the screens; muted ones before coloured ones
        let edges = graph.edges.sorted { (colourOfMove[$0.id] != nil ? 1 : 0) < (colourOfMove[$1.id] != nil ? 1 : 0) }
        var labelsOut = ""
        // the same words into the same screen ("Vraag aan" from every page) once
        var labelled: Set<String> = []
        for edge in edges {
            let a = centre(edge.source), b = centre(edge.destination)
            let start: (Double, Double), end: (Double, Double), c1: (Double, Double), c2: (Double, Double)
            if b.x > a.x {
                start = (a.x + Self.width / 2, a.y)
                end = (b.x - Self.width / 2, b.y)
                let pull = (end.0 - start.0) / 2
                let span = Int(((b.x - a.x) / Self.column).rounded())
                if span > 1 {
                    // over the boxes in between: control points near the
                    // top edge, so the curve crests in the room above
                    let crest = Self.pad
                    c1 = (start.0 + pull / 2, crest)
                    c2 = (end.0 - pull / 2, crest)
                } else {
                    c1 = (start.0 + pull, start.1)
                    c2 = (end.0 - pull, end.1)
                }
            } else {
                start = (a.x, a.y + Self.height / 2)
                end = (b.x, b.y + Self.height / 2)
                c1 = (start.0, start.1 + Self.loop)
                c2 = (end.0, end.1 + Self.loop)
            }
            let d = "M\(Self.format(start.0)) \(Self.format(start.1)) C\(Self.format(c1.0)) \(Self.format(c1.1)) \(Self.format(c2.0)) \(Self.format(c2.1)) \(Self.format(end.0)) \(Self.format(end.1))"
            var classes = ["wc-ux-flow__move"]
            if let mark = moveMarks[edge.id] { classes.append("wc-ux-flow__\(mark.rawValue)") }
            if edge.value.optional { classes.append("wc-ux-flow__optional") }
            // a comparison's mark wins over a pathway's colour
            let colour = moveMarks[edge.id] == nil ? colourOfMove[edge.id] : nil
            if colour == nil && moveMarks[edge.id] == nil { classes.append("wc-ux-flow__muted") }
            let style = colour.map { " style=\"stroke:\($0)\"" } ?? ""
            out += "<path class=\"\(classes.joined(separator: " "))\" d=\"\(d)\" fill=\"none\" marker-end=\"url(#wc-ux-flow__arrow-\(flow.id))\"\(style)><title>\(Self.escape(edge.value.label))</title></path>"
            if labels, !edge.value.label.isEmpty, labelled.insert(edge.destination + "|" + edge.value.label).inserted {
                // at the curve's middle (t = ½), over the lines
                let lx = (start.0 + 3 * c1.0 + 3 * c2.0 + end.0) / 8, ly = (start.1 + 3 * c1.1 + 3 * c2.1 + end.1) / 8 - 4
                labelsOut += "<text class=\"wc-ux-flow__label\" x=\"\(Self.format(lx))\" y=\"\(Self.format(ly))\" text-anchor=\"middle\">\(Self.escape(Self.short(edge.value.label, 34)))</text>"
            }
        }

        for node in graph.nodes {
            let screen = node.value
            let c = centre(node.id)
            let left = c.x - Self.width / 2, top = c.y - Self.height / 2
            var classes = ["wc-ux-flow__screen", "wc-ux-flow__\(screen.job.rawValue)"]
            if !screensLit.contains(node.id) { classes.append("wc-ux-flow__muted") }
            if let mark = screenMarks[node.id] { classes.append("wc-ux-flow__\(mark.rawValue)") }
            let box = "<rect x=\"\(Self.format(left))\" y=\"\(Self.format(top))\" width=\"\(Int(Self.width))\" height=\"\(Int(Self.height))\" rx=\"10\"/>"
                + "<text class=\"wc-ux-flow__job\" x=\"\(Self.format(left + 12))\" y=\"\(Self.format(top + 19))\">\(Self.escape(screen.job.label))</text>"
                + "<text class=\"wc-ux-flow__title\" x=\"\(Self.format(left + 12))\" y=\"\(Self.format(top + 39))\">\(Self.escape(Self.short(screen.title, 23)))</text>"
                + "<title>\(Self.escape(screen.title + (screen.note.map { ". " + $0 } ?? "")))</title>"
            if let href = screen.href {
                out += "<a href=\"\(Self.escape(href))\" class=\"\(classes.joined(separator: " "))\">\(box)</a>"
            } else {
                out += "<g class=\"\(classes.joined(separator: " "))\">\(box)</g>"
            }
        }
        out += labelsOut + "</svg>"
        return out
    }

    /// The figure with its legend (the pathways shown, and the marks).
    var html: String {
        let shown: [UXFlow.Pathway]
        switch show {
        case .pathways(let ids): shown = ids.compactMap(flow.pathway)
        default: shown = flow.pathways
        }
        let lit = Set(highlight.isEmpty ? flow.pathways.map(\.id) : highlight)
        var legend = shown.map { pathway in
            "<span class=\"wc-ux-flow__key\(lit.contains(pathway.id) ? "" : " wc-ux-flow__key--muted")\"><span class=\"wc-ux-flow__swatch\" style=\"background:\(pathway.color)\"></span>\(Self.escape(pathway.label))</span>"
        }
        let marks = Set(screenMarks.values).union(moveMarks.values)
        for mark in [Mark.added, .removed, .modified] where marks.contains(mark) {
            legend.append("<span class=\"wc-ux-flow__key wc-ux-flow__key--\(mark.rawValue)\"><span class=\"wc-ux-flow__swatch\"></span>\(mark.rawValue.capitalized)</span>")
        }
        return "<figure class=\"wc-ux-flow\"><div class=\"wc-ux-flow__scroll\">\(svg)</div>"
            + "<figcaption><span class=\"wc-ux-flow__legend\">\(legend.joined())</span><span class=\"wc-ux-flow__caption\">\(caption)</span></figcaption></figure>"
    }

    static func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(of: "\"", with: "&quot;")
    }

    static func short(_ text: String, _ length: Int) -> String {
        text.count <= length ? text : String(text.prefix(length - 1)) + "…"
    }

    static func format(_ value: Double) -> String {
        String(Int(value.rounded()))
    }

    /// The figure's styles, on the theme's colours.
    static var rules: [CSSRule] {
        [
            PlanningStyle.rule(".wc-ux-flow", "margin: 28px 0; padding: 0"),
            PlanningStyle.rule(".wc-ux-flow__scroll", "overflow-x: auto; padding: 4px 0 8px"),
            PlanningStyle.rule(".wc-ux-flow__svg", "display: block; max-width: none; height: auto; color: var(--wc-color-text); font: 12px/1 var(--wc-font-body, ui-sans-serif, system-ui, sans-serif)"),
            PlanningStyle.rule(".wc-ux-flow__move", "fill: none; stroke: currentColor; stroke-width: 2; stroke-linejoin: round"),
            PlanningStyle.rule(".wc-ux-flow__move.wc-ux-flow__muted", "stroke: color-mix(in oklab, currentColor 28%, transparent); stroke-width: 1.5"),
            PlanningStyle.rule(".wc-ux-flow__move.wc-ux-flow__optional", "stroke-dasharray: 5 4"),
            PlanningStyle.rule(".wc-ux-flow__label", "fill: color-mix(in oklab, var(--wc-color-text-muted) 77%, var(--wc-color-text)); font-size: 10.5px; paint-order: stroke; stroke: var(--wc-color-surface-raised); stroke-width: 4px; stroke-linejoin: round"),
            PlanningStyle.rule(".wc-ux-flow__screen rect", "fill: var(--wc-color-surface-raised); stroke: color-mix(in oklab, currentColor 30%, transparent); stroke-width: 1.2"),
            PlanningStyle.rule(".wc-ux-flow__screen .wc-ux-flow__job", "fill: color-mix(in oklab, currentColor 55%, transparent); font-size: 9.5px; letter-spacing: .06em; text-transform: uppercase"),
            PlanningStyle.rule(".wc-ux-flow__screen .wc-ux-flow__title", "fill: currentColor; font-size: 13px; font-weight: 600"),
            PlanningStyle.rule("a.wc-ux-flow__screen:hover rect", "stroke: currentColor"),
            PlanningStyle.rule(".wc-ux-flow__screen.wc-ux-flow__muted", "opacity: .45"),
            PlanningStyle.rule(".wc-ux-flow__screen.wc-ux-flow__added rect", "stroke: #2d8a4e; stroke-width: 2.2"),
            PlanningStyle.rule(".wc-ux-flow__screen.wc-ux-flow__removed rect", "stroke: #c0392b; stroke-width: 2.2; stroke-dasharray: 5 4"),
            PlanningStyle.rule(".wc-ux-flow__screen.wc-ux-flow__modified rect", "stroke: #c98a06; stroke-width: 2.2"),
            PlanningStyle.rule(".wc-ux-flow__move.wc-ux-flow__added", "stroke: #2d8a4e; stroke-width: 2.4"),
            PlanningStyle.rule(".wc-ux-flow__move.wc-ux-flow__removed", "stroke: #c0392b; stroke-dasharray: 5 4; stroke-width: 1.3; opacity: .55"),
            PlanningStyle.rule(".wc-ux-flow__move.wc-ux-flow__modified", "stroke: #c98a06"),
            PlanningStyle.rule(".wc-ux-flow figcaption", "display: grid; gap: 6px; margin-top: 8px; font-size: 14px; color: var(--wc-color-text-muted)"),
            PlanningStyle.rule(".wc-ux-flow__legend", "display: flex; flex-wrap: wrap; gap: 6px 14px; font-size: 13px"),
            PlanningStyle.rule(".wc-ux-flow__key", "display: inline-flex; align-items: center; gap: 6px"),
            PlanningStyle.rule(".wc-ux-flow__key--muted", "opacity: .5"),
            PlanningStyle.rule(".wc-ux-flow__swatch", "display: inline-block; width: 18px; height: 3px; border-radius: 2px; background: currentColor"),
            PlanningStyle.rule(".wc-ux-flow__key--added .wc-ux-flow__swatch", "background: #2d8a4e"),
            PlanningStyle.rule(".wc-ux-flow__key--removed .wc-ux-flow__swatch", "background: #c0392b"),
            PlanningStyle.rule(".wc-ux-flow__key--modified .wc-ux-flow__swatch", "background: #c98a06"),
        ]
    }
}

/// Two versions of a flow, compared on screen and move ids
/// (`GraphDiffer`): one figure of both, the added marked, the removed
/// kept in place and struck, the changed (a new title or label) marked.
public struct UXFlowComparison: Sendable {
    public let before: UXFlow
    public let after: UXFlow

    public init(
        before: UXFlow,
        after: UXFlow
    ) {
        self.before = before
        self.after = after
    }

    var difference: GraphDifference<String, UXFlow.Screen, String, UXFlow.Move> {
        GraphDiffer.make(before: before.graph, after: after.graph, equivalent_node: { $0.title == $1.title }, equivalent_edge: { $0.label == $1.label })
    }

    /// The union of both, drawn on the after flow's pathways.
    public func figure(
        caption: String
    ) -> UXFlowFigure {
        let difference = self.difference
        var nodes = after.graph.nodes
        for change in difference.nodes where change.change == .removed {
            if let node = change.before { nodes.append(node) }
        }
        let ids = Set(nodes.map(\.id))
        var edges = after.graph.edges
        for change in difference.edges where change.change == .removed {
            if let edge = change.before, ids.contains(edge.source), ids.contains(edge.destination) { edges.append(edge) }
        }
        let union = UXFlow(
            id: after.id + "-against-" + before.id,
            title: after.title + " against " + before.title,
            screens: nodes.map { ($0.id, $0.value) },
            moves: edges.map { ($0.source, $0.destination, $0.value) },
            pathways: after.pathways.map { ($0.id, $0.label, $0.screens) },
            entries: after.entries
        )
        var screenMarks: [String: UXFlowFigure.Mark] = [:]
        for change in difference.nodes {
            switch change.change {
            case .added: screenMarks[change.id] = .added
            case .removed: screenMarks[change.id] = .removed
            case .modified: screenMarks[change.id] = .modified
            case .unchanged: break
            }
        }
        var moveMarks: [String: UXFlowFigure.Mark] = [:]
        for change in difference.edges {
            switch change.change {
            case .added: moveMarks[change.id] = .added
            case .removed: moveMarks[change.id] = .removed
            case .modified: moveMarks[change.id] = .modified
            case .unchanged: break
            }
        }
        // the proposal's layout; a removed screen in its old column, below
        var placement = after.positions(of: after.graph)
        let old = before.positions(of: before.graph)
        var used: [Int: Int] = [:]
        for point in placement.values { used[point.row] = max(used[point.row] ?? 0, point.lane + 1) }
        for change in difference.nodes where change.change == .removed {
            let row = old[change.id]?.row ?? 0
            placement[change.id] = .init(row: row, lane: used[row, default: 0])
            used[row, default: 0] += 1
        }
        var figure = UXFlowFigure(flow: union, caption: caption, labels: false)
        figure.screenMarks = screenMarks
        figure.moveMarks = moveMarks
        figure.placement = placement
        return figure
    }

    /// The changes as sentences, for a list under the figure.
    public var summary: [String] {
        let difference = self.difference
        func title(_ id: String) -> String {
            (after.graph.nodes.first { $0.id == id } ?? before.graph.nodes.first { $0.id == id })?.value.title ?? id
        }
        var lines: [String] = []
        for change in difference.nodes where change.change != .unchanged {
            switch change.change {
            case .added: lines.append("<b>Added</b>: \(UXFlowFigure.escape(title(change.id)))")
            case .removed: lines.append("<b>Gone</b>: \(UXFlowFigure.escape(title(change.id)))")
            case .modified: lines.append("<b>Renamed</b>: \(UXFlowFigure.escape(change.before?.value.title ?? "")) → \(UXFlowFigure.escape(change.after?.value.title ?? ""))")
            case .unchanged: break
            }
        }
        for change in difference.edges where change.change != .unchanged {
            let edge = change.after ?? change.before
            guard let edge else { continue }
            let move = "\(UXFlowFigure.escape(title(edge.source))) → \(UXFlowFigure.escape(title(edge.destination)))"
            switch change.change {
            case .added: lines.append("<b>New move</b>: \(move)")
            case .removed: lines.append("<b>Move gone</b>: \(move)")
            case .modified: lines.append("<b>Move changed</b>: \(move), now “\(UXFlowFigure.escape(change.after?.value.label ?? ""))”")
            case .unchanged: break
            }
        }
        return lines
    }
}
