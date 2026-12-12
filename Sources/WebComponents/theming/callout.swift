import CSS
import Constructors
import DSL
import HTML

/// A short message in the flow of a page: a notice after an action, a
/// warning before one. Its kind (`info`, `success`, `warning`, `danger`,
/// `neutral`) colours the edge and tints the surface from the theme's
/// status colours; the text stays the theme's text colour, so it reads in
/// every scheme.
///
/// A page script can change it in place: set `data-wc-callout` to another
/// kind, the text, and `hidden`.
public struct Callout: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-callout"

    public enum Token: String, CaseIterable, Sendable {
        case mark
        case surface
        case ink
        case radius
        case padding
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .mark: return .role(.color(.info))
        case .surface: return .role(.color(.surface_raised))
        case .ink: return .role(.color(.text))
        case .radius: return .role(.radius(.m))
        case .padding: return .derived(CSSTheme.value(.space(.s)).description + " " + CSSTheme.value(.space(.m)).description)
        }
    }

    public enum Kind: String, Sendable, CaseIterable {
        case info
        case success
        case warning
        case danger
        case neutral
    }

    /// `status` is read out politely; `alert` interrupts (errors).
    public enum Announcement: String, Sendable {
        case status
        case alert
    }

    public let text: String
    public let kind: Kind
    public let announcement: Announcement
    public let hidden: Bool
    public let attributes: HTMLAttribute

    public init(
        _ text: String = "",
        kind: Kind = .info,
        announcement: Announcement = .status,
        hidden: Bool = false,
        attributes: HTMLAttribute = [:]
    ) {
        self.text = text
        self.kind = kind
        self.announcement = announcement
        self.hidden = hidden
        self.attributes = attributes
    }

    public var nodes: ReusableComponentNodes {
        .body([element], stylesheets: [Self.css()])
    }

    public var element: any HTMLNode {
        var attrs = HTMLAttribute.class([Self.selectors.root])
        attrs.merge(["role": announcement.rawValue, "data-wc-callout": kind.rawValue])
        attrs.merge(attributes)
        if hidden { attrs.merge(.bool("hidden", true)) }
        return HTML.p(attrs) { HTML.text(text) }
    }

    public static func css() -> CSSStyleSheet {
        let root = "." + selectors.root.rawValue
        let mark = token(.mark)

        func kind(
            _ kind: Kind,
            _ color: CSSTheme.Key
        ) -> CSSRule {
            CSS.rule(
                root + "[data-wc-callout=\"" + kind.rawValue + "\"]",
                themed(variable(.mark), CSSTheme.value(color).description)
            )
        }

        return CSSStyleSheet(
            rules: [
                themedRule(
                    root,
                    """
                    margin: 0;
                    padding: \(token(.padding));
                    border: 1px solid color-mix(in oklab, \(mark) 35%, transparent);
                    border-inline-start: 3px solid \(mark);
                    border-radius: \(token(.radius));
                    background: color-mix(in oklab, \(mark) 8%, \(token(.surface)));
                    color: \(token(.ink));
                    box-sizing: border-box
                    """
                ),
                CSS.rule(root + "[hidden]", themed("display", "none")),
                kind(.info, .color(.info)),
                kind(.success, .color(.success)),
                kind(.warning, .color(.warning)),
                kind(.danger, .color(.danger)),
                kind(.neutral, .color(.border)),
            ]
        )
    }
}
