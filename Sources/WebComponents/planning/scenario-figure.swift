import CSS
import Foundation
import HTML
import JS

/// How a system works, by scenario: one drawing of its parts, and for each
/// scenario which parts take part, the steps in words and a few facts.
/// Choosing a scenario lights its path. Everything is in the page: without
/// the script the first scenario reads as written.
///
/// The drawing is a `Canvas` of zones, parts and the connections between
/// them, by id; a scenario names the ids. Several figures can share a page.
/// Steps and facts are trusted inline HTML; names in the drawing are text.
public struct ScenarioFigure: Sendable {
    /// How a part or a connection takes part in a scenario. One that a
    /// scenario leaves out is drawn quiet.
    public enum Part: String, Sendable {
        case active
        /// Works from an older copy, or in the background.
        case stale
        /// Unreachable, or refused.
        case down
    }

    public struct Scenario: Sendable {
        public let id: String
        public let label: String
        /// The state by part or connection id.
        public let parts: [String: Part]
        public let steps: [String]
        public let facts: [(label: String, value: String)]

        public init(
            id: String,
            label: String,
            active: [String],
            stale: [String] = [],
            down: [String] = [],
            steps: [String],
            facts: [(label: String, value: String)] = []
        ) {
            self.id = id
            self.label = label
            var parts: [String: Part] = [:]
            for part in active { parts[part] = .active }
            for part in stale { parts[part] = .stale }
            for part in down { parts[part] = .down }
            self.parts = parts
            self.steps = steps
            self.facts = facts
        }
    }

    /// The drawing, in the SVG's own units.
    public struct Canvas: Sendable {
        public let width: Int
        public let height: Int
        /// What the drawing shows, for who cannot see it.
        public let label: String
        var zones: [String] = []
        var connections: [String] = []
        var parts: [String] = []
        public private(set) var ids: Set<String> = []

        public init(
            width: Int,
            height: Int,
            label: String
        ) {
            self.width = width
            self.height = height
            self.label = label
        }

        /// An area parts stand in (a network, a machine).
        public mutating func zone(
            _ name: String,
            x: Int,
            y: Int,
            width: Int,
            height: Int
        ) {
            zones.append("<rect class=\"wc-scenario__zone\" x=\"\(x)\" y=\"\(y)\" width=\"\(width)\" height=\"\(height)\" rx=\"10\"/><text class=\"wc-scenario__zone-name\" x=\"\(x + 14)\" y=\"\(y + 22)\">\(UXFlowFigure.escape(name))</text>")
        }

        /// A part: its name, lines under it, and a word at its corner.
        public mutating func part(
            _ id: String,
            _ name: String,
            _ lines: [String] = [],
            note: String? = nil,
            x: Int,
            y: Int,
            width: Int,
            height: Int = 64
        ) {
            ids.insert(id)
            var markup = "<g class=\"wc-scenario__part\" data-part=\"\(id)\"><rect x=\"\(x)\" y=\"\(y)\" width=\"\(width)\" height=\"\(height)\" rx=\"8\"/>"
            markup += "<text class=\"wc-scenario__name\" x=\"\(x + 12)\" y=\"\(y + 24)\">\(UXFlowFigure.escape(name))</text>"
            for (index, line) in lines.enumerated() {
                markup += "<text class=\"wc-scenario__line\" x=\"\(x + 12)\" y=\"\(y + 43 + index * 16)\">\(UXFlowFigure.escape(line))</text>"
            }
            if let note {
                markup += "<text class=\"wc-scenario__note\" x=\"\(x + width - 10)\" y=\"\(y - 5)\" text-anchor=\"end\">\(UXFlowFigure.escape(note))</text>"
            }
            parts.append(markup + "</g>")
        }

        /// A connection, as SVG path data.
        public mutating func connection(
            _ id: String,
            _ path: String
        ) {
            ids.insert(id)
            connections.append("<path class=\"wc-scenario__connection\" data-part=\"\(id)\" d=\"\(path)\"/>")
        }

        var svg: String {
            "<svg viewBox=\"0 0 \(width) \(height)\" role=\"img\" aria-label=\"\(UXFlowFigure.escape(label))\">"
                + zones.joined() + connections.joined() + parts.joined() + "</svg>"
        }
    }

    public let id: String
    public let canvas: Canvas
    public let scenarios: [Scenario]

    public init(
        id: String,
        canvas: Canvas,
        scenarios: [Scenario]
    ) {
        self.id = id
        self.canvas = canvas
        self.scenarios = scenarios
    }

    /// Ids the scenarios name that the drawing does not have; empty when
    /// sound.
    public var unknownParts: [String] {
        Set(scenarios.flatMap(\.parts.keys)).subtracting(canvas.ids).sorted()
    }

