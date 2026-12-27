import Constructors
import CSS
import HTML
import JS

// The whole graph on a page of its own: which kinds to show, and one page
// with only what it is tied to.

public extension DocsCompendium {
    /// Every page that has a tie, drawn with its ties. `hidden` are the
    /// kinds left out at first (a site's many sources, say). The choice of
    /// kinds and the focus (`?focus=<id>`) are a script's; without it the
    /// drawing is complete. A `<main id="content">` for the docs app's shell.
    func graphPage(
        title: String,
        lead: String,
        hidden: [RecordKind] = [],
        _ presentation: Presentation = .init()
    ) -> ReusableComponentNodes {
        let copy = presentation.copy
        let words = copy.home
        let graph = connected
        let figure = graph.flatMap { GraphFigure.figure($0, kinds: kinds, label: copy.howRecordsRelate, copy: copy, explorable: true) }
        var lanes: [RecordKind] = []
        if let graph {
            let present = graph.nodes.map { $0.value.lane(copy) }
            lanes = kinds.filter(present.contains)
            for lane in present where !lanes.contains(lane) { lanes.append(lane) }
        }
        return .body(
            [
                HTML.main(["id": "content", "class": "wc-docs-latest wc-docs-graph-page"]) {
                    HTML.h1 { HTML.text(title) }
                    HTML.p(["class": "wc-docs-latest__lead"]) { HTML.text(lead) }
                    if let graph, let figure {
                        HTML.div(HTML.attrs(["class": "wc-feed__filters wc-docs-graph-tools", "data-graph-tools": "", "data-shown": words.shown], .bool("hidden", true))) {
                            HTML.div(["class": "wc-feed__row", "role": "group", "aria-label": words.show, "data-graph-kinds": ""]) {
                                HTML.span(["class": "wc-feed__facet", "aria-hidden": "true"]) { HTML.text(words.show) }
                                for lane in lanes {
                                    HTML.el(.button, ["type": "button", "class": "wc-feed__chip", "data-graph-kind": lane.id, "aria-pressed": hidden.contains(lane) ? "false" : "true"]) {
                                        HTML.text("\(lane.label) \(graph.nodes.filter { $0.value.lane(copy) == lane }.count)")
                                    }
                                }
                            }
                            HTML.div(["class": "wc-feed__row"]) {
                                HTML.label(["class": "wc-docs-graph-tools__focus"]) {
                                    HTML.span(["class": "wc-feed__facet"]) { HTML.text(words.focus) }
                                    HTML.el(.select, ["data-graph-focus": ""]) {
                                        HTML.el(.option, ["value": ""]) { HTML.text(words.everything) }
                                        for lane in lanes {
                                            HTML.el(.optgroup, ["label": lane.label]) {
                                                for node in graph.nodes where node.value.lane(copy) == lane {
                                                    HTML.el(.option, ["value": node.id]) { HTML.text(node.value.title) }
                                                }
                                            }
                                        }
                                    }
                                }
                                HTML.a("#", HTML.attrs(["data-graph-open": ""], .bool("hidden", true))) { HTML.text(words.openPage + " →") }
                                HTML.span(["class": "wc-docs-note", "data-graph-count": "", "aria-live": "polite"]) {}
                            }
                        }
                        figure
                        HTML.p(["class": "wc-docs-note"]) { HTML.text(words.graphUse) }
                    }
                }
            ],
            stylesheets: [Self.stylesheet()],
            scripts: [GraphFigure.script]
        )
    }
}

extension DocsCompendium.GraphFigure {
    static var script: JSScript {
        JSSource(source).as_inline_script()
    }

