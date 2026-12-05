import Constructors
import CSS
import HTML
import JS

/// The default `NavigationRendering`: a header bar with placed links and a
/// "Meer" panel, a full-height small-screen menu (a popover), breadcrumbs
/// and a section row.
///
/// Which top-level items show in the bar follows their placement and two
/// fixed widths (`Breakpoints`), never a measurement at run time: `.primary`
/// from `bar`, `.secondary` from `secondary`; the panel holds the rest at
/// each width. The current page carries `aria-current="page"`, and the
/// branch that leads to it is open at load.
public struct StandardNavigation:
    NavigationRendering
{
    public struct Copy:
        Sendable,
        Hashable
    {
        public var navigation: String
        public var more: String
        public var menu: String
        public var openMenu: String
        public var closeMenu: String
        /// Put before a label to name its submenu toggle ("Submenu Over ons").
        public var submenu: String
        public var breadcrumbs: String
        /// Put before the section's label ("In deze sectie: Over ons").
        public var section: String

        public init(
            navigation: String,
            more: String,
            menu: String,
            openMenu: String,
            closeMenu: String,
            submenu: String,
            breadcrumbs: String,
            section: String
        ) {
            self.navigation = navigation
            self.more = more
            self.menu = menu
            self.openMenu = openMenu
            self.closeMenu = closeMenu
            self.submenu = submenu
            self.breadcrumbs = breadcrumbs
            self.section = section
        }

        public static let dutch = Copy(
            navigation: "Hoofdmenu",
            more: "Meer",
            menu: "Menu",
            openMenu: "Menu openen",
            closeMenu: "Menu sluiten",
            submenu: "Submenu",
            breadcrumbs: "Kruimelpad",
            section: "In deze sectie"
        )

        public static let english = Copy(
            navigation: "Main",
            more: "More",
            menu: "Menu",
            openMenu: "Open menu",
            closeMenu: "Close menu",
            submenu: "Submenu",
            breadcrumbs: "Breadcrumbs",
            section: "In this section"
        )
    }

    /// Widths in CSS pixels. Below `bar`: no bar, the menu button. From
    /// `bar`: `.primary` items in the bar. From `secondary`: `.secondary`
    /// items too.
    public struct Breakpoints:
        Sendable,
        Hashable
    {
        public var bar: Int
        public var secondary: Int

        public init(
            bar: Int = 768,
            secondary: Int = 1100
        ) {
            self.bar = bar
            self.secondary = secondary
        }
    }

    public var copy: Copy
    public var breakpoints: Breakpoints
    /// The small-screen menu's id (the menu button's popover target).
    public var menuID: String
    /// Whether a child page shows its section row too (by default only the
    /// page that has children; a child has its breadcrumbs).
    public var sectionLinksOnChildren: Bool
    public var more: More

    /// How the bar's "more" control looks: its label with a chevron, or
    /// three horizontal dots (the convention for "more of this row";
    /// vertical dots mean actions), named by the label (`aria-label`, and
    /// `title` on hover). Search engines follow the panel's links either way.
    public enum More:
        Sendable,
        Hashable
    {
        case label
        case dots
    }

    public init(
        copy: Copy = .dutch,
        breakpoints: Breakpoints = .init(),
        menuID: String = "site-menu",
        sectionLinksOnChildren: Bool = false,
        more: More = .label
    ) {
        self.copy = copy
        self.breakpoints = breakpoints
        self.menuID = menuID
        self.sectionLinksOnChildren = sectionLinksOnChildren
        self.more = more
    }

    static let panelID = "site-nav-panel"
}

// MARK: - Markup

