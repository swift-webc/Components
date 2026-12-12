import CSS
import Constructors
import HTML

/// A form from field declarations: inputs, long text, selects, choices,
/// checkboxes, chips and ranges, grouped in titled groups and columns,
/// with fields revealed by another field's value. Inside a `FormFlow`
/// (which is the `<form>`) it renders as a group: it gates the submit
/// (`data-wc-gate`) and its fields feed `.form`. Outside one, set
/// `standalone` to render it as its own `<form>`.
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
        case phone
        case number(minimum: Int? = nil)
        /// `today`: filled with the visitor's date; `locked`: read-only.
        case date(today: Bool = false, locked: Bool = false)
        /// A login name: `autocomplete="username"`, no capitals or
        /// spellcheck forced on it.
        case username
        /// `new`: choosing a password (`new-password`, at least `minimum`
        /// characters); otherwise signing in with one (`current-password`).
        case password(new: Bool = false, minimum: Int? = nil)
        /// A code from an authenticator app (or a recovery code): the
        /// numeric keyboard and the `one-time-code` autofill, so password
        /// managers offer the code.
        case oneTimeCode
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

        /// The label is the value.
        public init(
            _ value: String
        ) {
            self.init(value, value)
        }
    }

    public indirect enum Item:
        Sendable
    {
        case section(String)
        case rule
        /// `autocomplete` is the token (`name`, `given-name`, …); nil takes
        /// the kind's (`email`, `tel`) or none. `suggestions` names an
        /// `Autocomplete.List` whose options open under the field while
        /// typing; `pattern` is the value's HTML pattern (its message is the
        /// flow's copy for the kind).
        case input(name: String, label: String, kind: Input = .text, required: Bool = false, placeholder: String? = nil, autocomplete: String? = nil, suggestions: String? = nil, pattern: String? = nil)
        case longText(name: String, label: String, rows: Int = 2, required: Bool = false, placeholder: String? = nil)
        /// A select; `prompt` is the empty first option.
        case select(name: String, label: String, options: [Option], prompt: String? = nil, required: Bool = false)
        /// One of `options`, as radio buttons.
        case choice(name: String, label: String, options: [Option], required: Bool = false)
        /// Any of `options`, as toggle chips (checkboxes named `name`).
        case chips(name: String, label: String, options: [Option])
        case checkbox(name: String, label: HTMLFragment, checked: Bool = false, required: Bool = false)
        /// A slider; `output` writes its value next to it (`"{}/5"`).
        case range(name: String, label: String, minimum: Int, maximum: Int, step: Int = 1, value: Int, output: String? = nil)
        /// A titled group (a card), with an optional note under the title.
        case group(title: String, note: String? = nil, items: [Item])
        /// Columns side by side, stacked on narrow screens.
        case columns([[Item]])
        /// A muted hint line.
        case hint(String)
        /// `items` shown while the field `name` has `value`.
        case revealed(when: String, equals: String, items: [Item])
        case content(HTMLFragment)
    }

    public let id: String
    public let items: [Item]
    /// Gate the flow's submit on the form's validity.
    public let gate: Bool
    /// Draw the form as a card itself (off when its groups are the cards).
    public let card: Bool
    /// Render as its own `<form>` instead of a group inside a `FormFlow`.
    public let standalone: Bool

    public init(
        id: String,
        gate: Bool = true,
        card: Bool = true,
        standalone: Bool = false,
        items: [Item]
    ) {
        self.id = id
        self.gate = gate
        self.card = card
        self.standalone = standalone
        self.items = items
    }

    public var nodes: ReusableComponentNodes {
        .body([element], stylesheets: [Self.stylesheet()])
    }

    public var element: any HTMLNode {
        var attributes: HTMLAttribute = [
            "id": id,
            "class": card ? "\(Self.block) \(Self.block)--card" : Self.block,
        ]
        if gate { attributes.merge(["data-wc-gate": ""]) }

        if standalone {
            return HTML.form(attributes) {
                Self.render(items, form: id)
            }
        }

        attributes.merge(["data-wc-fields": ""])
        return HTML.div(attributes) {
            Self.render(items, form: id)
        }
    }

    static func label(
        _ text: String,
        for id: String?,
        required: Bool
    ) -> any HTMLNode {
        let block = Self.block
        let attributes: HTMLAttribute = id.map { ["for": $0, "class": "\(block)__label"] } ?? ["class": "\(block)__label"]

        return HTML.label(attributes) {
            HTML.text(text)
            if required {
                HTML.span(["class": "\(block)__required", "aria-hidden": "true"]) { HTML.text(" *") }
            }
        }
    }

    /// One item on its own, outside a `FormFlow` (a sign-in form, an
    /// account page): the same markup and classes, ids `<form>-<name>`.
    /// Bring `stylesheet()` with it.
    public static func field(
        _ item: Item,
        form: String
    ) -> HTMLFragment {
        render(item, form: form)
    }

    /// A message about the whole form (a refused sign-in, a failed save),
    /// shown by the page's script: `role="alert"`, hidden until set.
    public static func error(
        _ attributes: HTMLAttribute = [:]
    ) -> any HTMLNode {
        var merged: HTMLAttribute = ["class": "\(block)__error", "role": "alert"]
        merged.merge(attributes)
        merged.merge(.bool("hidden", true))
        return HTML.p(merged) { HTML.text("") }
    }

    static func render(
        _ items: [Item],
        form: String
    ) -> HTMLFragment {
        items.flatMap { render($0, form: form) }
    }

    static func render(
        _ item: Item,
        form: String
    ) -> HTMLFragment {
        let block = Self.block

        // every control starts valid (`aria-invalid="false"`); the
        // runtime sets "true" while its message shows
        func control(
            _ base: HTMLAttribute,
            required: Bool,
            placeholder: String?
        ) -> HTMLAttribute {
            var attributes = base
            attributes.merge(["aria-invalid": "false"])
            if let placeholder { attributes.merge(["placeholder": placeholder]) }
            if required { attributes.merge(.bool("required", true)) }
            return attributes
        }

        switch item {
        case .section(let title):
            return [HTML.h2(["class": "\(block)__section"]) { HTML.text(title) }]

        case .rule:
            return [HTML.hr(["class": "\(block)__rule"])]

        case .hint(let text):
            return [HTML.p(["class": "\(block)__hint"]) { HTML.text(text) }]

        case .input(let name, let label, let kind, let required, let placeholder, let autocomplete, let suggestions, let pattern):
            let id = "\(form)-\(name)"
            var attributes: HTMLAttribute = ["id": id, "name": name, "class": "\(block)__input"]

            switch kind {
            case .text:
                attributes.merge(["type": "text"])
            case .email:
                attributes.merge(["type": "email", "autocomplete": autocomplete ?? "email"])
            case .phone:
                attributes.merge(["type": "tel", "autocomplete": autocomplete ?? "tel"])
            case .number(let minimum):
                attributes.merge(["type": "number"])
                if let minimum { attributes.merge(["min": "\(minimum)"]) }
            case .date(let today, let locked):
                attributes.merge(["type": "date"])
                if today { attributes.merge(["data-wc-today": locked ? "locked" : ""]) }
            case .username:
                attributes.merge(["type": "text", "autocomplete": autocomplete ?? "username", "autocapitalize": "none", "spellcheck": "false"])
            case .password(let new, let minimum):
                attributes.merge(["type": "password", "autocomplete": autocomplete ?? (new ? "new-password" : "current-password")])
                if let minimum { attributes.merge(["minlength": "\(minimum)"]) }
            case .oneTimeCode:
                attributes.merge(["type": "text", "inputmode": "numeric", "autocomplete": autocomplete ?? "one-time-code", "autocapitalize": "none", "spellcheck": "false"])
            }
            switch kind {
            case .email, .phone, .username, .password, .oneTimeCode:
                break
            default:
                if let autocomplete { attributes.merge(["autocomplete": autocomplete]) }
            }
            if let suggestions { attributes.merge(["data-wc-autocomplete": suggestions, "autocomplete": "off"]) }
            if let pattern { attributes.merge(["pattern": pattern]) }

            return [
                HTML.div(["class": "\(block)__field"]) {
                    Self.label(label, for: id, required: required)
                    HTML.input(control(attributes, required: required, placeholder: placeholder))
                },
            ]

        case .longText(let name, let label, let rows, let required, let placeholder):
            let id = "\(form)-\(name)"
            let attributes = control(
                ["id": id, "name": name, "rows": "\(rows)", "class": "\(block)__input"],
                required: required,
                placeholder: placeholder
            )

            return [
                HTML.div(["class": "\(block)__field"]) {
                    Self.label(label, for: id, required: required)
                    HTML.textarea(attributes) {}
                },
            ]

        case .select(let name, let label, let options, let prompt, let required):
            let id = "\(form)-\(name)"
            let attributes = control(["id": id, "name": name, "class": "\(block)__input"], required: required, placeholder: nil)

            return [
                HTML.div(["class": "\(block)__field"]) {
                    Self.label(label, for: id, required: required)
                    HTML.select(attributes) {
                        if let prompt {
                            HTML.option(["value": ""]) { HTML.text(prompt) }
                        }
                        for option in options {
                            HTML.option(["value": option.value]) { HTML.text(option.label) }
                        }
                    }
                },
            ]

        case .choice(let name, let label, let options, let required):
            return [
                HTML.el(.fieldset, ["class": "\(block)__field \(block)__choice"]) {
                    HTML.el(.legend, ["class": "\(block)__label"]) { HTML.text(label) }
                    HTML.div(["class": "\(block)__options"]) {
                        for option in options {
                            HTML.label(["class": "\(block)__option"]) {
                                HTML.input(
                                    control(["type": "radio", "name": name, "value": option.value], required: required, placeholder: nil)
                                )
                                HTML.span { HTML.text(option.label) }
                            }
                        }
                    }
                },
            ]

        case .chips(let name, let label, let options):
            return [
                HTML.el(.fieldset, ["class": "\(block)__field \(block)__chips"]) {
                    HTML.el(.legend, ["class": "\(block)__label"]) { HTML.text(label) }
                    HTML.div(["class": "\(block)__chip-row"]) {
                        for option in options {
                            HTML.label(["class": "\(block)__chip"]) {
                                HTML.input(["type": "checkbox", "name": name, "value": option.value, "class": "\(block)__chip-box"])
                                HTML.span { HTML.text(option.label) }
                            }
                        }
                    }
                },
            ]

        case .checkbox(let name, let label, let checked, let required):
            let id = "\(form)-\(name)"
            var attributes: HTMLAttribute = ["type": "checkbox", "id": id, "name": name, "value": "on", "class": "\(block)__check-box", "aria-invalid": "false"]
            if checked { attributes.merge(.bool("checked", true)) }
            if required { attributes.merge(.bool("required", true)) }

            return [
                HTML.label(["class": "\(block)__check", "for": id]) {
                    HTML.input(attributes)
                    HTML.span {
                        label
                        if required {
                            HTML.span(["class": "\(block)__required", "aria-hidden": "true"]) { HTML.text(" *") }
                        }
                    }
                },
            ]

        case .range(let name, let label, let minimum, let maximum, let step, let value, let output):
            let id = "\(form)-\(name)"
            var attributes: HTMLAttribute = [
                "id": id,
                "name": name,
                "type": "range",
                "min": "\(minimum)",
                "max": "\(maximum)",
                "step": "\(step)",
                "value": "\(value)",
                "class": "\(block)__range",
            ]
            if let output {
                attributes.merge(["data-wc-output": "\(id)-output", "data-wc-output-template": output])
            }

            return [
                HTML.div(["class": "\(block)__field \(block)__range-field"]) {
                    Self.label(label, for: id, required: false)
                    HTML.div(["class": "\(block)__range-row"]) {
                        HTML.input(attributes)
                        if let output {
                            HTML.el(.output, ["id": "\(id)-output", "for": id, "class": "\(block)__range-output"]) {
                                HTML.text(output.replacingOccurrences(of: "{}", with: "\(value)"))
                            }
                        }
                    }
                },
            ]

        case .group(let title, let note, let items):
            return [
                HTML.section(["class": "\(block)__group"]) {
                    HTML.h2(["class": "\(block)__group-title"]) { HTML.text(title) }
                    if let note {
                        HTML.p(["class": "\(block)__hint"]) { HTML.text(note) }
                    }
                    render(items, form: form)
                },
            ]

        case .columns(let columns):
            return [
                HTML.div(["class": "\(block)__columns"]) {
                    for column in columns {
                        HTML.div(["class": "\(block)__column"]) {
                            render(column, form: form)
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
