import CSS
import Constructors
import DSL
import HTML

/// A row of options in a pill-shaped track, one current: links between
/// sibling pages (`aria-current="page"`) or toggle buttons
/// (`aria-pressed`). The current option fills with the brand.
public struct SegmentedSwitch: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-segmented"

    public enum Token: String, CaseIterable, Sendable {
        case track
        case lift
        case ink
        case hover_ink = "hover-ink"
        case current_fill = "current-fill"
        case current_ink = "current-ink"
        case radius
        case size
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .track: return .role(.color(.surface_raised))
        case .lift: return .role(.shadow(.low))
        case .ink: return .role(.color(.text))
        case .hover_ink: return .role(.color(.brand))
        case .current_fill: return .role(.color(.brand))
        case .current_ink: return .role(.color(.brand_contrast))
        case .radius: return .role(.radius(.pill))
        case .size: return .literal("0.85rem")
        }
    }

    public struct Option: Sendable {
        public let label: String
        /// A link to this href; nil: a toggle button.
        public let href: String?
        public let current: Bool
        /// `data-value`, for a script that reads which option was chosen.
        public let value: String?
        /// Inline SVG shown instead of the label; the label stays the
        /// option's accessible name (`aria-label`) and its tooltip.
        public let icon: String?

        public init(
            _ label: String,
            href: String? = nil,
            current: Bool = false,
            value: String? = nil,
            icon: String? = nil
        ) {
            self.label = label
            self.href = href
            self.current = current
            self.value = value
            self.icon = icon
        }
    }

    public let label: String
    public let options: [Option]

    /// `label`: the group's accessible name.
    public init(
        label: String,
        options: [Option]
    ) {
        self.label = label
        self.options = options
    }

    public var nodes: ReusableComponentNodes {
        let s = Self.selectors
        let links = options.contains { $0.href != nil }
        var attrs = HTMLAttribute.class(s.root)
        attrs.merge(["aria-label": label])
        if !links {
            attrs.merge(["role": "group"])
        }

        let items: [any HTMLNode] = options.map { option in
            var item = HTMLAttribute.class(s.element("option"))
            if let value = option.value {
                item.merge(["data-value": value])
            }
            if option.icon != nil {
                item.merge(["aria-label": option.label, "title": option.label, "data-icon": ""])
            }
            if let href = option.href {
                if option.current {
                    item.merge(["aria-current": "page"])
                }
                return HTML.a(href, item) { content(option) }
            }
            item.merge(["type": "button", "aria-pressed": option.current ? "true" : "false"])
            return HTML.button(item) { content(option) }
        }

        return .body(
            [
                HTML.el(links ? .nav : .div, attrs) {
                    items
                },
            ],
            stylesheets: [Self.css()]
        )
    }

    private func content(
        _ option: Option
    ) -> any HTMLNode {
        if let icon = option.icon {
            return HTML.raw(icon)
        }
        return HTML.text(option.label)
    }

    public static func css() -> CSSStyleSheet {
        let s = selectors
        let root = "." + s.root.rawValue
        let option = "." + s.element("option").rawValue
        let current = option + "[aria-current=page], " + option + "[aria-pressed=true]"

        return CSSStyleSheet(
            rules: [
                CSS.rule(
                    root,
                    themed("display", "inline-flex"),
                    // as wide as its options, also as a grid or flex item
                    themed("justify-self", "start"),
                    themed("align-self", "start"),
                    themed("width", "max-content"),
                    themed("max-width", "100%"),
                    themed("flex-wrap", "wrap"),
                    themed("gap", "2px"),
                    themed("padding", "3px"),
                    themed("border-radius", token(.radius)),
                    themed("background", token(.track)),
                    themed("box-shadow", token(.lift))
                ),
                CSS.rule(
                    option,
                    themed("padding", "7px 14px"),
                    themed("border", "0"),
                    themed("border-radius", token(.radius)),
                    themed("background", "transparent"),
                    themed("color", token(.ink)),
                    themed("font", "inherit"),
                    themed("font-size", token(.size)),
                    themed("font-weight", "500"),
                    themed("text-decoration", "none"),
                    themed("cursor", "pointer"),
                    themed("transition", "background " + CSSTheme.value(.duration(.fast)).description + " " + CSSTheme.value(.easing).description)
                ),
                // an icon option: square, the glyph in the text colour
                CSS.rule(
                    option + "[data-icon]",
                    themed("display", "inline-grid"),
                    themed("place-items", "center"),
                    themed("width", "30px"),
                    themed("height", "28px"),
                    themed("padding", "0")
                ),
                CSS.rule(
                    option + "[data-icon] svg",
                    themed("width", "16px"),
                    themed("height", "16px")
                ),
                CSS.rule(option + ":hover", themed("color", token(.hover_ink))),
                CSS.rule(option + ":focus-visible", ThemedFocus.declarations),
                CSS.rule(
                    current,
                    themed("background", token(.current_fill)),
                    themed("color", token(.current_ink))
                ),
            ]
        )
    }
}
