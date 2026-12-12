import CSS

public extension FormFields {
    /// Fields on the theme tokens; `--wc-form-*` adjust one form.
    static func stylesheet() -> CSSStyleSheet {
        func token(_ key: CSSTheme.Key) -> String {
            CSSTheme.value(key).description
        }

        func rule(
            _ selector: String,
            _ declarations: [(String, String)]
        ) -> CSSRule {
            CSS.rule(selector, declarations.map { CSS.decl($0.0, .raw($0.1)) })
        }

        let card = [
            ("background", "var(--wc-form-surface, \(token(.color(.surface_raised))))"),
            ("border-radius", "var(--wc-form-radius, \(token(.radius(.l))))"),
            ("box-shadow", token(.shadow(.low))),
            ("padding", token(.space(.l))),
            ("margin-bottom", token(.space(.l))),
        ]

        return CSSStyleSheet(
            rules: [
                rule(".\(block)--card", card),
                rule(".\(block)__group", card),
                rule(".\(block)__group-title, .\(block)__section", [
                    ("font-family", token(.font(.heading))),
                    ("font-size", token(.size(.l))),
                    ("color", token(.color(.text_muted))),
                    ("margin", "0 0 \(token(.space(.m)))"),
                ]),
                rule(".\(block)__section", [
                    ("margin-top", token(.space(.l))),
                ]),
                rule(".\(block)__rule", [
                    ("border", "0"),
                    ("border-top", "1px solid \(token(.color(.border_subtle)))"),
                    ("margin", "\(token(.space(.l))) 0"),
                ]),
                rule(".\(block)__columns", [
                    ("display", "grid"),
                    ("grid-template-columns", "minmax(0, 3fr) minmax(0, 2fr)"),
                    ("gap", token(.space(.l))),
                    ("align-items", "start"),
                ]),
                rule(".\(block)__field", [
                    ("display", "flex"),
                    ("flex-direction", "column"),
                    ("gap", token(.space(.xs))),
                    ("margin", "0 0 \(token(.space(.m)))"),
                    ("padding", "0"),
                    ("border", "0"),
                    ("min-width", "0"),
                ]),
                rule(".\(block)__label", [
                    ("font-weight", "600"),
                    ("padding", "0"),
                ]),
                rule(".\(block)__required", [
                    ("color", token(.color(.danger))),
                ]),
                rule(".\(block)__hint", [
                    ("color", token(.color(.text_muted))),
                    ("font-size", token(.size(.s))),
                    ("margin", "0 0 \(token(.space(.m)))"),
                ]),
                rule(".\(block)__error", [
                    ("color", token(.color(.danger))),
                    ("font-size", token(.size(.s))),
                    ("margin", "0"),
                ]),
                rule(".\(block)__input", [
                    ("font", "inherit"),
                    ("color", token(.color(.text))),
                    ("background", token(.color(.surface_raised))),
                    ("border", "1px solid \(token(.color(.border)))"),
                    ("border-radius", token(.radius(.m))),
                    ("padding", token(.space(.s))),
                    ("width", "100%"),
                    ("box-sizing", "border-box"),
                ]),
                rule("textarea.\(block)__input", [
                    ("resize", "vertical"),
                ]),
                rule(".\(block)__input:focus-visible, .\(block)__range:focus-visible, .\(block)__chip-box:focus-visible + span", [
                    ("outline", "2px solid \(token(.color(.focus)))"),
                    ("outline-offset", "1px"),
                ]),
                rule(".\(block)__input[readonly]", [
                    ("background", token(.color(.surface_soft))),
                ]),
                rule(".\(block)__options", [
                    ("display", "flex"),
                    ("flex-wrap", "wrap"),
                    ("gap", "\(token(.space(.xs))) \(token(.space(.l)))"),
                ]),
                rule(".\(block)__option, .\(block)__check", [
                    ("display", "inline-flex"),
                    ("align-items", "flex-start"),
                    ("gap", token(.space(.xs))),
                    ("cursor", "pointer"),
                ]),
                rule(".\(block)__check", [
                    ("margin", "0 0 \(token(.space(.m)))"),
                ]),
                rule(".\(block)__option input, .\(block)__check-box, .\(block)__range", [
                    ("accent-color", token(.color(.accent))),
                ]),
                rule(".\(block)__check-box", [
                    ("flex", "none"),
                    ("margin", "0.2em 0 0"),
                ]),
                rule(".\(block)__check a", [
                    ("color", token(.color(.link))),
                ]),
                rule(".\(block)__chip-row", [
                    ("display", "flex"),
                    ("flex-wrap", "wrap"),
                    ("gap", token(.space(.xs))),
                ]),
                rule(".\(block)__chip", [
                    ("position", "relative"),
                    ("cursor", "pointer"),
                ]),
                rule(".\(block)__chip-box", [
                    ("position", "absolute"),
                    ("opacity", "0"),
                    ("pointer-events", "none"),
                ]),
                rule(".\(block)__chip span", [
                    ("display", "inline-block"),
                    ("padding", "\(token(.space(.xs))) \(token(.space(.m)))"),
                    ("border", "1px solid \(token(.color(.border)))"),
                    ("border-radius", token(.radius(.pill))),
                    ("background", token(.color(.surface_raised))),
                    ("transition", "background \(token(.duration(.fast))) \(token(.easing)), color \(token(.duration(.fast))) \(token(.easing))"),
                ]),
                rule(".\(block)__chip-box:checked + span", [
                    ("background", token(.color(.accent))),
                    ("border-color", token(.color(.accent))),
                    ("color", token(.color(.accent_contrast))),
                ]),
                rule(".\(block)__range-row", [
                    ("display", "flex"),
                    ("align-items", "center"),
                    ("gap", token(.space(.m))),
                ]),
                rule(".\(block)__range", [
                    ("flex", "1"),
                ]),
                rule(".\(block)__range-output", [
                    ("min-width", "3ch"),
                    ("font-variant-numeric", "tabular-nums"),
                    ("color", token(.color(.text_muted))),
                ]),
                rule(".\(block)__revealed", [
                    ("margin-top", token(.space(.s))),
                    ("padding-left", token(.space(.m))),
                    ("border-left", "2px solid \(token(.color(.border_subtle)))"),
                ]),
                rule(".\(block) [hidden]", [
                    ("display", "none !important"),
                ]),
            ],
            media: [
                CSS.media(
                    "(max-width: 760px)",
                    rule(".\(block)__columns", [
                        ("grid-template-columns", "minmax(0, 1fr)"),
                    ])
                ),
            ]
        )
    }
}