extension StandardNavigation {
    public func bar(
        _ context: Site.NavigationContext
    ) -> any HTMLNode {
        let placed = context.tree.items.filter { $0.placement != .menu }

        return HTML.nav(["class": "site-nav", "aria-label": copy.navigation]) {
            HTML.ul(["class": "site-nav__bar", "role": "list"]) {
                for item in placed {
                    HTML.li(["class": "site-nav__bar-item site-nav__bar-item--\(item.placement.rawValue)"]) {
                        HTML.a(item.href, linkAttributes(["class": "site-nav__bar-link"], item, context)) {
                            HTML.text(item.label)
                        }
                    }
                }
                HTML.li(["class": "site-nav__more"]) {
                    HTML.button(moreAttributes) {
                        switch more {
                        case .label:
                            HTML.span { HTML.text(copy.more) }
                            Self.chevron("site-nav__more-icon")
                        case .dots:
                            Self.dots()
                        }
                    }
                    HTML.div(["id": Self.panelID, "class": "site-nav__panel", "data-site-nav": "panel"]) {
                        tree(context.tree.structureItems, context, prefix: "site-nav-panel", level: 0)
                    }
                }
            }
        }
    }

    var moreAttributes: HTMLAttribute {
        var attributes: HTMLAttribute = [
            "type": "button",
            "class": more == .dots ? "site-nav__more-trigger site-nav__more-trigger--dots" : "site-nav__more-trigger",
            "data-site-nav": "more",
            "aria-expanded": "false",
            "aria-controls": Self.panelID,
        ]
        if more == .dots {
            attributes.merge(["aria-label": copy.more, "title": copy.more])
        }
        return attributes
    }

    public func menuButton() -> any HTMLNode {
        HTML.button(
            [
                "type": "button",
                "class": "site-menu-button",
                "aria-label": copy.openMenu,
                "aria-controls": menuID,
                "popovertarget": menuID,
            ]
        ) {
            HTML.svg(["class": "site-menu-button__icon", "width": "24", "height": "24", "viewBox": "0 0 24 24", "aria-hidden": "true"]) {
                HTML.path(["d": "M4 7h16M4 12h16M4 17h16", "fill": "none", "stroke": "currentColor", "stroke-width": "2", "stroke-linecap": "round"])
            }
        }
    }

    public func menu(
        _ context: Site.NavigationContext,
        footer: [any HTMLNode]
    ) -> any HTMLNode {
        HTML.div(["id": menuID, "class": "site-menu", "popover": "auto", "data-site-nav": "menu"]) {
            HTML.div(["class": "site-menu__head"]) {
                HTML.p(["class": "site-menu__title"]) { HTML.text(copy.menu) }
                HTML.button(
                    [
                        "type": "button",
                        "class": "site-menu__close",
                        "aria-label": copy.closeMenu,
                        "popovertarget": menuID,
                        "popovertargetaction": "hide",
                    ]
                ) {
                    HTML.svg(["width": "20", "height": "20", "viewBox": "0 0 24 24", "aria-hidden": "true"]) {
                        HTML.path(["d": "M6 6l12 12M18 6L6 18", "fill": "none", "stroke": "currentColor", "stroke-width": "2", "stroke-linecap": "round"])
                    }
                }
            }
            HTML.nav(["class": "site-menu__nav", "aria-label": copy.menu]) {
                tree(context.tree.structureItems, context, prefix: "site-menu", level: 0)
            }
            if !footer.isEmpty {
                HTML.div(["class": "site-menu__footer"]) {
                    for node in footer {
                        node
                    }
                }
            }
        }
    }

    public func breadcrumbs(
        _ context: Site.NavigationContext
    ) -> any HTMLNode {
        guard context.showsBreadcrumbs else { return HTML.blank() }
        let crumbs = (context.tree.home.map { [$0] } ?? []) + context.trail

        return HTML.nav(["class": "site-breadcrumbs", "aria-label": copy.breadcrumbs]) {
            HTML.ol(["class": "site-breadcrumbs__list", "role": "list"]) {
                for item in crumbs {
                    HTML.li(["class": "site-breadcrumbs__item"]) {
                        HTML.a(item.href, linkAttributes(["class": "site-breadcrumbs__link"], item, context)) {
                            HTML.text(item.label)
                        }
                    }
                }
            }
        }
    }

    public func sectionLinks(
        _ context: Site.NavigationContext
    ) -> any HTMLNode {
        guard let section = context.section,
              sectionLinksOnChildren || context.isCurrent(section)
        else {
            return HTML.blank()
        }

        return HTML.nav(["class": "site-section-nav", "aria-label": "\(copy.section): \(section.label)"]) {
            HTML.ul(["class": "site-section-nav__list", "role": "list"]) {
                for item in [section] + section.children {
                    HTML.li(["class": "site-section-nav__item"]) {
                        HTML.a(item.href, linkAttributes(["class": "site-section-nav__link"], item, context)) {
                            HTML.text(item.label)
                        }
                    }
                }
            }
        }
    }

