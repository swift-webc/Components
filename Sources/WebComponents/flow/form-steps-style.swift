import CSS

public extension FormSteps {
    /// The progress bar above the steps, a step's title, and Back and Next
    /// on one row (Next at the end).
    static func stylesheet() -> CSSStyleSheet {
        func token(_ key: CSSTheme.Key) -> String {
            CSSTheme.value(key).description
        }

        return CSSStyleSheet(rules: [
            CSS.rule(
                ".\(block)__progress",
                CSS.decl("display", "grid"),
                CSS.decl("gap", .raw(token(.space(.xs)))),
                CSS.decl("margin-bottom", .raw(token(.space(.l)))),
                CSS.decl("color", .raw(token(.color(.text_muted)))),
                CSS.decl("font-size", .raw(token(.size(.s))))
            ),
            CSS.rule(
                ".\(block)__progress-track",
                CSS.decl("display", "block"),
                CSS.decl("block-size", "0.35rem"),
                CSS.decl("border-radius", .raw(token(.radius(.pill)))),
                CSS.decl("background", .raw(token(.color(.surface_soft)))),
                CSS.decl("overflow", "hidden")
            ),
            CSS.rule(
                ".\(block)__progress-bar",
                CSS.decl("display", "block"),
                CSS.decl("block-size", "100%"),
                CSS.decl("background", .raw(token(.color(.accent)))),
                CSS.decl("transition", .raw("inline-size \(token(.duration(.fast))) \(token(.easing))"))
            ),
            CSS.rule(
                ".\(block)__title",
                CSS.decl("margin", .raw("0 0 \(token(.space(.m)))")),
                CSS.decl("font-family", .raw(token(.font(.heading))))
            ),
            CSS.rule(
                ".\(block)__title:focus",
                CSS.decl("outline", "none")
            ),
            CSS.rule(
                ".\(block)__actions",
                CSS.decl("display", "flex"),
                CSS.decl("flex-wrap", "wrap"),
                CSS.decl("align-items", "center"),
                CSS.decl("gap", .raw(token(.space(.s)))),
                CSS.decl("margin-top", .raw(token(.space(.l))))
            ),
            CSS.rule(
                ".\(block)__actions > :last-child",
                CSS.decl("margin-inline-start", "auto")
            ),
            CSS.rule(
                ".\(block)__back",
                CSS.decl("font", "inherit"),
                CSS.decl("padding", "0"),
                CSS.decl("border", "0"),
                CSS.decl("background", "none"),
                CSS.decl("color", .raw(token(.color(.link)))),
                CSS.decl("text-decoration", "underline"),
                CSS.decl("cursor", "pointer")
            ),
            CSS.rule(
                ".\(block)__next",
                CSS.decl("padding", .raw("\(token(.space(.s))) \(token(.space(.l)))")),
                CSS.decl("border", "0"),
                CSS.decl("border-radius", .raw(token(.radius(.pill)))),
                CSS.decl("background", .raw(token(.color(.brand)))),
                CSS.decl("color", .raw(token(.color(.brand_contrast)))),
                CSS.decl("font", "inherit"),
                CSS.decl("font-weight", "600"),
                CSS.decl("cursor", "pointer")
            ),
        ])
    }
}
