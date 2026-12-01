import Constructors
import HTML

extension StandardNavigationMenu {
    public func desktop_menu_html() -> any HTMLNode {
        guard !navigation.roots.isEmpty else {
            return HTML.blank()
        }

        return HTML.nav(
            [
                "class": "nested-navigation-menu nested-navigation-menu--desktop",
                "aria-label": "Site navigatie"
            ]
        ) {
            HTML.button(
                [
                    "type": "button",
                    "class": "nested-navigation-menu__trigger",
                    "data-nested-navigation-menu": "trigger",
                    "aria-expanded": "false",
                    "aria-controls": "nested-navigation-menu-panel"
                ]
            ) {
                HTML.span(["class": "nested-navigation-menu__trigger-label"]) {
                    HTML.text("Meer")
                }
                HTML.span(["class": "nested-navigation-menu__trigger-icon"]) {
                    HTML.text("▾")
                }
            }

            HTML.div(
                [
                    "id": "nested-navigation-menu-panel",
                    "class": "nested-navigation-menu__panel",
                    "data-nested-navigation-menu": "panel"
                ]
            ) {
                desktopRenderNodes(navigation.roots, level: 0)
            }
        }
    }

    public func desktopRenderNodes(
        _ nodes: [NavigationNode],
        level: Int,
        position: [Int] = []
    ) -> any HTMLNode {
        HTML.el(
            "ul",
            [
                "class": "nested-navigation-menu__list nested-navigation-menu__list--level-\(level)"
            ]
        ) {
            for (index, node) in nodes.enumerated() {
                desktopRenderNode(node, level: level, position: position + [index])
            }
        }
    }

    public func desktopRenderNode(
        _ node: NavigationNode,
        level: Int,
        position: [Int] = []
    ) -> any HTMLNode {
        let group = groupID("nested-navigation-menu", position)
        let baseClass = "nested-navigation-menu__item nested-navigation-menu__item--level-\(level)"
        let classValue = node.hasChildren
            ? baseClass + " nested-navigation-menu__item--has-children"
            : baseClass

        return HTML.el(
            "li",
            ["class": classValue]
        ) {
            HTML.div(["class": "nested-navigation-menu__row"]) {
                if let path = node.path {
                    HTML.a(
                        path,
                        linkAttributes(
                            [
                                "class": "nested-navigation-menu__link",
                                "data-nested-navigation-menu": "link"
                            ],
                            path: path
                        )
                    ) {
                        HTML.text(node.label)
                    }
                } else {
                    HTML.span(["class": "nested-navigation-menu__label"]) {
                        HTML.text(node.label)
                    }
                }

                if node.hasChildren {
                    HTML.button(
                        [
                            "type": "button",
                            "class": "nested-navigation-menu__toggle",
                            "data-nested-navigation-menu": "toggle",
                            "aria-expanded": "false",
                            "aria-controls": group,
                            "aria-label": toggleLabel(node)
                        ]
                    ) {
                        HTML.span(["class": "nested-navigation-menu__toggle-icon", "aria-hidden": "true"]) {
                            HTML.text("▸")
                        }
                    }
                }
            }

            if node.hasChildren {
                HTML.div(
                    [
                        "id": group,
                        "class": "nested-navigation-menu__children",
                        "data-nested-navigation-menu": "group"
                    ]
                ) {
                    desktopRenderNodes(node.children, level: level + 1, position: position)
                }
            }
        }
    }

    public func mobile_menu_html() -> any HTMLNode {
        guard !navigation.roots.isEmpty else { return HTML.blank() }

        return mobileRenderNodes(navigation.roots, level: 0)
    }

    public func mobileRenderNodes(
        _ nodes: [NavigationNode],
        level: Int,
        position: [Int] = []
    ) -> any HTMLNode {
        HTML.el(
            "ul",
            [
                "class": "nested-navigation-menu-mobile nested-navigation-menu-mobile__list nested-navigation-menu-mobile__list--level-\(level)"
            ]
        ) {
            for (index, node) in nodes.enumerated() {
                mobileRenderNode(node, level: level, position: position + [index])
            }
        }
    }

    public func mobileRenderNode(
        _ node: NavigationNode,
        level: Int,
        position: [Int] = []
    ) -> any HTMLNode {
        let group = groupID("nested-navigation-menu-mobile", position)
        let baseClass = "nested-navigation-menu-mobile__item nested-navigation-menu-mobile__item--level-\(level)"

        return HTML.el(
            "li",
            ["class": baseClass]
        ) {
            // row with label/link + optional toggle
            HTML.div(["class": "nested-navigation-menu-mobile__row"]) {
                if let path = node.path {
                    // keep .mobile-nav-items so old JS continues to close overlay
                    HTML.a(
                        path,
                        linkAttributes(
                            ["class": "mobile-nav-items nested-navigation-menu-mobile__link"],
                            path: path
                        )
                    ) {
                        HTML.text(node.label)
                    }
                } else {
                    HTML.span(
                        ["class": "mobile-nav-items nested-navigation-menu-mobile__label"]
                    ) {
                        HTML.text(node.label)
                    }
                }

                if node.hasChildren {
                    HTML.button(
                        [
                            "type": "button",
                            "class": "nested-navigation-menu-mobile__toggle",
                            "data-nested-navigation-menu-mobile": "toggle",
                            "aria-expanded": "false",
                            "aria-controls": group,
                            "aria-label": toggleLabel(node)
                        ]
                    ) {
                        HTML.span(["class": "nested-navigation-menu-mobile__toggle-icon", "aria-hidden": "true"]) {
                            HTML.text("▸")
                        }
                    }
                }
            }

            if node.hasChildren {
                HTML.div(
                    [
                        "id": group,
                        "class": "nested-navigation-menu-mobile__children",
                        "data-nested-navigation-menu-mobile": "group"
                    ]
                ) {
                    mobileRenderNodes(node.children, level: level + 1, position: position)
                }
            }
        }
    }
}
