import CSS
import Constructors
import HTML

/// A form from field declarations: text, number, date, long text and
/// choices, grouped by sections, with fields revealed by another field's
/// value. Inside a `LinkFlow` the form gates the submit (`data-wc-gate`)
/// and its fields are the `$form` source; it renders anywhere else as a
/// plain form.
public struct FormFields:
    ReusableComponent,
    Sendable
{
    public static let block = "wc-form"

    public enum Input:
        Sendable
    {
        case text
        case email
        case number(minimum: Int? = nil)
        /// `today`: filled with the visitor's date; `locked`: read-only.
        case date(today: Bool = false, locked: Bool = false)
    }

    public struct Option:
        Sendable
    {
        public let value: String
        public let label: String

        public init(
            _ value: String,
            _ label: String
        ) {
            self.value = value
            self.label = label
        }
    }

    public indirect enum Item:
        Sendable
    {
        case section(String)
        case rule
        case input(name: String, label: String, kind: Input = .text, required: Bool = false)
        case longText(name: String, label: String, rows: Int = 2, required: Bool = false)
        case choice(name: String, label: String, options: [Option], required: Bool = false)
        /// `items` shown while the field `name` has `value`.
        case revealed(when: String, equals: String, items: [Item])
        case content(HTMLFragment)
    }

    public let id: String
    public let items: [Item]
    /// Gate the flow's submit on the form's validity.
    public let gate: Bool

    public init(
        id: String,
        gate: Bool = true,
        items: [Item]
    ) {
        self.id = id
        self.gate = gate
        self.items = items
    }

    public var nodes: ReusableComponentNodes {
        .body([element], stylesheets: [Self.stylesheet()])
    }

    public var element: any HTMLNode {
        var attributes: HTMLAttribute = ["id": id, "class": Self.block]
        if gate { attributes.merge(["data-wc-gate": ""]) }
        attributes.merge(.bool("novalidate", true))

        return HTML.form(attributes) {
            Self.render(items, form: id)
        }
    }

    static func render(
        _ items: [Item],
        form: String
    ) -> HTMLFragment {
        let block = Self.block

        return items.flatMap { item -> HTMLFragment in
            switch item {
            case .section(let title):
                return [HTML.h2(["class": "\(block)__section"]) { HTML.text(title) }]

            case .rule:
                return [HTML.hr(["class": "\(block)__rule"])]

            case .input(let name, let label, let kind, let required):
                let id = "\(form)-\(name)"
                var attributes: HTMLAttribute = ["id": id, "name": name, "class": "\(block)__input"]

                switch kind {
                case .text:
                    attributes.merge(["type": "text"])
                case .email:
                    attributes.merge(["type": "email"])
                case .number(let minimum):
                    attributes.merge(["type": "number"])
                    if let minimum { attributes.merge(["min": "\(minimum)"]) }
                case .date(let today, let locked):
                    attributes.merge(["type": "date"])
                    if today { attributes.merge(["data-wc-today": locked ? "locked" : ""]) }
                }
                if required { attributes.merge(.bool("required", true)) }

                return [
                    HTML.div(["class": "\(block)__field"]) {
                        HTML.label(["for": id, "class": "\(block)__label"]) { HTML.text(label) }
                        HTML.input(attributes)
                    },
                ]

            case .longText(let name, let label, let rows, let required):
                let id = "\(form)-\(name)"
                var attributes: HTMLAttribute = ["id": id, "name": name, "rows": "\(rows)", "class": "\(block)__input"]
                if required { attributes.merge(.bool("required", true)) }

                return [
                    HTML.div(["class": "\(block)__field"]) {
                        HTML.label(["for": id, "class": "\(block)__label"]) { HTML.text(label) }
                        HTML.textarea(attributes) {}
                    },
                ]

            case .choice(let name, let label, let options, let required):
                return [
                    HTML.el("fieldset", ["class": "\(block)__field \(block)__choice"]) {
                        HTML.el("legend", ["class": "\(block)__label"]) { HTML.text(label) }
                        HTML.div(["class": "\(block)__options"]) {
                            for option in options {
                                HTML.label(["class": "\(block)__option"]) {
                                    HTML.input(
                                        required
                                            ? HTML.attrs(["type": "radio", "name": name, "value": option.value], HTML.required())
                                            : ["type": "radio", "name": name, "value": option.value]
                                    )
                                    HTML.span { HTML.text(option.label) }
                                }
                            }
                        }
                    },
                ]

            case .revealed(let name, let value, let items):
                return [
                    HTML.div(
                        HTML.attrs(
                            ["class": "\(block)__revealed", "data-wc-show-when": "\(name)=\(value)"],
                            .bool("hidden", true)
                        )
                    ) {
                        render(items, form: form)
                    },
                ]

            case .content(let content):
                return content
            }
        }
    }

    /// Fields on the theme tokens; `--wc-form-*` adjust one form.
    public static func stylesheet() -> CSSStyleSheet {
        func token(_ key: CSSTheme.Key) -> String {
            CSSTheme.value(key).description
        }

        var rules: [CSSRule] = []

        rules.append(
            CSS.rule(
                ".\(block)",
                CSS.decl("background", .raw("var(--wc-form-surface, \(token(.color(.surface_raised))))")),
                CSS.decl("border-radius", .raw("var(--wc-form-radius, \(token(.radius(.l))))")),
                CSS.decl("box-shadow", .raw(token(.shadow(.low)))),
                CSS.decl("padding", .raw(token(.space(.l)))),
                CSS.decl("margin-bottom", .raw(token(.space(.l))))
            )
        )
        rules.append(
            CSS.rule(
                ".\(block)__section",
                CSS.decl("font-family", .raw(token(.font(.heading)))),
                CSS.decl("font-size", .raw(token(.size(.l)))),
                CSS.decl("color", .raw(token(.color(.text_muted)))),
                CSS.decl("margin", .raw("\(token(.space(.l))) 0 \(token(.space(.m)))"))
            )
        )
        rules.append(
            CSS.rule(
                ".\(block)__rule",
                CSS.decl("border", "0"),
                CSS.decl("border-top", .raw("1px solid \(token(.color(.border_subtle)))")),
                CSS.decl("margin", .raw("\(token(.space(.l))) 0"))
            )
        )
        rules.append(
            CSS.rule(
                ".\(block)__field",
                CSS.decl("display", "flex"),
                CSS.decl("flex-direction", "column"),
                CSS.decl("gap", .raw(token(.space(.xs)))),
                CSS.decl("margin", .raw("0 0 \(token(.space(.m)))")),
                CSS.decl("padding", "0"),
                CSS.decl("border", "0")
            )
        )
        rules.append(
            CSS.rule(
                ".\(block)__label",
                CSS.decl("font-weight", "600"),
                CSS.decl("padding", "0")
            )
        )
        rules.append(
            CSS.rule(
                ".\(block)__input",
                CSS.decl("font", "inherit"),
                CSS.decl("color", .raw(token(.color(.text)))),
                CSS.decl("background", .raw(token(.color(.surface_raised)))),
                CSS.decl("border", .raw("1px solid \(token(.color(.border)))")),
                CSS.decl("border-radius", .raw(token(.radius(.m)))),
                CSS.decl("padding", .raw("\(token(.space(.s))) \(token(.space(.s)))"))
            )
        )
        rules.append(
            CSS.rule(
                ".\(block)__input:focus-visible",
                CSS.decl("outline", .raw("2px solid \(token(.color(.focus)))")),
                CSS.decl("outline-offset", "1px")
            )
        )
        rules.append(
            CSS.rule(
                ".\(block)__input[readonly]",
                CSS.decl("background", .raw(token(.color(.surface_soft))))
            )
        )
        rules.append(
            CSS.rule(
                ".\(block)__options",
                CSS.decl("display", "flex"),
                CSS.decl("flex-wrap", "wrap"),
                CSS.decl("gap", .raw("\(token(.space(.xs))) \(token(.space(.l)))"))
            )
        )
        rules.append(
            CSS.rule(
                ".\(block)__option",
                CSS.decl("display", "inline-flex"),
                CSS.decl("align-items", "center"),
                CSS.decl("gap", .raw(token(.space(.xs)))),
                CSS.decl("cursor", "pointer")
            )
        )
        rules.append(
            CSS.rule(
                ".\(block)__option input",
                CSS.decl("accent-color", .raw(token(.color(.accent))))
            )
        )
        rules.append(
            CSS.rule(
                ".\(block)__revealed",
                CSS.decl("margin-top", .raw(token(.space(.s)))),
                CSS.decl("padding-left", .raw(token(.space(.m)))),
                CSS.decl("border-left", .raw("2px solid \(token(.color(.border_subtle)))"))
            )
        )
        rules.append(
            CSS.rule(
                ".\(block) [hidden]",
                CSS.decl("display", "none !important")
            )
        )

        return CSSStyleSheet(rules: rules)
    }
}
