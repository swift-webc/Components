import CSS
import Constructors
import DSL
import HTML

/// A section in a tone: `.inverse` is the dark band on a light page (and
/// the light band on a dark one), `.brand` the band in the brand colour,
/// `.soft` a quiet well. Everything inside reads the tone's roles, so the
/// themed components in it (label, button, switch, card) need no variant.
public struct ToneBand: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-band"

    public enum Token: String, CaseIterable, Sendable {
        case padding
        case radius
        case gap
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .padding: return .role(.space(.xl))
        case .radius: return .role(.radius(.l))
        case .gap: return .role(.space(.m))
        }
    }

    public enum Element: String, Sendable {
        case section
        case div
        case aside
    }

    public let tone: Theme.Tokens.Tone
    public let element: Element
    public let label: String?
    public let content: @Sendable () -> HTMLFragment

    /// `label`: the band's accessible name (`aria-label`) when it is a section.
    public init(
        tone: Theme.Tokens.Tone = .inverse,
        element: Element = .section,
        label: String? = nil,
        content: @escaping @Sendable () -> HTMLFragment
    ) {
        self.tone = tone
        self.element = element
        self.label = label
        self.content = content
    }

    public var nodes: ReusableComponentNodes {
        var attrs = HTMLAttribute.class(Self.selectors.root)
        attrs.merge(CSSTheme.tone(tone))
        if let label {
            attrs.merge(["aria-label": label])
        }
        let tag: HTMLTag
        switch element {
        case .section: tag = .section
        case .div: tag = .div
        case .aside: tag = .aside
        }

        return .body(
            [
                HTML.el(tag, attrs) {
                    content()
                },
            ],
            stylesheets: [Self.css()]
        )
    }

    public static func css() -> CSSStyleSheet {
        let root = "." + selectors.root.rawValue

        return CSSStyleSheet(
            rules: [
                CSS.rule(
                    root,
                    themed("display", "grid"),
                    themed("gap", token(.gap)),
                    themed("padding", token(.padding)),
                    themed("border-radius", token(.radius))
                ),
                CSS.rule(
                    root + " > :first-child",
                    themed("margin-top", "0")
                ),
                CSS.rule(
                    root + " > :last-child",
                    themed("margin-bottom", "0")
                ),
            ]
        )
    }
}
