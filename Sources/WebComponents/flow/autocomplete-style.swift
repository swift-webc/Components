import CSS

public extension Autocomplete {
    static let block = "wc-autocomplete"

    /// The suggestion list under its field, on the theme tokens; each part
    /// also reads its own `--wc-autocomplete-*` tokens first.
    static func stylesheet() -> CSSStyleSheet {
        func token(_ key: CSSTheme.Key) -> String {
            CSSTheme.value(key).description
        }

        return CSSStyleSheet(rules: [
            // the field's wrapper, which the list is placed in
            CSS.rule(
                ".\(block)",
                CSS.decl("position", "relative")
            ),
            CSS.rule(
                ".\(block)__list",
                CSS.decl("position", "absolute"),
                CSS.decl("inset-inline", "0"),
                CSS.decl("top", "100%"),
                CSS.decl("z-index", "20"),
                CSS.decl("display", "grid"),
                CSS.decl("margin", .raw("\(token(.space(.xs))) 0 0")),
                CSS.decl("padding", .raw(token(.space(.xs)))),
                CSS.decl("list-style", "none"),
                CSS.decl("max-height", "16rem"),
                CSS.decl("overflow-y", "auto"),
                CSS.decl("background", .raw("var(--wc-autocomplete-surface, \(token(.color(.surface_raised))))")),
                CSS.decl("border", .raw("1px solid \(token(.color(.border_subtle)))")),
                CSS.decl("border-radius", .raw("var(--wc-autocomplete-radius, \(token(.radius(.m))))")),
                CSS.decl("box-shadow", .raw("var(--wc-autocomplete-shadow, \(token(.shadow(.low))))"))
            ),
            CSS.rule(
                ".\(block)__list[hidden]",
                CSS.decl("display", "none")
            ),
            CSS.rule(
                ".\(block)__option",
                CSS.decl("display", "flex"),
                CSS.decl("justify-content", "space-between"),
                CSS.decl("gap", .raw(token(.space(.s)))),
                CSS.decl("padding", .raw("\(token(.space(.xs))) \(token(.space(.s)))")),
                CSS.decl("border-radius", .raw(token(.radius(.s)))),
                CSS.decl("color", .raw(token(.color(.text)))),
                CSS.decl("cursor", "pointer")
            ),
            CSS.rule(
                ".\(block)__option:hover, .\(block)__option.is-active",
                CSS.decl("background", .raw("var(--wc-autocomplete-active, \(token(.color(.surface_soft))))"))
            ),
            CSS.rule(
                ".\(block)__option.is-active",
                CSS.decl("outline", .raw("2px solid \(token(.color(.focus)))")),
                CSS.decl("outline-offset", "-2px")
            ),
            CSS.rule(
                ".\(block)__alias",
                CSS.decl("color", .raw(token(.color(.text_muted)))),
                CSS.decl("font-size", .raw(token(.size(.s))))
            ),
        ])
    }
}
