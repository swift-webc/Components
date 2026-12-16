import Constructors
import CSS
import HTML

public struct DocsMobileMenuButton: SelectableComponent {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-docs-mobile-menu-button"

    /// The lines that morph into an ✕ when the drawer opens.
    static let icon = MenuToggleIcon(block: block)

    public let id: String
    public let targetID: String
    public let ariaLabel: String
    public let className: String
    public let includeStyles: Bool

    public init(
        id: String = "menu-btn",
        targetID: String,
        ariaLabel: String = "Open navigation",
        className: String = "",
        includeStyles: Bool = true
    ) {
        self.id = id
        self.targetID = targetID
        self.ariaLabel = ariaLabel
        self.className = className
        self.includeStyles = includeStyles
    }

    public var nodes: ReusableComponentNodes {
        .body(
            [
                HTML.button(
                    [
                        "id": id,
                        "class": "\(Self.block) \(className)",
                        "type": "button",
                        "aria-controls": targetID,
                        "aria-expanded": "false",
                        "aria-label": ariaLabel,
                        "data-docs-mobile-menu-button": ""
                    ]
                ) {
                    Self.icon.lines
                }
            ],
            stylesheets: includeStyles ? [Self.stylesheet()] : []
        )
    }

    public static func stylesheet() -> CSSStyleSheet {
        CSSStyleSheet(
            rules: [
                CSS.rule(
                    ".\(block)",
                    CSS.decl("position", "relative"),
                    CSS.decl("display", "none"),
                    CSS.decl("place-items", "center"),
                    CSS.decl("width", "38px"),
                    CSS.decl("height", "34px"),
                    CSS.decl("border", "1px solid var(--wc-color-border-subtle, var(--border-color))"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("background", "transparent"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                    CSS.decl("padding", "0"),
                    CSS.decl("cursor", "pointer")
                ),

                CSS.rule(
                    ".\(block)[hidden]",
                    CSS.decl("display", "none")
                ),
            ] + icon.rules,
            media: [
                CSS.media(
                    "(max-width: 1200px)",
                    CSS.rule(
                        ".\(block):not([hidden])",
                        CSS.decl("display", "inline-grid")
                    )
                )
            ]
        )
    }
}
