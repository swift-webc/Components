import CSS
import JS

public extension DocsCompendium {
    private static func rule(
        _ selector: String,
        _ declarations: [(String, String)]
    ) -> CSSRule {
        CSS.rule(selector, declarations.map { CSS.decl($0.0, "\($0.1)") })
    }

    /// The compendium's parts: tags, page lists, a record's and an
    /// article's meta, the graph, the feed and its filters. The accent is
    /// `--wc-docs-accent`; unset, the theme's link colour.
    static func stylesheet() -> CSSStyleSheet {
        let muted = "var(--wc-color-text-muted)"
        let border = "var(--wc-color-border-subtle)"
        let accent = "var(--wc-docs-accent, var(--wc-color-link))"
        return CSSStyleSheet(rules: [
            Self.rule(".wc-docs-feed a, .wc-docs-latest a", [
                ("color", "var(--wc-color-link)"),
                ("text-decoration-thickness", "1px"),
                ("text-underline-offset", ".18em"),
                ("text-decoration-color", "color-mix(in oklab, var(--wc-color-link) 45%, transparent)"),
            ]),
            Self.rule(".wc-docs-feed a:visited, .wc-docs-latest a:visited", [("color", "var(--wc-color-link)")]),
            Self.rule(".wc-docs-feed a:hover, .wc-docs-latest a:hover", [("text-decoration-color", "currentColor")]),

            // tags and claims
            Self.rule(".wc-docs-tag", [
                ("display", "inline-block"),
                ("padding", "1px 8px"),
                ("border", "1px solid \(border)"),
                ("border-radius", "var(--wc-radius-pill, 999px)"),
                ("font-size", ".72rem"),
                ("font-weight", "600"),
                ("letter-spacing", ".04em"),
                ("text-transform", "uppercase"),
                ("line-height", "1.5"),
                ("color", muted),
                ("white-space", "nowrap"),
            ]),
            Self.rule(".wc-docs-tag--primary, .wc-docs-tag--article", [("color", "\(accent)"), ("border-color", "color-mix(in oklab, \(accent) 50%, transparent)")]),
            Self.rule(".wc-docs-tag--inferred, .wc-docs-tag--agent", [("color", "var(--wc-color-warning)"), ("border-color", "color-mix(in oklab, var(--wc-color-warning) 50%, transparent)")]),
            Self.rule("ul.wc-docs-claims, ul.wc-docs-links, ul.wc-docs-meta, .wc-docs-scroll-document__item-body ul.wc-docs-claims, .wc-docs-scroll-document__item-body ul.wc-docs-links, .wc-docs-scroll-document__item-body ul.wc-docs-meta", [("list-style", "none"), ("padding-left", "0")]),
            Self.rule("ul.wc-docs-claims li.wc-docs-claim", [("margin", "10px 0"), ("padding-left", "0")]),

            // page lists
            Self.rule("ul.wc-docs-links li", [
                ("margin", "0"),
                ("padding", "12px 0"),
                ("border-bottom", "1px solid \(border)"),
            ]),
            Self.rule(".wc-docs-links__title", [("display", "block"), ("font-weight", "600")]),
            Self.rule(".wc-docs-links__summary", [("display", "block"), ("margin-top", "3px"), ("font-size", ".93rem"), ("line-height", "1.5"), ("color", muted)]),

            // a record's or an article's meta
            Self.rule("ul.wc-docs-meta li", [("margin", "8px 0"), ("padding-left", "0")]),
            Self.rule(".wc-docs-meta__label", [("color", muted)]),
            Self.rule(".wc-docs-note", [("font-size", ".93rem"), ("color", muted)]),
            Self.rule(".wc-docs-stale", [
                ("margin", "14px 0"),
                ("padding", "12px 16px"),
                ("border", "1px solid color-mix(in oklab, var(--wc-color-warning) 45%, transparent)"),
                ("border-radius", "var(--wc-radius-m, 10px)"),
                ("font-size", ".93rem"),
                ("line-height", "1.5"),
            ]),

            // the record graph
            Self.rule(".wc-docs-graph", [("margin", "14px 0 18px"), ("overflow-x", "auto"), ("max-width", "none")]),
            Self.rule(".wc-docs-graph__svg", [("display", "block"), ("max-width", "none"), ("font-family", "var(--wc-font-body, inherit)")]),
            Self.rule(".wc-docs-graph__box", [("fill", "var(--wc-color-surface)"), ("stroke", "\(border)"), ("stroke-width", "1")]),
            Self.rule(".wc-docs-graph__label", [("fill", "var(--wc-color-text)"), ("font-size", "13px")]),
            Self.rule(".wc-docs-graph__kind", [("fill", "\(muted)"), ("font-size", "11px"), ("letter-spacing", ".06em"), ("text-transform", "uppercase")]),
            Self.rule(".wc-docs-graph__edge", [("fill", "none"), ("stroke", "\(accent)"), ("stroke-width", "1.4"), ("opacity", ".8")]),
            Self.rule(".wc-docs-graph__edge--far", [("stroke", "\(muted)"), ("opacity", ".35")]),
            Self.rule(".wc-docs-graph__edge:hover", [("stroke-width", "2.6"), ("opacity", "1")]),
            Self.rule(".wc-docs-graph__arrow", [("fill", "\(accent)")]),
            Self.rule("a.wc-docs-graph__node:hover .wc-docs-graph__box, a.wc-docs-graph__node:focus-visible .wc-docs-graph__box", [("stroke", "\(accent)"), ("stroke-width", "1.6")]),
            Self.rule(".wc-docs-graph__node--current .wc-docs-graph__box", [("fill", "color-mix(in oklab, \(accent) 16%, var(--wc-color-surface))"), ("stroke", "\(accent)"), ("stroke-width", "1.6")]),
            Self.rule(".wc-docs-graph__node--current .wc-docs-graph__label", [("font-weight", "650")]),

            // the feed
            Self.rule(".wc-docs-latest", [("margin", "0 auto"), ("padding", "32px 24px 64px"), ("max-width", "860px")]),
            Self.rule(".wc-docs-latest h1", [("margin", "0 0 6px"), ("font-size", "2rem"), ("letter-spacing", "-.02em")]),
            Self.rule(".wc-docs-latest__lead", [("margin", "0 0 22px"), ("color", muted)]),
            Self.rule(".wc-docs-feed-head", [("display", "flex"), ("align-items", "baseline"), ("justify-content", "space-between"), ("gap", "16px"), ("margin", "34px 0 4px")]),
            Self.rule(".wc-docs-feed-head h2", [("margin", "0"), ("font-size", "1.15rem")]),
Self.rule(".wc-docs-feed", [("list-style", "none"), ("margin", "0"), ("padding", "0")]),
            // a post: the author's mark, then who and when, their words, the page as a card
            Self.rule(".wc-docs-post", [
                ("display", "grid"),
                ("grid-template-columns", "2.5rem minmax(0, 1fr)"),
                ("gap", "0 14px"),
                ("padding", "18px 0"),
                ("border-bottom", "1px solid \(border)"),
            ]),
            Self.rule(".wc-docs-post[hidden]", [("display", "none")]),
            Self.rule(".wc-docs-post__mark", [
                ("display", "grid"),
                ("place-items", "center"),
                ("width", "2.5rem"),
                ("height", "2.5rem"),
                ("border-radius", "50%"),
                ("background", "color-mix(in oklab, \(accent) 18%, var(--wc-color-surface))"),
                ("color", "var(--wc-color-text)"),
                ("font-size", ".8rem"),
                ("font-weight", "650"),
                ("letter-spacing", ".02em"),
            ]),
            Self.rule(".wc-docs-post__main", [("min-width", "0")]),
            Self.rule(".wc-docs-post__head", [
                ("display", "flex"),
                ("flex-wrap", "wrap"),
                ("align-items", "baseline"),
                ("gap", "2px 8px"),
                ("margin", "0"),
                ("font-size", ".9rem"),
                ("line-height", "1.4"),
                ("color", muted),
            ]),
            Self.rule(".wc-docs-post__name", [("color", "var(--wc-color-text)"), ("font-weight", "650")]),
            Self.rule(".wc-docs-post__date::before", [("content", "\"· \"")]),
            Self.rule(".wc-docs-post__date", [("font-variant-numeric", "tabular-nums")]),
            Self.rule(".wc-docs-feed a.wc-docs-post__release, .wc-docs-latest a.wc-docs-post__release", [("color", muted), ("text-decoration", "none")]),
            Self.rule(".wc-docs-post__words", [("margin", "6px 0 0"), ("font-size", "1rem"), ("line-height", "1.5"), ("color", "var(--wc-color-text)"), ("max-width", "68ch")]),
            Self.rule(".wc-docs-feed a.wc-docs-post__card, .wc-docs-latest a.wc-docs-post__card", [
                ("display", "grid"),
                ("justify-items", "start"),
                ("gap", "5px"),
                ("margin-top", "10px"),
                ("padding", "12px 14px"),
                ("border", "1px solid \(border)"),
                ("border-radius", "var(--wc-radius-m, 10px)"),
                ("background", "var(--wc-color-surface)"),
                ("color", "var(--wc-color-text)"),
                ("text-decoration", "none"),
                ("max-width", "68ch"),
            ]),
            Self.rule(".wc-docs-feed a.wc-docs-post__card:hover, .wc-docs-latest a.wc-docs-post__card:hover", [("border-color", accent)]),
            Self.rule(".wc-docs-post__title", [("font-weight", "600"), ("line-height", "1.35")]),
            Self.rule(".wc-docs-post__detail", [("font-size", ".9rem"), ("line-height", "1.45"), ("color", muted)]),
            Self.rule(".wc-docs-filters", [("display", "grid"), ("gap", "10px"), ("margin", "0 0 10px")]),
            Self.rule(".wc-docs-filters__search", [
                ("width", "100%"),
                ("box-sizing", "border-box"),
                ("padding", "10px 14px"),
                ("border", "1px solid \(border)"),
                ("border-radius", "var(--wc-radius-m, 10px)"),
                ("background", "var(--wc-color-surface)"),
                ("color", "var(--wc-color-text)"),
                ("font", "inherit"),
            ]),
            Self.rule(".wc-docs-filters__row", [("display", "flex"), ("flex-wrap", "wrap"), ("align-items", "center"), ("gap", "6px")]),
            Self.rule(".wc-docs-filters__name", [("min-width", "4.6rem"), ("font-size", ".78rem"), ("letter-spacing", ".06em"), ("text-transform", "uppercase"), ("color", muted)]),
            Self.rule(".wc-docs-chip", [
                ("padding", "3px 11px"),
                ("border", "1px solid \(border)"),
                ("border-radius", "var(--wc-radius-pill, 999px)"),
                ("background", "transparent"),
                ("color", "var(--wc-color-text)"),
                ("font", "inherit"),
                ("font-size", ".86rem"),
                ("cursor", "pointer"),
            ]),
            Self.rule(".wc-docs-chip[aria-pressed=\"true\"]", [("border-color", "\(accent)"), ("color", "\(accent)")]),
            Self.rule(".wc-docs-feed-count", [("margin", "10px 0 0"), ("font-size", ".86rem"), ("color", muted)]),
        ], media: [
            CSS.media("(max-width: 640px)", [
                Self.rule(".wc-docs-post", [("grid-template-columns", "2rem minmax(0, 1fr)"), ("gap", "0 10px")]),
                Self.rule(".wc-docs-post__mark", [("width", "2rem"), ("height", "2rem"), ("font-size", ".7rem")]),
            ]),
        ])
    }