    /// A nested list: a link per item, and for items with children a
    /// toggle and the children's list, open on the current page's branch.
    func tree(
        _ items: [Site.NavigationTree.Item],
        _ context: Site.NavigationContext,
        prefix: String,
        level: Int,
        position: [Int] = []
    ) -> any HTMLNode {
        HTML.ul(["class": "site-nav__tree site-nav__tree--level-\(level)", "role": "list"]) {
            for (index, item) in items.enumerated() {
                let here = position + [index]
                let group = prefix + "-group-" + here.map(String.init).joined(separator: "-")
                let open = context.isInTrail(item)

                HTML.li(nodeAttributes(item, open: open)) {
                    HTML.div(["class": "site-nav__row"]) {
                        HTML.a(item.href, linkAttributes(["class": "site-nav__link"], item, context)) {
                            HTML.text(item.label)
                        }
                        if !item.children.isEmpty {
                            HTML.button(
                                [
                                    "type": "button",
                                    "class": "site-nav__toggle",
                                    "data-site-nav": "toggle",
                                    "aria-expanded": open ? "true" : "false",
                                    "aria-controls": group,
                                    "aria-label": "\(copy.submenu) \(item.label)",
                                ]
                            ) {
                                Self.chevron("site-nav__toggle-icon")
                            }
                        }
                    }
                    if !item.children.isEmpty {
                        groupList(item.children, context, prefix: prefix, level: level + 1, position: here, id: group, open: open)
                    }
                }
            }
        }
    }

    func nodeAttributes(
        _ item: Site.NavigationTree.Item,
        open: Bool
    ) -> HTMLAttribute {
        var attributes: HTMLAttribute = ["class": "site-nav__node", "data-placement": item.placement.rawValue]
        if open { attributes.merge(["data-in-trail": ""]) }
        return attributes
    }

    func groupList(
        _ items: [Site.NavigationTree.Item],
        _ context: Site.NavigationContext,
        prefix: String,
        level: Int,
        position: [Int],
        id: String,
        open: Bool
    ) -> any HTMLNode {
        var attributes: HTMLAttribute = ["id": id, "class": "site-nav__group"]
        if !open { attributes.merge(["hidden": ""]) }
        return HTML.div(attributes) {
            tree(items, context, prefix: prefix, level: level, position: position)
        }
    }

    func linkAttributes(
        _ base: HTMLAttribute,
        _ item: Site.NavigationTree.Item,
        _ context: Site.NavigationContext
    ) -> HTMLAttribute {
        var attributes = base
        if context.isCurrent(item) {
            attributes.merge(["aria-current": "page"])
        }
        if case .external = item.target {
            attributes.merge(["rel": "noopener"])
        }
        return attributes
    }

    static func dots() -> any HTMLNode {
        HTML.svg(["class": "site-nav__more-dots", "width": "20", "height": "20", "viewBox": "0 0 24 24", "aria-hidden": "true"]) {
            HTML.path(["d": "M5 13.75a1.75 1.75 0 1 0 0-3.5 1.75 1.75 0 0 0 0 3.5zm7 0a1.75 1.75 0 1 0 0-3.5 1.75 1.75 0 0 0 0 3.5zm7 0a1.75 1.75 0 1 0 0-3.5 1.75 1.75 0 0 0 0 3.5z", "fill": "currentColor"])
        }
    }

    static func chevron(
        _ className: String
    ) -> any HTMLNode {
        HTML.svg(["class": className, "width": "16", "height": "16", "viewBox": "0 0 24 24", "aria-hidden": "true"]) {
            HTML.path(["d": "M9 6l6 6-6 6", "fill": "none", "stroke": "currentColor", "stroke-width": "2", "stroke-linecap": "round", "stroke-linejoin": "round"])
        }
    }
}

extension Site.NavigationTree {
    /// The home, then the top level: what menus list.
    var structureItems: [Item] {
        (home.map { [$0] } ?? []) + items
    }
}