    /// Lays out what is shown as the build does (a column per kind, the
    /// shorter ones centred), so leaving a kind out closes its column.
    static let source = #"""
(() => {
"use strict";
const tools = document.querySelector("[data-graph-tools]");
const svg = document.querySelector("[data-graph-layout]");
if (!tools || !svg) return;
const [nodeWidth, nodeHeight, columnGap, rowGap, margin, header] = svg.dataset.graphLayout.split(" ").map(Number);
const nodes = [...svg.querySelectorAll("[data-node]")].map(el => ({
  el, id: el.dataset.node, lane: el.dataset.lane, x: Number(el.dataset.x), y: Number(el.dataset.y),
}));
const edges = [...svg.querySelectorAll("[data-from]")].map(el => ({ el, from: el.dataset.from, to: el.dataset.to }));
const labels = [...svg.querySelectorAll("[data-lane-label]")];
const byId = new Map(nodes.map(node => [node.id, node]));
const chips = [...tools.querySelectorAll("[data-graph-kind]")];
const kinds = tools.querySelector("[data-graph-kinds]");
const select = tools.querySelector("[data-graph-focus]");
const open = tools.querySelector("[data-graph-open]");
const count = tools.querySelector("[data-graph-count]");
const shownKinds = new Set(chips.filter(chip => chip.getAttribute("aria-pressed") === "true").map(chip => chip.dataset.graphKind));
let focus = new URLSearchParams(location.search).get("focus") || "";
if (!byId.has(focus)) focus = "";

const tied = id => {
  const ids = new Set([id]);
  for (const edge of edges) {
    if (edge.from === id) ids.add(edge.to);
    if (edge.to === id) ids.add(edge.from);
  }
  return ids;
};

const draw = () => {
  const near = focus ? tied(focus) : null;
  const shown = nodes.filter(node => near ? near.has(node.id) : shownKinds.has(node.lane));
  const visible = new Set(shown.map(node => node.id));
  const lanes = labels.map(label => label.dataset.laneLabel).filter(lane => shown.some(node => node.lane === lane));
  const columns = lanes.map(lane => shown.filter(node => node.lane === lane));
  const tallest = Math.max(1, ...columns.map(column => column.length));
  const step = nodeHeight + rowGap;
  const at = new Map();
  columns.forEach((column, lane) => column.forEach((node, row) => at.set(node.id, {
    lane, row,
    x: margin + lane * (nodeWidth + columnGap),
    y: margin + header + (tallest - column.length) * step / 2 + row * step,
  })));
  for (const node of nodes) {
    const place = at.get(node.id);
    node.el.style.display = place ? "" : "none";
    if (place) node.el.setAttribute("transform", `translate(${place.x - node.x} ${place.y - node.y})`);
    node.el.classList.toggle("wc-docs-graph__node--current", node.id === focus);
  }
  for (const label of labels) {
    const lane = lanes.indexOf(label.dataset.laneLabel);
    label.style.display = lane < 0 ? "none" : "";
    if (lane >= 0) label.setAttribute("x", margin + lane * (nodeWidth + columnGap));
  }
  for (const edge of edges) {
    const a = at.get(edge.from), b = at.get(edge.to);
    edge.el.style.display = a && b ? "" : "none";
    if (!a || !b) continue;
    const y1 = a.y + nodeHeight / 2, y2 = b.y + nodeHeight / 2;
    if (a.lane === b.lane) {
      const x = a.x + nodeWidth, bend = 34 + 6 * Math.abs(a.row - b.row);
      edge.el.setAttribute("d", `M${x} ${y1} C${x + bend} ${y1} ${x + bend} ${y2} ${x + 2} ${y2}`);
    } else {
      const right = a.lane < b.lane;
      const x1 = right ? a.x + nodeWidth : a.x, x2 = right ? b.x - 2 : b.x + nodeWidth + 2, middle = (x1 + x2) / 2;
      edge.el.setAttribute("d", `M${x1} ${y1} C${middle} ${y1} ${middle} ${y2} ${x2} ${y2}`);
    }
    edge.el.classList.toggle("wc-docs-graph__edge--far", Boolean(focus) && edge.from !== focus && edge.to !== focus);
  }
  // room on the right for ties within the last column
  const width = margin * 2 + Math.max(1, lanes.length) * nodeWidth + Math.max(0, lanes.length - 1) * columnGap + columnGap;
  const height = margin * 2 + header + tallest * step - rowGap;
  svg.setAttribute("viewBox", `0 0 ${width} ${height}`);
  svg.setAttribute("width", width);
  svg.setAttribute("height", height);

  for (const chip of chips) chip.setAttribute("aria-pressed", String(shownKinds.has(chip.dataset.graphKind)));
  kinds.hidden = Boolean(focus);
  select.value = focus;
  open.hidden = !focus;
  if (focus) open.setAttribute("href", byId.get(focus).el.getAttribute("href"));
  count.textContent = tools.dataset.shown.replace("{n}", shown.length).replace("{total}", nodes.length);
};

const point = id => {
  svg.classList.toggle("wc-docs-graph__svg--pointing", Boolean(id));
  const near = id ? tied(id) : null;
  for (const node of nodes) node.el.classList.toggle("wc-docs-graph__node--near", Boolean(near && near.has(node.id)));
  for (const edge of edges) edge.el.classList.toggle("wc-docs-graph__edge--near", Boolean(id) && (edge.from === id || edge.to === id));
};
for (const node of nodes) {
  node.el.addEventListener("pointerenter", () => point(node.id));
  node.el.addEventListener("pointerleave", () => point(""));
  node.el.addEventListener("focus", () => point(node.id));
  node.el.addEventListener("blur", () => point(""));
}
for (const chip of chips) {
  chip.addEventListener("click", () => {
    const kind = chip.dataset.graphKind;
    if (shownKinds.has(kind)) shownKinds.delete(kind); else shownKinds.add(kind);
    draw();
  });
}
select.addEventListener("change", () => {
  focus = select.value;
  draw();
  const query = new URLSearchParams(location.search);
  if (focus) query.set("focus", focus); else query.delete("focus");
  const text = query.toString();
  history.replaceState(history.state, "", location.pathname + (text ? "?" + text : "") + location.hash);
});
tools.hidden = false;
draw();
})();
"""#
}
