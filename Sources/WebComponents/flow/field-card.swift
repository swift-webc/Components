import Constructors
import HTML

/// A titled card of labelled values: fields a flow fills (`.field`), or
/// content known at build time (`.content`).
public struct FieldCard:
    ReusableComponent,
    Sendable
{
    public static let block = "wc-field-card"

    public struct Row:
        Sendable
    {
        public enum Value:
            Sendable
        {
            case field(String, format: FormFlow.Format? = nil, template: String? = nil)
            case content(HTMLFragment)
        }

        public let label: String
        public let value: Value

        public init(
            _ label: String,
            _ value: Value
        ) {
            self.label = label
            self.value = value
        }

        /// A value filled from `path`.
        public static func field(
            _ label: String,
            _ path: String,
            format: FormFlow.Format? = nil,
            template: String? = nil
        ) -> Row {
            Row(label, .field(path, format: format, template: template))
        }
    }

    public let title: String
    public let rows: [Row]
    public let id: String?

    public init(
        title: String,
        id: String? = nil,
        rows: [Row]
    ) {
        self.title = title
        self.id = id
        self.rows = rows
    }

    public var nodes: ReusableComponentNodes {
        .body([element], stylesheets: [FormFlow.stylesheet()])
    }

    public var element: any HTMLNode {
        let attributes: HTMLAttribute = id.map { ["class": Self.block, "id": $0] } ?? ["class": Self.block]
        let block = Self.block

        return HTML.section(attributes) {
            HTML.div(["class": "\(block)__title"]) {
                HTML.text(title)
            }

            HTML.dl(["class": "\(block)__rows"]) {
                for row in rows {
                    HTML.div(["class": "\(block)__row"]) {
                        HTML.el("dt", ["class": "\(block)__label"]) {
                            HTML.text(row.label)
                        }
                        HTML.el("dd", ["class": "\(block)__value"]) {
                            switch row.value {
                            case .field(let path, let format, let template):
                                FormFlow.field(path, format: format, template: template)
                            case .content(let content):
                                content
                            }
                        }
                    }
                }
            }
        }
    }
}

/// Checkboxes that must all be checked before the flow's submit opens.
public struct ConsentChecklist:
    ReusableComponent,
    Sendable
{
    public static let block = "wc-consent"

    public struct Item:
        Sendable
    {
        public let id: String
        public let content: HTMLFragment

        public init(
            id: String,
            @HTMLBuilder content: () -> HTMLFragment
        ) {
            self.id = id
            self.content = content()
        }
    }

    public let items: [Item]

    public init(
        _ items: [Item]
    ) {
        self.items = items
    }

    public var nodes: ReusableComponentNodes {
        .body([element], stylesheets: [FormFlow.stylesheet()])
    }

    public var element: any HTMLNode {
        let block = Self.block

        return HTML.div(["class": block]) {
            for item in items {
                HTML.label(["class": "\(block)__item"]) {
                    HTML.input(
                        HTML.attrs(
                            [
                                "type": "checkbox",
                                "id": item.id,
                                "class": "\(block)__box",
                                "data-wc-gate": "",
                                "aria-invalid": "false",
                            ],
                            .bool("required", true)
                        )
                    )
                    HTML.span(["class": "\(block)__text"]) {
                        item.content
                    }
                }
            }
        }
    }
}

public extension FieldCard.Row {
    /// A legal document's version, linked: `v2.1.0 – 2026-08-19`.
    static func document(
        _ label: String,
        href: String,
        revision: LegalDocument.Revision
    ) -> FieldCard.Row {
        FieldCard.Row(
            label,
            .content([
                HTML.a(href, ["target": "_blank", "rel": "noopener"]) {
                    HTML.text(revision.label)
                },
            ])
        )
    }
}

public extension LegalDocument.Revision {
    /// `v2.1.0 – 2026-08-19`.
    var label: String {
        versionLabel + " – " + dateValue
    }
}
