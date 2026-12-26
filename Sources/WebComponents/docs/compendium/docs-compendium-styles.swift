import CSS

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
        let feed = PostFeed.css()
        return CSSStyleSheet(rules: [
            Self.rule(".wc-docs-latest a", [
                ("color", "var(--wc-color-link)"),
                ("text-decoration-thickness", "1px"),
                ("text-underline-offset", ".18em"),
                ("text-decoration-color", "color-mix(in oklab, var(--wc-color-link) 45%, transparent)"),
            ]),
            Self.rule(".wc-docs-latest :where(a:visited)", [("color", "var(--wc-color-link)")]),
            Self.rule(".wc-docs-latest a:hover", [("text-decoration-color", "currentColor")]),

            // who made it, with the explanation behind a question mark
            Self.rule(".wc-docs-made", [("display", "flex"), ("flex-wrap", "wrap"), ("align-items", "baseline"), ("gap", "4px 10px"), ("margin", "0 0 12px"), ("color", muted), ("font-size", ".92rem")]),
            Self.rule(".wc-docs-made__how", [("display", "contents")]),
            Self.rule(".wc-docs-made__how > summary", [
                ("display", "inline-grid"), ("place-items", "center"), ("width", "1.5em"), ("height", "1.5em"),
                ("border", "1px solid \(border)"), ("border-radius", "50%"), ("color", accent),
                ("font-size", ".8rem"), ("font-weight", "650"), ("cursor", "pointer"), ("list-style", "none"),
            ]),
            Self.rule(".wc-docs-made__how > summary::-webkit-details-marker", [("display", "none")]),
            Self.rule(".wc-docs-made__how[open] > summary", [("background", "color-mix(in oklab, \(accent) 14%, transparent)")]),
            Self.rule(".wc-docs-made__how > p", [
                ("flex-basis", "100%"), ("margin", "2px 0 0"), ("padding", "8px 12px"),
                ("border-left", "2px solid \(accent)"), ("color", "var(--wc-color-text)"), ("line-height", "1.55"),
            ]),

            // where a record stands
            Self.rule(".wc-docs-standing", [("display", "flex"), ("flex-wrap", "wrap"), ("align-items", "center"), ("gap", "4px 14px"), ("margin", "0"), ("color", muted), ("font-size", ".92rem")]),
            Self.rule(".wc-docs-tag--proposed, .wc-docs-tag--living", [("color", "\(accent)"), ("border-color", "color-mix(in oklab, \(accent) 50%, transparent)")]),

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
            Self.rule(".wc-docs-tag--draft", [("border-style", "dashed")]),
            Self.rule(".wc-docs-tag--question-open", [("border-color", "var(--wc-docs-accent, currentColor)"), ("color", "var(--wc-docs-accent, inherit)")]),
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
            // scrolls inside itself: its drawing never widens the page (containment keeps its width out of a grid or flex parent's sizing)
            Self.rule(".wc-docs-graph", [("margin", "14px 0 18px"), ("overflow-x", "auto"), ("max-width", "100%"), ("min-width", "0"), ("contain", "inline-size")]),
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
            // the posts and their filters are PostFeed's, in this accent
            Self.rule(".wc-feed, .wc-feed__filters", [("--wc-feed-accent", accent)]),
        ] + feed.rules, media: feed.media)
    }
}
