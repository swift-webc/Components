import CSS

public extension AvailabilityCalendar {
    /// The calendar, day dialog and summary on the theme tokens;
    /// `--wc-availability-*` adjust one calendar.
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
            ("background", "var(--wc-availability-surface, \(token(.color(.surface_raised))))"),
            ("border-radius", token(.radius(.l))),
            ("box-shadow", token(.shadow(.low))),
            ("padding", token(.space(.l))),
            ("margin-bottom", token(.space(.l))),
        ]

        let button = [
            ("font", "inherit"),
            ("cursor", "pointer"),
            ("border", "1px solid \(token(.color(.border)))"),
            ("border-radius", token(.radius(.pill))),
            ("background", token(.color(.surface_raised))),
            ("color", token(.color(.text))),
            ("padding", "\(token(.space(.xs))) \(token(.space(.m)))"),
        ]

        return CSSStyleSheet(
            rules: [
                rule(".\(block)__calendar, .\(block)__summary", card),
                rule(".\(block)__header", [
                    ("display", "flex"),
                    ("align-items", "center"),
                    ("justify-content", "space-between"),
                    ("margin-bottom", token(.space(.m))),
                ]),
                rule(".\(block)__month", [
                    ("font-family", token(.font(.heading))),
                    ("font-size", token(.size(.l))),
                    ("font-weight", "700"),
                    ("text-transform", "capitalize"),
                ]),
                rule(".\(block)__nav", button),
                rule(".\(block)__nav:disabled", [
                    ("opacity", ".35"),
                    ("cursor", "not-allowed"),
                ]),
                rule(".\(block)__grid", [
                    ("display", "grid"),
                    ("grid-template-columns", "repeat(7, minmax(0, 1fr))"),
                    ("gap", token(.space(.xs))),
                ]),
                rule(".\(block)__weekday", [
                    ("text-align", "center"),
                    ("font-size", token(.size(.s))),
                    ("color", token(.color(.text_muted))),
                    ("text-transform", "capitalize"),
                    ("padding-bottom", token(.space(.xs))),
                ]),
                rule(".\(block)__day", [
                    ("aspect-ratio", "1"),
                    ("font", "inherit"),
                    ("font-variant-numeric", "tabular-nums"),
                    ("border", "1px solid \(token(.color(.border_subtle)))"),
                    ("border-radius", token(.radius(.m))),
                    ("background", token(.color(.surface_raised))),
                    ("color", token(.color(.text))),
                    ("cursor", "pointer"),
                    ("transition", "background \(token(.duration(.fast))) \(token(.easing))"),
                ]),
                rule(".\(block)__day:hover:not(:disabled)", [
                    ("background", token(.color(.surface_soft))),
                ]),
                rule(".\(block)__day.is-chosen", [
                    ("background", token(.color(.accent))),
                    ("border-color", token(.color(.accent))),
                    ("color", token(.color(.accent_contrast))),
                    ("font-weight", "700"),
                ]),
                rule(".\(block)__day.is-open", [
                    ("outline", "2px solid \(token(.color(.focus)))"),
                    ("outline-offset", "1px"),
                ]),
                rule(".\(block)__day:disabled", [
                    ("color", token(.color(.text_muted))),
                    ("background", "transparent"),
                    ("border-color", "transparent"),
                    ("opacity", ".45"),
                    ("cursor", "not-allowed"),
                ]),
                rule(".\(block)__dialog", [
                    ("position", "fixed"),
                    ("inset", "0"),
                    ("z-index", "1000"),
                    ("display", "grid"),
                    ("place-items", "center"),
                    ("padding", token(.space(.m))),
                    ("background", "rgba(15, 23, 42, .45)"),
                ]),
                rule(".\(block)__panel-message", [
                    ("margin", "\(token(.space(.s))) 0 0"),
                    ("color", token(.color(.danger))),
                    ("font-weight", "600"),
                ]),
                rule(".\(block)__panel", [
                    ("width", "min(420px, 100%)"),
                    ("background", token(.color(.surface_raised))),
                    ("border-radius", token(.radius(.l))),
                    ("box-shadow", token(.shadow(.high))),
                    ("padding", token(.space(.l))),
                ]),
                rule(".\(block)__panel-date", [
                    ("margin", "0 0 \(token(.space(.m)))"),
                    ("font-family", token(.font(.heading))),
                    ("font-size", token(.size(.l))),
                    ("text-transform", "capitalize"),
                ]),
                rule(".\(block)__slots", [
                    ("display", "grid"),
                    ("gap", token(.space(.s))),
                ]),
                rule(".\(block)__slot", [
                    ("display", "flex"),
                    ("justify-content", "space-between"),
                    ("align-items", "center"),
                    ("gap", token(.space(.m))),
                    ("font", "inherit"),
                    ("text-align", "left"),
                    ("cursor", "pointer"),
                    ("padding", "\(token(.space(.s))) \(token(.space(.m)))"),
                    ("border", "1px solid \(token(.color(.border)))"),
                    ("border-radius", token(.radius(.m))),
                    ("background", token(.color(.surface_raised))),
                    ("color", token(.color(.text))),
                ]),
                rule(".\(block)__slot[aria-pressed=\"true\"]", [
                    ("background", token(.color(.accent))),
                    ("border-color", token(.color(.accent))),
                    ("color", token(.color(.accent_contrast))),
                ]),
                rule(".\(block)__slot-label", [
                    ("font-weight", "700"),
                ]),
                rule(".\(block)__panel-actions, .\(block)__summary-actions", [
                    ("display", "flex"),
                    ("flex-wrap", "wrap"),
                    ("justify-content", "space-between"),
                    ("gap", token(.space(.s))),
                    ("margin-top", token(.space(.m))),
                ]),
                rule(".\(block)__save", button + [
                    ("background", token(.color(.brand))),
                    ("border-color", token(.color(.brand))),
                    ("color", token(.color(.brand_contrast))),
                    ("font-weight", "600"),
                ]),
                rule(".\(block)__close, .\(block)__reset, .\(block)__formats button", button),
                rule(".\(block)__formats", [
                    ("display", "inline-flex"),
                    ("gap", token(.space(.xs))),
                ]),
                rule(".\(block)__formats button[aria-pressed=\"true\"]", [
                    ("background", token(.color(.surface_strong))),
                    ("font-weight", "600"),
                ]),
                rule(".\(block)__summary-title", [
                    ("margin", "0 0 \(token(.space(.xs)))"),
                    ("font-family", token(.font(.heading))),
                    ("font-size", token(.size(.l))),
                    ("font-weight", "700"),
                ]),
                rule(".\(block)__count", [
                    ("margin", "0 0 \(token(.space(.m)))"),
                ]),
                rule(".\(block)__number.is-empty", [("color", token(.color(.danger)))]),
                rule(".\(block)__number.is-short", [("color", token(.color(.warning)))]),
                rule(".\(block)__number.is-enough", [("color", token(.color(.success)))]),
                rule(".\(block)__group", [
                    ("padding", "\(token(.space(.s))) 0"),
                    ("border-top", "1px solid \(token(.color(.border_subtle)))"),
                ]),
                rule(".\(block)__group-date", [
                    ("font-weight", "600"),
                    ("text-transform", "capitalize"),
                    ("margin-bottom", token(.space(.xs))),
                ]),
                rule(".\(block)__item", [
                    ("display", "flex"),
                    ("align-items", "center"),
                    ("gap", token(.space(.s))),
                    ("padding", "\(token(.space(.xs))) 0"),
                ]),
                rule(".\(block)__badge", [
                    ("display", "inline-grid"),
                    ("place-items", "center"),
                    ("width", "1.6em"),
                    ("height", "1.6em"),
                    ("border-radius", token(.radius(.pill))),
                    ("background", token(.color(.surface_soft))),
                    ("font-weight", "700"),
                    ("font-size", token(.size(.s))),
                ]),
                rule(".\(block)__item-time", [("flex", "1")]),
                rule(".\(block)__remove", [
                    ("font", "inherit"),
                    ("cursor", "pointer"),
                    ("border", "0"),
                    ("background", "transparent"),
                    ("color", token(.color(.text_muted))),
                    ("padding", token(.space(.xs))),
                ]),
                rule(".\(block)__remove:hover", [("color", token(.color(.danger)))]),
                rule(".\(block)__advice", [
                    ("margin", "\(token(.space(.m))) 0"),
                    ("padding", token(.space(.m))),
                    ("border-left", "4px solid \(token(.color(.warning)))"),
                    ("border-radius", token(.radius(.m))),
                    ("background", token(.color(.surface_soft))),
                ]),
                rule(".\(block)__advice-title", [
                    ("font-weight", "700"),
                    ("margin-bottom", token(.space(.s))),
                ]),
                rule(".\(block)__advice-rows", [
                    ("display", "grid"),
                    ("grid-template-columns", "auto 1fr"),
                    ("gap", "\(token(.space(.xs))) \(token(.space(.m)))"),
                    ("margin", "0 0 \(token(.space(.s)))"),
                ]),
                rule(".\(block)__advice-rows dt", [("font-weight", "600")]),
                rule(".\(block)__advice-rows dd", [("margin", "0")]),
                rule(".\(block)__advice-text, .\(block)__advice-note", [("margin", "\(token(.space(.xs))) 0 0")]),
                rule(".\(block)__advice-note", [
                    ("color", token(.color(.text_muted))),
                    ("font-size", token(.size(.s))),
                ]),
                rule(".\(block) [hidden]", [("display", "none !important")]),
            ]
        )
    }
}
