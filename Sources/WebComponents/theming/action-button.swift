import CSS
import Constructors
import DSL
import HTML

/// A button or a link that looks like one: `.primary` fills with the
/// theme's action colour (accent, brand or ink, as the language says) and
/// hovers to `action-hover`; `.secondary` is outlined, `.quiet` text only.
/// Its corners follow the language's controls (pill or box).
public struct ActionButton: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-button"

    public enum Token: String, CaseIterable, Sendable {
        case fill
        case ink
        case hover_fill = "hover-fill"
        case hover_ink = "hover-ink"
        case edge
        case radius
        case padding_block = "padding-block"
        case padding_inline = "padding-inline"
        case size
        case weight
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .fill: return .role(.color(.action))
        case .ink: return .role(.color(.action_contrast))
        case .hover_fill: return .role(.color(.action_hover))
        case .hover_ink: return .role(.color(.action_contrast))
        case .edge: return .literal("transparent")
        case .radius: return .role(.radius(.pill))
        case .padding_block: return .derived("calc(" + CSSTheme.value(.space(.s)).description + " + 0.25rem)")
        case .padding_inline: return .derived("calc(" + CSSTheme.value(.space(.m)).description + " + 0.375rem)")
        case .size: return .literal("0.95rem")
        case .weight: return .role(.weight(.strong))
        }
    }

    public enum Variant: String, Sendable, CaseIterable {
        case primary
        case secondary
        case quiet
    }

    public enum Action: Sendable {
        /// A link (`<a href>`).
        case link(String)
        /// A `<button type="button">`.
        case button
        /// A `<button type="submit">`.
        case submit
    }

    public let label: String
    public let action: Action
    public let variant: Variant

    public init(
        _ label: String,
        action: Action,
        variant: Variant = .primary
    ) {
        self.label = label
        self.action = action
        self.variant = variant
    }

    public var nodes: ReusableComponentNodes {
        let s = Self.selectors
        // one class attribute: `merge` would add a second
        var attrs = HTMLAttribute.class(variant == .primary ? [s.root] : [s.root, s.modifier(variant.rawValue)])

        let node: any HTMLNode
        switch action {
        case .link(let href):
            node = HTML.a(href, attrs) { HTML.text(label) }
        case .button:
            attrs.merge(["type": "button"])
            node = HTML.button(attrs) { HTML.text(label) }
        case .submit:
            attrs.merge(["type": "submit"])
            node = HTML.button(attrs) { HTML.text(label) }
        }

        return .body([node], stylesheets: [Self.css()])
    }

    public static func css() -> CSSStyleSheet {
        let s = selectors
        let root = "." + s.root.rawValue
        let secondary = "." + s.modifier(Variant.secondary.rawValue).rawValue
        let quiet = "." + s.modifier(Variant.quiet.rawValue).rawValue
        let text = CSSTheme.value(.color(.text)).description
        let hover = "color-mix(in oklab, " + text + " calc(" + CSSTheme.value(.state(.hover)).description + " * 100%), transparent)"

        return CSSStyleSheet(
            rules: [
                CSS.rule(
                    root,
                    themed("display", "inline-flex"),
                    themed("align-items", "center"),
                    themed("justify-content", "center"),
                    themed("gap", "0.5em"),
                    themed("padding", token(.padding_block) + " " + token(.padding_inline)),
                    themed("border", "1px solid " + token(.edge)),
                    themed("border-radius", token(.radius)),
                    themed("background", token(.fill)),
                    themed("color", token(.ink)),
                    themed("font", "inherit"),
                    themed("font-size", token(.size)),
                    themed("font-weight", token(.weight)),
                    themed("line-height", "1.2"),
                    themed("text-decoration", "none"),
                    themed("white-space", "nowrap"),
                    themed("cursor", "pointer"),
                    themed("transition", "background " + CSSTheme.value(.duration(.fast)).description + " " + CSSTheme.value(.easing).description + ", color " + CSSTheme.value(.duration(.fast)).description + " " + CSSTheme.value(.easing).description)
                ),
                CSS.rule(
                    root + ":hover",
                    themed("background", token(.hover_fill)),
                    themed("color", token(.hover_ink))
                ),
                CSS.rule(root + ":focus-visible", ThemedFocus.declarations),
                CSS.rule(
                    secondary,
                    themed(variable(.fill), "transparent"),
                    themed(variable(.ink), text),
                    themed(variable(.edge), CSSTheme.value(.color(.border)).description),
                    themed(variable(.hover_fill), hover),
                    themed(variable(.hover_ink), text)
                ),
                CSS.rule(
                    quiet,
                    themed(variable(.fill), "transparent"),
                    themed(variable(.ink), text),
                    themed(variable(.hover_fill), hover),
                    themed(variable(.hover_ink), text)
                ),
            ]
        )
    }
}
