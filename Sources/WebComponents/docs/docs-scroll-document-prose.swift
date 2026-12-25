import CSS

extension DocsScrollDocument {
    /// Plain markup in a chapter body: links, lists, quotes and tables read
    /// as part of the page without a site styling them. Paragraphs and code
    /// have their rules in `stylesheet()`; these complete them. The accent
    /// is `--wc-docs-accent`; unset, the theme's link colour.
    static var proseRules: [CSSRule] {
        let body = ".\(block)__item-body"
        let muted = "var(--wc-color-text-muted, var(--muted-text-color))"
        let border = "var(--wc-color-border-subtle, currentColor)"
        let link = "var(--wc-color-link, currentColor)"
        let accent = "var(--wc-docs-accent, \(link))"

        func rule(
            _ selector: String,
            _ declarations: [(String, String)]
        ) -> CSSRule {
            CSS.rule(selector, declarations.map { CSS.decl($0.0, "\($0.1)") })
        }

        return [
            // a readable measure; wide things (tables, figures) opt out
            rule("\(body) > p, \(body) > ul, \(body) > ol, \(body) > blockquote", [("max-width", "72ch")]),

            rule("\(body) a", [
                ("color", link),
                ("text-decoration-thickness", "1px"),
                ("text-underline-offset", ".18em"),
                ("text-decoration-color", "color-mix(in oklab, \(link) 45%, transparent)"),
            ]),
            rule("\(body) a:visited", [("color", link)]),
            rule("\(body) a:hover", [("text-decoration-color", "currentColor")]),

            rule("\(body) ul, \(body) ol", [
                ("margin", "14px 0"),
                ("padding-left", "1.3em"),
                ("font-size", "var(--wc-docs-reading-font-size)"),
                ("line-height", "var(--wc-docs-reading-line-height)"),
            ]),
            rule("\(body) li", [("margin", "6px 0"), ("padding-left", ".2em")]),
            rule("\(body) li::marker", [("color", muted)]),
            rule("\(body) strong", [("font-weight", "650")]),

            rule("\(body) blockquote", [
                ("margin", "18px 0"),
                ("padding", "2px 0 2px 18px"),
                ("border-left", "3px solid \(accent)"),
            ]),
            rule("\(body) blockquote p", [("margin", "0"), ("font-style", "italic")]),
            // `DocsProse.quote`'s source line
            rule("\(body) .wc-docs-quote__source", [("margin-top", "6px"), ("font-size", ".86rem"), ("color", muted)]),
            rule("\(body) .wc-docs-quote__source a", [("color", muted)]),

            // `DocsProse.table` wraps a table so it scrolls on its own
            rule("\(body) .wc-docs-table", [("overflow-x", "auto"), ("margin", "18px 0")]),
            rule("\(body) table", [("border-collapse", "collapse"), ("font-size", ".95rem"), ("line-height", "1.45")]),
            rule("\(body) th, \(body) td", [
                ("text-align", "left"),
                ("vertical-align", "top"),
                ("padding", "9px 18px 9px 0"),
                ("border-bottom", "1px solid \(border)"),
            ]),
            rule("\(body) th", [
                ("font-size", ".74rem"),
                ("letter-spacing", ".06em"),
                ("text-transform", "uppercase"),
                ("font-weight", "600"),
                ("color", muted),
            ]),
        ]
    }
}
