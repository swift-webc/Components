import CSS

public extension FormFlow {
    /// The flow's parts on the theme tokens: field cards, the consent
    /// checklist, the submit button, the error, and the sent state. Each
    /// part also reads its own `--wc-<part>-*` tokens first.
    static func stylesheet() -> CSSStyleSheet {
        func token(_ key: CSSTheme.Key) -> String {
            CSSTheme.value(key).description
        }

        let card = FieldCard.block
        let consent = ConsentChecklist.block

        var rules: [CSSRule] = []

        rules.append(
            CSS.rule(
                        ".\(block)",
                        CSS.decl("color", .raw(token(.color(.text)))),
                        CSS.decl("font-family", .raw(token(.font(.body)))),
                        CSS.decl("line-height", .raw(token(.lineHeight)))
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(block) [hidden]",
                        CSS.decl("display", "none !important")
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(card)",
                        CSS.decl("background", .raw("var(--wc-field-card-surface, \(token(.color(.surface_raised))))")),
                        CSS.decl("border-radius", .raw("var(--wc-field-card-radius, \(token(.radius(.l))))")),
                        CSS.decl("box-shadow", .raw("var(--wc-field-card-shadow, \(token(.shadow(.low))))")),
                        CSS.decl("padding", .raw("\(token(.space(.l))) \(token(.space(.l))) \(token(.space(.m)))")),
                        CSS.decl("margin-bottom", .raw(token(.space(.l))))
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(card)__title",
                        CSS.decl("font-family", .raw(token(.font(.heading)))),
                        CSS.decl("font-size", .raw(token(.size(.l)))),
                        CSS.decl("font-weight", "700"),
                        CSS.decl("color", .raw(token(.color(.text_muted)))),
                        CSS.decl("padding-bottom", .raw(token(.space(.s)))),
                        CSS.decl("margin-bottom", .raw(token(.space(.s)))),
                        CSS.decl("border-bottom", .raw("1px solid \(token(.color(.border_subtle)))"))
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(card)__rows",
                        CSS.decl("margin", "0")
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(card)__row",
                        CSS.decl("display", "flex"),
                        CSS.decl("flex-wrap", "wrap"),
                        CSS.decl("gap", .raw("0 \(token(.space(.xs)))")),
                        CSS.decl("margin", .raw("\(token(.space(.s))) 0"))
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(card)__label::after",
                        CSS.decl("content", "\":\"")
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(card)__value",
                        CSS.decl("margin", "0"),
                        CSS.decl("font-weight", "600")
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(card)__value a",
                        CSS.decl("color", .raw(token(.color(.link))))
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(consent)",
                        CSS.decl("margin", .raw("\(token(.space(.xl))) 0 \(token(.space(.m)))")),
                        CSS.decl("padding", .raw("\(token(.space(.l))) \(token(.space(.m)))")),
                        CSS.decl("background", .raw("var(--wc-consent-surface, \(token(.color(.surface_soft))))")),
                        CSS.decl("border", .raw("1px solid \(token(.color(.border_subtle)))")),
                        CSS.decl("border-radius", .raw(token(.radius(.m))))
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(consent)__item",
                        CSS.decl("display", "flex"),
                        CSS.decl("align-items", "flex-start"),
                        CSS.decl("gap", .raw(token(.space(.s)))),
                        CSS.decl("margin-bottom", .raw(token(.space(.m)))),
                        CSS.decl("cursor", "pointer")
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(consent)__item:last-child",
                        CSS.decl("margin-bottom", "0")
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(consent)__box",
                        CSS.decl("flex", "none"),
                        CSS.decl("width", "1.2em"),
                        CSS.decl("height", "1.2em"),
                        CSS.decl("margin", "0.15em 0 0"),
                        CSS.decl("accent-color", .raw(token(.color(.accent))))
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(consent)__text a",
                        CSS.decl("color", .raw(token(.color(.link))))
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(block)__submit",
                        CSS.decl("display", "inline-flex"),
                        CSS.decl("align-items", "center"),
                        CSS.decl("justify-content", "center"),
                        CSS.decl("padding", .raw("\(token(.space(.s))) \(token(.space(.l)))")),
                        CSS.decl("border", "0"),
                        CSS.decl("border-radius", .raw("var(--wc-form-flow-submit-radius, \(token(.radius(.pill))))")),
                        CSS.decl("background", .raw(token(.color(.brand)))),
                        CSS.decl("color", .raw(token(.color(.brand_contrast)))),
                        CSS.decl("font", "inherit"),
                        CSS.decl("font-weight", "600"),
                        CSS.decl("cursor", "pointer"),
                        CSS.decl("transition", .raw("opacity \(token(.duration(.fast))) \(token(.easing))"))
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(block)__submit:disabled",
                        CSS.decl("opacity", ".45"),
                        CSS.decl("cursor", "not-allowed")
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(block)__submit:focus-visible",
                        CSS.decl("outline", .raw("2px solid \(token(.color(.focus)))")),
                        CSS.decl("outline-offset", "2px")
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(block)__error",
                        CSS.decl("margin-top", .raw(token(.space(.l)))),
                        CSS.decl("color", .raw(token(.color(.danger))))
                    )
        )

        // a submission waiting for the back end (`waiting`): the message
        // and its actions (send now, cancel); the form stays editable
        rules.append(
            CSS.rule(
                        ".\(block)__held",
                        CSS.decl("margin-top", .raw(token(.space(.l)))),
                        CSS.decl("padding", .raw("\(token(.space(.s))) \(token(.space(.m)))")),
                        CSS.decl("border-radius", .raw(token(.radius(.m)))),
                        CSS.decl("background", .raw(token(.color(.surface_soft)))),
                        CSS.decl("border", .raw("1px solid \(token(.color(.border_subtle)))"))
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(block)__held-actions",
                        CSS.decl("display", "flex"),
                        CSS.decl("flex-wrap", "wrap"),
                        CSS.decl("gap", .raw(token(.space(.s)))),
                        CSS.decl("margin-top", .raw(token(.space(.s))))
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(block)__held-action",
                        CSS.decl("font", "inherit"),
                        CSS.decl("padding", "0"),
                        CSS.decl("border", "0"),
                        CSS.decl("background", "none"),
                        CSS.decl("color", .raw(token(.color(.link)))),
                        CSS.decl("text-decoration", "underline"),
                        CSS.decl("cursor", "pointer")
                    )
        )

        // a field's message after a submit with invalid fields
        rules.append(
            CSS.rule(
                        ".\(block)__invalid",
                        CSS.decl("margin", .raw("\(token(.space(.xs))) 0 \(token(.space(.s)))")),
                        CSS.decl("color", .raw(token(.color(.danger)))),
                        CSS.decl("font-size", .raw(token(.size(.s))))
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(block) [aria-invalid=\"true\"]:is(input:not([type=checkbox], [type=radio]), select, textarea)",
                        CSS.decl("border-color", .raw(token(.color(.danger))))
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(block) [aria-invalid=\"true\"]:is([type=checkbox], [type=radio])",
                        CSS.decl("outline", .raw("2px solid \(token(.color(.danger)))")),
                        CSS.decl("outline-offset", "2px")
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(block)__sent",
                        CSS.decl("margin-top", .raw(token(.space(.l)))),
                        CSS.decl("color", .raw(token(.color(.success)))),
                        CSS.decl("font-weight", "600")
                    )
        )

        // the link's data loading: a labelled progress bar
        rules.append(
            CSS.rule(
                        ".\(block)__loading",
                        CSS.decl("display", "grid"),
                        CSS.decl("gap", .raw(token(.space(.xs)))),
                        CSS.decl("margin", .raw("\(token(.space(.l))) 0")),
                        CSS.decl("color", .raw(token(.color(.text_muted))))
                    )
        )

        rules.append(
            CSS.rule(
                        ".\(block)__progress",
                        CSS.decl("inline-size", "100%"),
                        CSS.decl("accent-color", .raw(token(.color(.accent))))
                    )
        )

        // the link could not be read
        rules.append(
            CSS.rule(
                        ".\(block)__failed",
                        CSS.decl("margin", .raw("\(token(.space(.l))) 0")),
                        CSS.decl("color", .raw(token(.color(.danger))))
                    )
        )

        return CSSStyleSheet(rules: rules)
    }
}