    public var node: any HTMLNode {
        HTML.el(.figure, ["class": "wc-scenario", "data-scenarios": id]) {
            HTML.div(["class": "wc-scenario__choices", "role": "group", "aria-label": "Scenario"]) {
                for (index, scenario) in scenarios.enumerated() {
                    HTML.el(.button, [
                        "type": "button",
                        "aria-pressed": index == 0 ? "true" : "false",
                        "data-scenario": scenario.id,
                        "data-parts": scenario.parts.keys.sorted().map { "\($0):\(scenario.parts[$0]!.rawValue)" }.joined(separator: " "),
                    ]) { HTML.text(scenario.label) }
                }
            }
            HTML.div(["class": "wc-scenario__view"]) { HTML.raw(canvas.svg) }
            for (index, scenario) in scenarios.enumerated() {
                HTML.div(HTML.attrs(["class": "wc-scenario__detail", "data-detail": scenario.id], .bool("hidden", index != 0))) {
                    HTML.el(.ol) {
                        for step in scenario.steps {
                            HTML.li { HTML.raw(step) }
                        }
                    }
                    if !scenario.facts.isEmpty {
                        HTML.el(.dl) {
                            for fact in scenario.facts {
                                HTML.div {
                                    HTML.el(.dt) { HTML.text(fact.label) }
                                    HTML.el(.dd) { HTML.raw(fact.value) }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    /// The figures' behaviour, once per page.
    public static func script() -> JSScript {
        JSSource("""
        (() => {
          for (const figure of document.querySelectorAll("[data-scenarios]")) {
            const buttons = [...figure.querySelectorAll("button[data-scenario]")];
            const show = (chosen) => {
              const states = new Map(chosen.dataset.parts.split(" ").filter(Boolean).map((pair) => pair.split(":")));
              for (const part of figure.querySelectorAll("[data-part]")) {
                part.setAttribute("data-state", states.get(part.getAttribute("data-part")) || "quiet");
              }
              for (const button of buttons) button.setAttribute("aria-pressed", String(button === chosen));
              for (const detail of figure.querySelectorAll("[data-detail]")) detail.hidden = detail.dataset.detail !== chosen.dataset.scenario;
            };
            for (const button of buttons) button.addEventListener("click", () => show(button));
            if (buttons.length) show(buttons[0]);
          }
        })();
        """)
        .as_inline_script()
    }

    static var rules: [CSSRule] {
        let r = PlanningStyle.rule
        let stale = "light-dark(#93590b, #e9b04f)"
        let down = "light-dark(#b42318, #f97066)"
        return [
            r(".wc-scenario", "margin: 22px 0; border: 1px solid var(--wc-color-border-subtle); border-radius: 12px; background: var(--wc-color-surface-raised); overflow: hidden; font-family: var(--wc-font-body, inherit)"),
            r(".wc-scenario__choices", "display: flex; flex-wrap: wrap; gap: 6px; padding: 12px 14px; border-bottom: 1px solid var(--wc-color-border-subtle)"),
            r(".wc-scenario__choices button", "padding: 5px 12px; border: 1px solid var(--wc-color-border-subtle); border-radius: 999px; background: none; color: var(--wc-color-text); font: inherit; font-size: .86rem; cursor: pointer"),
            r(".wc-scenario__choices button:hover", "border-color: var(--wc-color-text-muted)"),
            r(".wc-scenario__choices button[aria-pressed=true]", "border-color: var(--wc-color-text); background: var(--wc-color-text); color: var(--wc-color-surface)"),
            r(".wc-scenario__choices button:focus-visible", "outline: 3px solid var(--wc-color-focus); outline-offset: 2px"),
            r(".wc-scenario__view", "padding: 14px; overflow-x: auto"),
            r(".wc-scenario__view svg", "display: block; width: 100%; min-width: 680px; height: auto"),
            r(".wc-scenario__zone", "fill: var(--wc-color-surface-soft)"),
            r(".wc-scenario__zone-name", "fill: var(--wc-color-text-muted); font-size: 12px; font-weight: 600"),
            r(".wc-scenario__part rect", "fill: var(--wc-color-surface-raised); stroke: var(--wc-color-border); stroke-width: 1.3"),
            r(".wc-scenario__name", "fill: var(--wc-color-text); font-size: 13px; font-weight: 600"),
            r(".wc-scenario__line", "fill: var(--wc-color-text-muted); font-size: 11px"),
            r(".wc-scenario__note", "fill: var(--wc-color-text-muted); font-size: 10.5px"),
            r(".wc-scenario__connection", "fill: none; stroke: var(--wc-color-border); stroke-width: 1.6"),
            r(".wc-scenario__part[data-state=quiet]", "opacity: .5"),
            r(".wc-scenario__part[data-state=active] rect", "stroke: var(--wc-color-link); stroke-width: 2.2"),
            r(".wc-scenario__part[data-state=stale] rect", "stroke: \(stale); stroke-width: 2.2"),
            r(".wc-scenario__part[data-state=down] rect", "stroke: \(down); stroke-width: 1.8; stroke-dasharray: 5 4"),
            r(".wc-scenario__connection[data-state=active]", "stroke: var(--wc-color-link); stroke-width: 2.6"),
            r(".wc-scenario__connection[data-state=stale]", "stroke: \(stale); stroke-width: 2.2; stroke-dasharray: 6 4"),
            r(".wc-scenario__connection[data-state=down]", "stroke: \(down); stroke-width: 1.8; stroke-dasharray: 3 6"),
            r(".wc-scenario__detail", "display: grid; grid-template-columns: minmax(0, 1fr) 230px; gap: 24px; padding: 16px 20px 20px; border-top: 1px solid var(--wc-color-border-subtle); font-size: .95rem; line-height: 1.55"),
            r(".wc-scenario__detail[hidden]", "display: none"),
            r(".wc-scenario__detail ol", "margin: 0; padding-left: 1.4em"),
            r(".wc-scenario__detail li", "margin: 0 0 6px; padding: 0"),
            r(".wc-scenario__detail dl", "display: grid; gap: 10px; align-content: start; margin: 0"),
            r(".wc-scenario__detail dt", "color: var(--wc-color-text-muted); font-size: .8rem"),
            r(".wc-scenario__detail dd", "margin: 0"),
        ]
    }

    static var media: [CSSRule] {
        [PlanningStyle.rule(".wc-scenario__detail", "grid-template-columns: 1fr")]
    }
}