    /// The feed's filters: text, one value per facet, and the address
    /// (`?record=`, `?subject=`, `?kind=`, `?provenance=`), so a record
    /// can link to the articles on it.
    static var feedScript: JSScript {
        JSSource(#"""
(() => {
"use strict";
const root = document.querySelector("[data-feed-filters]");
if (!root) return;
const entries = [...document.querySelectorAll("[data-feed] > li")];
const search = root.querySelector("input");
const count = document.querySelector("[data-feed-count]");
const state = { kind: "", subject: "", provenance: "", record: "" };
const query = new URLSearchParams(location.search);
for (const key of Object.keys(state)) state[key] = query.get(key) || "";

function apply() {
  const words = search.value.trim().toLowerCase().split(/\s+/).filter(Boolean);
  let shown = 0;
  for (const entry of entries) {
    const data = entry.dataset;
    const ok = (!state.kind || data.kind === state.kind)
      && (!state.provenance || data.provenance === state.provenance)
      && (!state.subject || data.subjects.split(" ").includes(state.subject))
      && (!state.record || data.records.split(" ").includes(state.record))
      && words.every(word => entry.textContent.toLowerCase().includes(word));
    entry.hidden = !ok;
    if (ok) shown += 1;
  }
  for (const chip of root.querySelectorAll("[data-facet]")) {
    chip.setAttribute("aria-pressed", String(state[chip.dataset.facet] === chip.dataset.value));
  }
  const record = root.querySelector("[data-record-filter]");
  if (record) {
    record.hidden = !state.record;
    if (state.record) {
      const named = document.querySelector(`[data-record-name="${CSS.escape(state.record)}"]`);
      record.querySelector("[data-record-label]").textContent = named ? named.dataset.label : state.record;
    }
  }
  if (count) count.textContent = (shown === entries.length ? root.dataset.count : root.dataset.countOf).replace("{n}", shown).replace("{total}", entries.length);
  const next = new URLSearchParams();
  for (const [key, value] of Object.entries(state)) if (value) next.set(key, value);
  history.replaceState(null, "", next.size ? `?${next}` : location.pathname);
}

root.addEventListener("click", event => {
  const chip = event.target.closest("[data-facet]");
  if (chip) {
    const facet = chip.dataset.facet;
    state[facet] = state[facet] === chip.dataset.value ? "" : chip.dataset.value;
    apply();
    return;
  }
  if (event.target.closest("[data-record-clear]")) {
    state.record = "";
    apply();
  }
});
search.addEventListener("input", apply);
apply();
})();
"""#).as_inline_script()
    }
}
