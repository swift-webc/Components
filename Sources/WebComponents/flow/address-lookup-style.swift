import CSS

public extension AddressLookup {
    /// Postcode and number side by side, street and town under them
    /// (stacked on narrow screens); filled-in fields read as such.
    static func stylesheet() -> CSSStyleSheet {
        func token(_ key: CSSTheme.Key) -> String {
            CSSTheme.value(key).description
        }

        return CSSStyleSheet(rules: [
            CSS.rule(
                ".\(block)",
                CSS.decl("display", "grid"),
                CSS.decl("grid-template-columns", "repeat(auto-fit, minmax(min(100%, 12rem), 1fr))"),
                CSS.decl("gap", .raw("0 \(token(.space(.m)))"))
            ),
            CSS.rule(
                ".\(block)__status",
                CSS.decl("grid-column", "1 / -1"),
                CSS.decl("margin", .raw("\(token(.space(.xs))) 0 0")),
                CSS.decl("min-height", "1.4em"),
                CSS.decl("color", .raw(token(.color(.text_muted)))),
                CSS.decl("font-size", .raw(token(.size(.s))))
            ),
            CSS.rule(
                ".\(block) input[readonly]",
                CSS.decl("background", .raw(token(.color(.surface_soft)))),
                CSS.decl("cursor", "default")
            ),
            CSS.rule(
                ".\(block)[data-state=\"loading\"] .\(block)__status::before",
                CSS.decl("content", "\"\""),
                CSS.decl("display", "inline-block"),
                CSS.decl("inline-size", "0.8em"),
                CSS.decl("block-size", "0.8em"),
                CSS.decl("margin-inline-end", .raw(token(.space(.xs)))),
                CSS.decl("border", .raw("2px solid \(token(.color(.border_subtle)))")),
                CSS.decl("border-top-color", .raw(token(.color(.accent)))),
                CSS.decl("border-radius", "50%"),
                CSS.decl("animation", "wc-address-spin 0.8s linear infinite"),
                CSS.decl("vertical-align", "-0.1em")
            ),
        ],
        media: [
            CSS.media(
                "(prefers-reduced-motion: reduce)",
                CSS.rule(".\(block)[data-state=\"loading\"] .\(block)__status::before", CSS.decl("animation", "none"))
            ),
        ],
        keyframes: [
            CSS.keyframes("wc-address-spin") {
                CSS.to {
                    CSS.decl("transform", "rotate(360deg)")
                }
            },
        ])
    }
}
