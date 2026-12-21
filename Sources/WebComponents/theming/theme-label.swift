import CSS
import Constructors
import DSL
import HTML

/// The small label of the theme (eyebrows, terms, crumbs, panel names):
/// its family, size step, case, weight and tracking come from the language's
/// label; its colour from the variant.
public struct ThemeLabel: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-label"

    /// Not `size`, `weight`, `tracking` or `case`: `--wc-label-size` and
    /// its siblings are the theme's own label tokens.
    public enum Token: String, CaseIterable, Sendable {
        case ink
        case type_font = "type-font"
        case type_size = "type-size"
        case type_weight = "type-weight"
        case type_tracking = "type-tracking"
        case type_case = "type-case"
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .ink: return .role(.color(.text_muted))
        case .type_font: return .role(.labelFont)
        case .type_size: return .role(.labelSize)
        case .type_weight: return .role(.labelWeight)
        case .type_tracking: return .role(.labelTracking)
        case .type_case: return .role(.labelCase)
        }
    }

    public enum Variant: String, Sendable, CaseIterable {
        /// Muted text: crumbs, captions.
        case muted
        /// The brand: eyebrows, panel names.
        case brand
        /// The text colour.
        case ink
    }

    public enum Element: Sendable {
        case span
        case p
        case dt
    }

    public let text: String
    public let variant: Variant
    public let element: Element

    public init(
        _ text: String,
        variant: Variant = .muted,
        element: Element = .span
    ) {
        self.text = text
        self.variant = variant
        self.element = element
    }

    public var nodes: ReusableComponentNodes {
        let s = Self.selectors
        // one class attribute: `merge` would add a second
        let attrs = HTMLAttribute.class(variant == .muted ? [s.root] : [s.root, s.modifier(variant.rawValue)])
        let tag: HTMLTag
        switch element {
        case .span: tag = .span
        case .p: tag = .p
        case .dt: tag = .dt
        }

        return .body(
            [
                HTML.el(tag, attrs) {
                    HTML.text(text)
                },
            ],
            stylesheets: [Self.css()]
        )
    }

    public static func css() -> CSSStyleSheet {
        let s = selectors
        let root = "." + s.root.rawValue

        return CSSStyleSheet(
            rules: [
                CSS.rule(
                    root,
                    themed("display", "inline-block"),
                    themed("margin", "0"),
                    themed("color", token(.ink)),
                    themed("font-family", token(.type_font)),
                    themed("font-size", token(.type_size)),
                    themed("font-weight", token(.type_weight)),
                    themed("letter-spacing", token(.type_tracking)),
                    themed("text-transform", token(.type_case)),
                    themed("line-height", "1.3")
                ),
                CSS.rule(
                    "." + s.modifier(Variant.brand.rawValue).rawValue,
                    themed(variable(.ink), CSSTheme.value(.color(.brand)).description)
                ),
                CSS.rule(
                    "." + s.modifier(Variant.ink.rawValue).rawValue,
                    themed(variable(.ink), CSSTheme.value(.color(.text)).description)
                ),
            ]
        )
    }
}
