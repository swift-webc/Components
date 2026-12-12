import CSS
import Constructors
import DSL
import HTML

/// A card on the page: `.raised` lifts on the raised surface with the low
/// shadow, `.soft` sinks into the soft fill, `.outlined` sits on the
/// surface with a border. Inside a tone it takes the tone's surfaces.
public struct SurfaceCard: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-card"

    public enum Token: String, CaseIterable, Sendable {
        case surface
        case ink
        case edge
        case lift
        case radius
        case padding
        case gap
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .surface: return .role(.color(.surface_raised))
        case .ink: return .role(.color(.text))
        case .edge: return .literal("transparent")
        case .lift: return .role(.shadow(.low))
        case .radius: return .role(.radius(.l))
        case .padding: return .role(.space(.l))
        case .gap: return .role(.space(.s))
        }
    }

    public enum Variant: String, Sendable, CaseIterable {
        case raised
        case soft
        case outlined
    }

    public enum Element: Sendable {
        case div
        case article
    }

    public let variant: Variant
    public let element: Element
    /// More attributes (a page script's `data-*` hook, `hidden`, `id`);
    /// `class` stays the component's.
    public let attributes: HTMLAttribute
    public let content: @Sendable () -> HTMLFragment

    public init(
        variant: Variant = .raised,
        element: Element = .div,
        attributes: HTMLAttribute = [:],
        content: @escaping @Sendable () -> HTMLFragment
    ) {
        self.variant = variant
        self.element = element
        self.attributes = attributes
        self.content = content
    }

    public var nodes: ReusableComponentNodes {
        let s = Self.selectors
        // one class attribute: `merge` would add a second
        var attrs = HTMLAttribute.class(variant == .raised ? [s.root] : [s.root, s.modifier(variant.rawValue)])
        attrs.merge(attributes)

        return .body(
            [
                HTML.el(element == .article ? .article : .div, attrs) {
                    content()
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
                    themed("display", "grid"),
                    themed("gap", token(.gap)),
                    themed("padding", token(.padding)),
                    themed("border", "1px solid " + token(.edge)),
                    themed("border-radius", token(.radius)),
                    themed("background", token(.surface)),
                    themed("color", token(.ink)),
                    themed("box-shadow", token(.lift))
                ),
                CSS.rule(root + "[hidden]", themed("display", "none")),
                CSS.rule(
                    "." + s.modifier(Variant.soft.rawValue).rawValue,
                    themed(variable(.surface), CSSTheme.value(.color(.surface_soft)).description),
                    themed(variable(.lift), "none")
                ),
                CSS.rule(
                    "." + s.modifier(Variant.outlined.rawValue).rawValue,
                    themed(variable(.surface), CSSTheme.value(.color(.surface)).description),
                    themed(variable(.edge), CSSTheme.value(.color(.border_subtle)).description),
                    themed(variable(.lift), "none")
                ),
            ]
        )
    }
}
