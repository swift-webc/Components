import Constructors
import HTML
import CSS

/// The site's nested link menu: a desktop "Meer" panel and the mobile
/// list. The site's script opens and closes the panel and the submenus
/// through `aria-expanded`; each submenu toggle names its submenu and
/// points at it (`aria-controls`).
public struct StandardNavigationMenu: ReusableComponent {
    public let navigation: NavigationStructure
    /// The page being rendered; its link gets `aria-current="page"`.
    public let currentPath: String?
    /// Put before a node's label to name its submenu toggle
    /// ("Submenu Diensten").
    public let submenuLabelPrefix: String

    public init(
        navigation: NavigationStructure,
        currentPath: String? = nil,
        submenuLabelPrefix: String = "Submenu"
    ) {
        self.navigation = navigation
        self.currentPath = currentPath
        self.submenuLabelPrefix = submenuLabelPrefix
    }

    /// Whether `path` is the current page (a trailing slash aside).
    func isCurrent(
        _ path: String
    ) -> Bool {
        guard let currentPath else { return false }

        func normalized(_ value: String) -> String {
            value.count > 1 && value.hasSuffix("/") ? String(value.dropLast()) : value
        }

        return normalized(path) == normalized(currentPath)
    }

    func linkAttributes(
        _ base: HTMLAttribute,
        path: String
    ) -> HTMLAttribute {
        var attributes = base
        if isCurrent(path) { attributes.merge(["aria-current": "page"]) }
        return attributes
    }

    func groupID(
        _ prefix: String,
        _ position: [Int]
    ) -> String {
        prefix + "-group-" + position.map(String.init).joined(separator: "-")
    }

    func toggleLabel(
        _ node: NavigationNode
    ) -> String {
        submenuLabelPrefix + " " + node.label
    }

    public var nodes: ReusableComponentNodes {
        .body(
            [
                desktop_menu_html(),
                mobile_menu_html(),
            ],
            stylesheets: [
                Self.desktop_menu_styles(),
                Self.mobile_menu_styles(),
            ]
        )
    }
}

// public struct StandardNavigationMenu: WebComponent {
//     public let navigation: NavigationStructure

//     public init(navigation: NavigationStructure) {
//         self.navigation = navigation
//     }

//     public func html() -> [any HTMLNode] {
//         [
//             desktop_menu_html(),
//             mobile_menu_html(),
//         ]
//     }

//     public func styles() -> [CSSStyleSheet] {
//         [
//             Self.desktop_menu_styles(),
//             Self.mobile_menu_styles(),
//         ]
//     }
// }
