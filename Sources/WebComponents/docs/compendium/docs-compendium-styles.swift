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
        // the accent as small text: deep enough to read on either scheme
        let accentText = "color-mix(in oklab, \(accent) 55%, var(--wc-color-text))"
        let feed = PostFeed.css()
        let facts = HoverFacts.stylesheet()
        return CSSStyleSheet(rules: facts.rules + [
            Self.rule(".wc-docs-latest a", [
                ("color", "var(--wc-color-link)"),
                ("text-decoration-thickness", "1px"),
                ("text-underline-offset", ".18em"),
                ("text-decoration-color", "color-mix(in oklab, var(--wc-color-link) 45%, transparent)"),
            ]),
            Self.rule(".wc-docs-latest :where(a:visited)", [("color", "var(--wc-color-link)")]),
            Self.rule(".wc-docs-latest a:hover", [("text-decoration-color", "currentColor")]),

            // who made it, under the title; the card opens under the
            // question mark, or under the line where there is no room beside it,
            // and bridges the gap so the pointer can reach it
            Self.rule(".wc-docs-byline", [("position", "relative"), ("display", "flex"), ("flex-wrap", "wrap"), ("align-items", "center"), ("gap", "6px 10px"), ("color", muted), ("font-size", ".95rem"), ("line-height", "1.5")]),
            Self.rule(".wc-docs-standing + .wc-docs-byline", [("margin-top", "10px")]),
            Self.rule(".wc-docs-byline__portrait", [("width", "32px"), ("height", "32px"), ("border-radius", "50%"), ("object-fit", "cover")]),
            Self.rule(".wc-docs-byline__who", [("flex", "0 1 auto"), ("min-width", "0")]),
            Self.rule(".wc-docs-byline__who a", [("color", "var(--wc-color-text)"), ("font-weight", "600"), ("text-decoration-line", "underline"), ("text-decoration-thickness", "1px"), ("text-underline-offset", ".18em"), ("text-decoration-color", border)]),
            Self.rule(".wc-docs-byline__who a:hover", [("text-decoration-color", "currentColor")]),
            Self.rule(".wc-docs-byline__rendering", [("flex-basis", "100%"), ("margin", "0"), ("color", "var(--wc-color-text)")]),
            Self.rule(".wc-docs-byline__ask", [("position", "absolute"), ("width", "1px"), ("height", "1px"), ("overflow", "hidden"), ("clip-path", "inset(50%)"), ("white-space", "nowrap")]),
            Self.rule(".wc-docs-byline .wc-hover-facts", [("position", "static")]),
            Self.rule(".wc-docs-byline .wc-hover-facts__trigger", [
                ("display", "inline-grid"), ("place-items", "center"), ("width", "24px"), ("height", "24px"),
                ("border", "1px solid \(border)"), ("border-radius", "50%"), ("color", accentText),
                ("font-size", ".82rem"), ("font-weight", "650"), ("line-height", "1"),
            ]),
            Self.rule(".wc-docs-byline .wc-hover-facts:hover .wc-hover-facts__trigger, .wc-docs-byline .wc-hover-facts:focus-within .wc-hover-facts__trigger", [("background", "color-mix(in oklab, \(accent) 14%, transparent)")]),
            Self.rule(".wc-docs-byline .wc-hover-facts__card", [("bottom", "auto"), ("top", "calc(100% + 8px)"), ("max-width", "min(420px, 100%)"), ("transform-origin", "18px 0")]),
            Self.rule(".wc-docs-byline .wc-hover-facts__card::after", [
                ("left", "0"), ("top", "auto"), ("bottom", "100%"), ("width", "100%"), ("height", "10px"),
                ("border", "0"), ("background", "none"), ("transform", "none"),
            ]),

            // the page that explains the labels: one text column
            Self.rule(".wc-docs-authorship section", [("margin", "0 0 40px"), ("max-width", "70ch")]),
            Self.rule(".wc-docs-authorship h2", [("margin", "0 0 8px"), ("font-size", "1.35rem"), ("scroll-margin-top", "calc(var(--wc-docs-sticky-offset, 112px) + 24px)")]),
            Self.rule(".wc-docs-authorship p", [("margin", "0 0 12px"), ("line-height", "1.6")]),
            Self.rule(".wc-docs-authorship dl", [("margin", "16px 0 0")]),
            Self.rule(".wc-docs-authorship dt", [("margin", "18px 0 2px"), ("font-weight", "650"), ("scroll-margin-top", "calc(var(--wc-docs-sticky-offset, 112px) + 24px)")]),
            Self.rule(".wc-docs-authorship dt:target", [("color", accentText)]),
            Self.rule(".wc-docs-authorship dd", [("margin", "0"), ("line-height", "1.6")]),
            Self.rule(".wc-docs-authorship dd p", [("margin", "4px 0 0"), ("color", muted), ("font-size", ".92rem")]),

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
            Self.rule(".wc-docs-note", [("font-size", ".93rem"), ("color", muted)]),
            Self.rule(".wc-docs-stale", [
                ("margin", "14px 0"),
                ("padding", "12px 16px"),
                ("border", "1px solid color-mix(in oklab, var(--wc-color-warning) 45%, transparent)"),
                ("border-radius", "var(--wc-radius-m, 10px)"),
                ("font-size", ".93rem"),
                ("line-height", "1.5"),
            ]),

            // an article's updates: a line over each, below the article
            Self.rule(".wc-docs-scroll-document__item[id^=\"update-\"]", [("border-top", "1px solid var(--wc-color-border, color-mix(in oklab, currentColor 18%, transparent))"), ("padding-top", "18px")]),

            // an inquiry: the answer once it is closed
            Self.rule(".wc-docs-answer", [
                ("margin", "0 0 20px"), ("padding", "18px 22px"),
                ("border", "1px solid color-mix(in oklab, \(accent) 45%, transparent)"), ("border-left", "4px solid \(accent)"),
                ("border-radius", "var(--wc-radius-m, 10px)"), ("background", "color-mix(in oklab, \(accent) 8%, transparent)"),
            ]),
            Self.rule(".wc-docs-answer--dropped, .wc-docs-answer--split", [("border-color", border), ("background", "transparent")]),
            Self.rule(".wc-docs-answer p", [("margin", "0")]),
            Self.rule(".wc-docs-answer__label", [("font-size", ".78rem"), ("font-weight", "650"), ("color", "var(--wc-color-text)")]),
            Self.rule(".wc-docs-answer .wc-docs-answer__text", [("margin", "6px 0 12px"), ("font-size", "1.08rem"), ("line-height", "1.55"), ("color", "var(--wc-color-text)")]),
            Self.rule(".wc-docs-answer__foot", [("display", "flex"), ("flex-wrap", "wrap"), ("justify-content", "space-between"), ("gap", "4px 18px"), ("font-size", ".9rem"), ("color", muted)]),
            Self.rule(".wc-docs-answer__foot a", [("color", "var(--wc-color-link)")]),

            // a claim's verdict; undecided ones stay quiet
            Self.rule(".wc-docs-answer--undetermined, .wc-docs-answer--contested", [("border-color", border), ("background", "transparent")]),
            Self.rule(".wc-docs-answer--contested", [("border-left-color", "var(--wc-color-warning)")]),
            Self.rule(".wc-docs-answer .wc-docs-answer__verdict", [("margin", "2px 0 0"), ("font-size", "1.35rem"), ("font-weight", "650"), ("line-height", "1.3"), ("color", "var(--wc-color-text)")]),
            Self.rule(".wc-docs-answer .wc-docs-answer__outdated", [("margin", "0 0 12px"), ("color", "var(--wc-color-warning)"), ("font-size", ".93rem")]),
            Self.rule(".wc-docs-answer > :last-child", [("margin-bottom", "0")]),

            // for and against, side by side where there is room; the rest under them
            Self.rule(".wc-docs-evidence", [("display", "grid"), ("grid-template-columns", "repeat(auto-fit, minmax(min(100%, 280px), 1fr))"), ("gap", "28px 32px"), ("margin", "16px 0 8px")]),
            Self.rule(".wc-docs-evidence__side", [("min-width", "0"), ("border-top", "3px solid \(border)"), ("padding-top", "10px")]),
            Self.rule(".wc-docs-evidence__side--supports", [("border-top-color", accent)]),
            Self.rule(".wc-docs-evidence__side--contradicts", [("border-top-color", "var(--wc-color-warning)")]),
            Self.rule(".wc-docs-evidence__side--qualifies, .wc-docs-evidence__side--context", [("grid-column", "1 / -1"), ("border-top-width", "1px")]),
            Self.rule(".wc-docs-evidence .wc-docs-evidence__heading", [("margin", "0 0 4px"), ("font-weight", "650"), ("color", "var(--wc-color-text)")]),
            Self.rule(".wc-docs-evidence__piece", [("padding", "12px 0")]),
            Self.rule(".wc-docs-evidence__piece + .wc-docs-evidence__piece", [("border-top", "1px solid \(border)")]),
            Self.rule(".wc-docs-evidence__piece > a", [("font-weight", "600"), ("color", "var(--wc-color-link)")]),
            Self.rule(".wc-docs-evidence .wc-docs-evidence__works", [("display", "flex"), ("flex-wrap", "wrap"), ("gap", "2px 12px"), ("font-size", ".88rem"), ("color", muted)]),
            // among other links, a link with a card has one underline too
            Self.rule(":is(.wc-docs-meta, .wc-docs-evidence__works, .wc-docs-register__cited) .wc-hover-preview__link::after", [("display", "none")]),
            Self.rule(".wc-docs-evidence__piece > p", [("margin", "4px 0 8px"), ("font-size", ".95rem"), ("line-height", "1.55")]),
            Self.rule(".wc-docs-chip--bearing-supports", [("color", accentText), ("border-color", "color-mix(in oklab, \(accent) 50%, transparent)")]),
            Self.rule(".wc-docs-chip--bearing-contradicts", [("color", "var(--wc-color-warning)"), ("border-color", "color-mix(in oklab, var(--wc-color-warning) 50%, transparent)")]),

            // a study: its phases as one line of steps, wrapping where narrow
            Self.rule(".wc-docs-study", [("margin", "0 0 20px")]),
            Self.rule("ol.wc-docs-study__phases", [("display", "flex"), ("flex-wrap", "wrap"), ("gap", "10px 6px"), ("margin", "0"), ("padding", "0"), ("list-style", "none")]),
            Self.rule(".wc-docs-study__phase", [("flex", "1 1 84px"), ("margin", "0"), ("padding", "8px 0 0"), ("border-top", "3px solid \(border)"), ("font-size", ".85rem"), ("line-height", "1.35"), ("color", muted)]),
            Self.rule(".wc-docs-study__phase--done", [("border-top-color", accent)]),
            Self.rule(".wc-docs-study__phase--current", [("border-top-color", accent), ("font-weight", "650"), ("color", "var(--wc-color-text)")]),
            Self.rule(".wc-docs-study__phase--stopped", [("border-top-color", "var(--wc-color-warning)"), ("font-weight", "650"), ("color", "var(--wc-color-text)")]),
            Self.rule(".wc-docs-study .wc-docs-study__note", [("margin", "12px 0 0"), ("color", "var(--wc-color-text)")]),
            Self.rule(".wc-docs-scroll-document__item-body .wc-docs-study__heading", [("margin", "18px 0 4px")]),
            Self.rule(".wc-docs-scroll-document__item-body .wc-docs-study__heading + *", [("margin-top", "0")]),

            // its profile, a row per fact
            Self.rule(".wc-docs-profile", [("margin", "0"), ("border-top", "1px solid \(border)"), ("font-size", ".93rem"), ("line-height", "1.5")]),
            Self.rule(".wc-docs-profile__row", [("display", "grid"), ("grid-template-columns", "minmax(92px, 9.5rem) minmax(0, 1fr)"), ("gap", "16px"), ("padding", "9px 0"), ("border-bottom", "1px solid \(border)")]),
            Self.rule(".wc-docs-profile dt", [("color", muted)]),
            Self.rule(".wc-docs-profile dd", [("display", "flex"), ("flex-wrap", "wrap"), ("align-items", "center"), ("gap", "4px 10px"), ("margin", "0"), ("color", "var(--wc-color-text)")]),
            Self.rule(".wc-docs-profile a", [("color", "var(--wc-color-link)")]),

            // chips: what kind, when, by whom, how it stands
            Self.rule(".wc-docs-chip", [
                ("display", "inline-flex"), ("align-items", "center"), ("gap", "6px"), ("padding", "2px 9px"),
                ("border", "1px solid \(border)"), ("border-radius", "var(--wc-radius-pill, 999px)"),
                ("font-size", ".8rem"), ("font-weight", "550"), ("line-height", "1.5"), ("color", muted),
            ]),
            Self.rule(".wc-docs-chip--kind, .wc-docs-chip--date", [("border-color", "transparent"), ("padding-inline", "0")]),
            Self.rule(".wc-docs-chip--kind", [("color", "var(--wc-color-text)"), ("font-weight", "650")]),
            Self.rule(".wc-docs-chip--date", [("font-variant-numeric", "tabular-nums")]),
            Self.rule(".wc-docs-chip--person", [("color", "var(--wc-color-text)"), ("background", "color-mix(in oklab, \(accent) 14%, transparent)"), ("border-color", "transparent")]),
            Self.rule(".wc-docs-chip--model", [("color", "var(--wc-color-text)")]),
            Self.rule(".wc-docs-chip__mark", [("font-size", ".7rem"), ("font-weight", "700"), ("color", "var(--wc-color-warning)")]),
            Self.rule(".wc-docs-chip--status-open, .wc-docs-chip--assessed, .wc-docs-chip--impact-high", [("color", accentText), ("border-color", "color-mix(in oklab, \(accent) 50%, transparent)")]),
            Self.rule(".wc-docs-chip--answer", [("color", "var(--wc-color-surface)"), ("background", accentText), ("border-color", "transparent")]),
            Self.rule(".wc-docs-chip--draft", [("border-style", "dashed")]),

            // the log: a line over each entry, its chips above its heading
            Self.rule(".wc-docs-scroll-document__item:has(> .wc-docs-scroll-document__item-notice > .wc-docs-entry)", [
                ("display", "flex"), ("flex-direction", "column"), ("margin-bottom", "0"), ("padding", "26px 0 30px"), ("border-top", "1px solid \(border)"),
            ]),
            // the section's own rule is the first one
            Self.rule(".wc-docs-scroll-document__section-header + .wc-docs-scroll-document__item:has(> .wc-docs-scroll-document__item-notice > .wc-docs-entry)", [("border-top", "0"), ("padding-top", "0")]),
            Self.rule(".wc-docs-scroll-document__item-notice:has(> .wc-docs-entry)", [("order", "-1"), ("margin", "0 0 12px")]),
            // a flex item's margins do not collapse: one gap under the heading
            Self.rule(".wc-docs-scroll-document__item:has(> .wc-docs-scroll-document__item-notice > .wc-docs-entry) > .wc-docs-scroll-document__item-header", [("margin", "0")]),
            Self.rule(".wc-docs-scroll-document__item-notice:has(> .wc-docs-entry) + .wc-docs-scroll-document__item-body", [("margin-top", "10px")]),
            Self.rule(".wc-docs-scroll-document__item-notice:has(> .wc-docs-entry) + .wc-docs-scroll-document__item-body > :first-child", [("margin-top", "0")]),
            Self.rule(".wc-docs-scroll-document__section--structural + :is(#log, #claims, #evidence, #reconciliation, #plan, #result)", [("margin-top", "52px")]),
            Self.rule(".wc-docs-entry", [("display", "flex"), ("flex-wrap", "wrap"), ("align-items", "center"), ("gap", "6px 12px")]),
            Self.rule(".wc-docs-entry__number", [("font-size", ".8rem"), ("font-variant-numeric", "tabular-nums"), ("color", muted), ("text-decoration", "none")]),
            Self.rule(".wc-docs-entry__number:hover", [("text-decoration", "underline")]),
            // where the answer's link lands
            Self.rule(".wc-docs-scroll-document__item:target .wc-docs-entry__number", [("color", accent), ("font-weight", "700")]),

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

            // the graph's own page: fits the width until that is too small to read
            Self.rule(".wc-docs-latest.wc-docs-graph-page", [("max-width", "1560px")]),
            Self.rule(".wc-docs-graph-page .wc-docs-graph__svg", [("max-width", "100%"), ("min-width", "980px"), ("height", "auto")]),
            Self.rule(".wc-docs-graph-page [hidden]", [("display", "none")]),
            Self.rule(".wc-docs-graph-tools__focus", [("display", "flex"), ("align-items", "center"), ("gap", "6px"), ("min-width", "0"), ("max-width", "100%")]),
            Self.rule(".wc-docs-graph-tools select", [("min-width", "0"), ("max-width", "26rem"), ("padding", "7px 10px"), ("border", "1px solid \(border)"), ("border-radius", "var(--wc-radius-m, 10px)"), ("background", "var(--wc-color-surface)"), ("color", "var(--wc-color-text)"), ("font", "inherit"), ("font-size", ".92rem")]),
            Self.rule(".wc-docs-graph__svg--pointing .wc-docs-graph__node:not(.wc-docs-graph__node--near), .wc-docs-graph__svg--pointing .wc-docs-graph__edge:not(.wc-docs-graph__edge--near)", [("opacity", ".18")]),
            Self.rule(".wc-docs-graph__edge--near", [("stroke", "\(accent)"), ("stroke-width", "2"), ("opacity", "1")]),

            // the feed
            Self.rule(".wc-docs-latest", [("margin", "0 auto"), ("padding", "32px 24px 64px"), ("max-width", "860px")]),
            Self.rule(".wc-docs-latest h1", [("margin", "0 0 6px"), ("font-size", "2rem"), ("letter-spacing", "-.02em")]),
            Self.rule(".wc-docs-latest__lead", [("margin", "0 0 22px"), ("color", muted)]),
            Self.rule(".wc-docs-feed-head", [("display", "flex"), ("align-items", "baseline"), ("justify-content", "space-between"), ("gap", "16px"), ("margin", "34px 0 4px")]),
            Self.rule(".wc-docs-feed-head h2", [("margin", "0"), ("font-size", "1.15rem")]),
            // the posts and their filters are PostFeed's, in this accent
            Self.rule(".wc-feed, .wc-feed__filters", [("--wc-feed-accent", accent)]),
        ] + feed.rules + [
            Self.rule(".wc-feed__filters .wc-feed__chip[aria-pressed=\"true\"]", [("color", accentText), ("font-weight", "600")]),
        ], media: facts.media + feed.media + [
            CSS.media("(min-width: 900px)", [
                Self.rule(".wc-docs-byline .wc-hover-facts", [("position", "relative")]),
                Self.rule(".wc-docs-byline .wc-hover-facts__card", [("left", "-12px"), ("max-width", "340px")]),
            ]),
        ])
    }
}
