import Constructors
import CSS
import HTML

public struct DocsScopedTOC: SelectableComponent {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-docs-toc"

    public let id: String
    public let navigation: NavigationStructure
    public let title: String
    public let currentHref: String?
    /// At ≤ 1200 px the sidebar gives way to a modal `<dialog>` drawer
    /// (`<id>-drawer`, opened by `DocsMobileTOCMenuScript`), like the hubs'
    /// navigation drawer; off, the TOC is simply not shown there.
    public let drawer: Bool
    /// The drawer's close button.
    public let closeLabel: String
    public let includeStyles: Bool
    /// The site's tree: drawn in place of the flat list, with the page's
    /// topics nested under the current page (`DocsSiteTree`).
    public let tree: DocsSiteTree?

    public init(
        id: String = "toc",
        navigation: NavigationStructure,
        title: String = "Inhoud",
        currentHref: String? = nil,
        drawer: Bool = true,
        closeLabel: String = "Sluit inhoud",
        includeStyles: Bool = true,
        tree: DocsSiteTree? = nil
    ) {
        self.tree = tree
        self.id = id
        self.navigation = navigation
        self.title = title
        self.currentHref = currentHref
        self.drawer = drawer
        self.closeLabel = closeLabel
        self.includeStyles = includeStyles
    }

    public static let drawerBlock = "wc-docs-toc-drawer"

    public var drawerID: String {
        "\(id)-drawer"
    }

    private var listID: String {
        id == "toc"
            ? "toc-list"
            : "\(id)-list"
    }

    /// The sidebar `<nav>` (named by its title, which is no heading: it
    /// precedes the page's `<h1>`) and, with `drawer`, its modal copy.
    public var nodes: ReusableComponentNodes {
        guard !navigation.roots.isEmpty || tree != nil else {
            return .init()
        }

        let titleID = "\(id)-title"
        var attributes: HTMLAttribute = [
            "id": id,
            "class": tree == nil ? "toc open \(Self.block)" : "toc open \(Self.block) \(Self.block)--tree",
            "aria-labelledby": titleID,
            "data-wc-docs-toc": id,
            "data-docs-mobile-menu-desktop-open": "true"
        ]
        if drawer {
            // the menu button opens the drawer in its place
            attributes.merge(["data-docs-mobile-menu-drawer": drawerID])
        }

        var body: HTMLFragment = [
            HTML.nav(attributes) {
                HTML.p(["id": titleID, "class": "\(Self.block)__title"]) {
                    HTML.text(title)
                }

                if let tree {
                    HTML.div(["id": listID]) {
                        tree.list(topics: treeTopics(navigation.roots))
                    }
                } else {
                    HTML.ul(["id": listID]) {
                        renderRoots(
                            navigation.roots
                        )
                    }
                }
            }
        ]

        if drawer {
            body.append(drawerNode())
        }

        return .body(
            body,
            stylesheets: includeStyles ? [Self.stylesheet()] : []
        )
    }

    /// A modal `<dialog>`: focus moves in, Esc and a click outside close
    /// it, focus returns to the menu button (or to the section a link
    /// jumped to). Rendered while closed (hidden, off-screen) so it slides.
    private func drawerNode() -> any HTMLNode {
        let block = Self.drawerBlock
        let titleID = "\(drawerID)-title"

        return HTML.el(
            .dialog,
            [
                "id": drawerID,
                "class": block,
                "aria-labelledby": titleID,
                "closedby": "any",
                "data-docs-mobile-menu-target": "",
                "data-docs-mobile-menu-desktop-open": "false"
            ]
        ) {
            HTML.button(
                [
                    "type": "button",
                    "class": "\(block)__close",
                    "aria-label": closeLabel,
                    "data-docs-mobile-menu-close": ""
                ]
            ) {
                HTML.span(["aria-hidden": "true"]) { HTML.text("×") }
            }

            HTML.nav(
                [
                    "class": tree == nil ? "\(Self.block) \(Self.block)--drawer" : "\(Self.block) \(Self.block)--drawer \(Self.block)--tree",
                    "aria-labelledby": titleID,
                    "data-wc-docs-toc": drawerID
                ]
            ) {
                HTML.p(["id": titleID, "class": "\(Self.block)__title"]) {
                    HTML.text(title)
                }

                if let tree {
                    tree.list(topics: treeTopics(navigation.roots))
                } else {
                    HTML.ul {
                        renderRoots(
                            navigation.roots
                        )
                    }
                }
            }
        }
    }

    /// The page's topics as the tree nests them: plain links (the scroll
    /// spy marks the one being read), no group labels.
    private func treeTopics(
        _ nodes: [NavigationNode]
    ) -> HTMLFragment {
        nodes.flatMap { node -> HTMLFragment in
            guard let path = node.path else { return treeTopics(node.children) }
            return [
                HTML.li {
                    link(label: node.label, href: path)
                    if node.hasChildren {
                        HTML.ul(["role": "list"]) { treeTopics(node.children) }
                    }
                }
            ]
        }
    }

    private func renderRoots(
        _ nodes: [NavigationNode]
    ) -> HTMLFragment {
        nodes.map { node in
            renderCategory(node)
        }
    }

    private func renderCategory(
        _ node: NavigationNode
    ) -> any HTMLNode {
        let hasChildren = node.hasChildren

        var attrs: HTMLAttribute = [
            "class": node.path == nil ? "toc-category" : "toc-category toc-category--linked",
            "data-toc-category": node.label.lowercased()
        ]

        if hasChildren && nodeContainsSelected(node) {
            attrs.merge([
                "data-expanded": "true"
            ])
        }

        return HTML.el(
            .li,
            attrs
        ) {
            // a group label, not a heading: the TOC comes before the `<h1>`
            HTML.span(["class": "toc-category__title"]) {
                if let path = node.path {
                    link(
                        label: node.label,
                        href: path
                    )
                } else {
                    HTML.text(node.label)
                }
            }

            if hasChildren {
                HTML.el(.ul) {
                    renderNodes(node.children)
                }
            }
        }
    }

    private func renderNodes(
        _ nodes: [NavigationNode]
    ) -> HTMLFragment {
        nodes.map { node in
            renderNode(node)
        }
    }

    private func renderNode(
        _ node: NavigationNode
    ) -> any HTMLNode {
        let hasChildren = node.hasChildren
        let expanded = hasChildren && nodeContainsSelected(node)

        return HTML.el(
            .li,
            expanded ? ["class": "expanded"] : [:]
        ) {
            if let path = node.path {
                link(
                    label: node.label,
                    href: path
                )
            } else {
                HTML.span {
                    HTML.text(node.label)
                }
            }

            if hasChildren {
                HTML.el(.ul, ["class": "submenu"]) {
                    renderNodes(node.children)
                }
            }
        }
    }

    private func link(
        label: String,
        href: String
    ) -> any HTMLNode {
        var attrs: HTMLAttribute = [
            "data-docs-spy-link": href
        ]

        if isSelected(href) {
            attrs.merge([
                "class": "selected-item",
                "aria-current": "location"
            ])
        }

        return HTML.a(href, attrs) {
            HTML.text(label)
        }
    }

    private func nodeContainsSelected(
        _ node: NavigationNode
    ) -> Bool {
        if let path = node.path, isSelected(path) {
            return true
        }

        return node.children.contains { child in
            nodeContainsSelected(child)
        }
    }

    private func isSelected(
        _ href: String
    ) -> Bool {
        guard let currentHref else {
            return false
        }

        return href == currentHref
    }

    public static func stylesheet() -> CSSStyleSheet {
        CSSStyleSheet(
            rules: [
                CSS.rule(
                    ".\(block)",
                    CSS.decl("position", "sticky"),
                    CSS.decl("align-self", "start"),
                    CSS.decl("box-sizing", "border-box"),
                    CSS.decl("padding", "24px 18px"),
                    CSS.decl("border-right", "1px solid var(--wc-color-border-subtle, var(--border-color))"),
                    CSS.decl("background", "var(--wc-color-surface, var(--background-color))"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                    CSS.decl("overflow-y", "auto")
                ),

                CSS.rule(
                    ".\(block) ul",
                    CSS.decl("list-style", "none"),
                    CSS.decl("padding-left", "0")
                ),

                CSS.rule(
                    ".\(block) li",
                    CSS.decl("margin", "6px 0")
                ),

                CSS.rule(
                    ".\(block)__title",
                    CSS.decl("margin", "0 0 1em"),
                    CSS.decl("font-weight", "700"),
                    CSS.decl("font-size", ".8rem"),
                    CSS.decl("letter-spacing", ".1em"),
                    CSS.decl("text-transform", "uppercase"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))")
                ),

                CSS.rule(
                    ".\(block) .toc-category__title",
                    CSS.decl("display", "block"),
                    CSS.decl("font-weight", "700"),
                    CSS.decl("font-size", ".84rem"),
                    CSS.decl("margin", "18px 0 8px"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))")
                ),

                CSS.rule(
                    ".\(block) a",
                    CSS.decl("display", "block"),
                    CSS.decl("border-radius", "8px"),
                    CSS.decl("padding", "6px 8px"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))"),
                    CSS.decl("text-decoration", "none"),
                    CSS.decl("font-size", ".88rem"),
                    CSS.decl("scroll-margin-top", "var(--wc-docs-sticky-offset, 112px)")
                ),

                CSS.rule(
                    ".\(block) a:hover",
                    CSS.decl("background", "color-mix(in srgb, var(--wc-color-text, var(--text-color)) 7%, transparent)"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))")
                ),

                CSS.rule(
                    ".\(block) a[aria-current=\"location\"]",
                    CSS.decl("font-weight", "700")
                ),

                CSS.rule(
                    ".\(block) a.selected-item",
                    CSS.decl("font-weight", "700"),
                    CSS.decl("background", "color-mix(in srgb, var(--wc-color-link, var(--link-color)) 18%, transparent)"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))")
                ),

                CSS.rule(
                    ".\(block) .toc-category__title a",
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("color", "inherit"),
                    CSS.decl("text-decoration", "none")
                ),

                CSS.rule(
                    ".\(block) .toc-category__title a:hover",
                    CSS.decl("text-decoration", "none")
                ),

                CSS.rule(
                    ":root[data-theme=\"dark\"] .\(block)",
                    CSS.decl("background-color", "var(--wc-color-surface, var(--background-color))"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))")
                )
            ],
            media: [
                CSS.media(
                    "(min-width: 1201px)",
                    CSS.rule(
                        ".\(drawerBlock)",
                        CSS.decl("display", "none")
                    )
                ),

                CSS.media(
                    "(max-width: 1200px)",
                    // the sidebar leaves the page (and the tab order); the
                    // drawer takes its place
                    CSS.rule(
                        ".\(block):not(.\(block)--drawer)",
                        CSS.decl("display", "none")
                    ),

                    // stays displayed while closed (hidden, off-screen) so
                    // it slides; the overrides undo the dialog's UA box
                    CSS.rule(
                        ".\(drawerBlock)",
                        CSS.decl("display", "block"),
                        CSS.decl("position", "fixed"),
                        CSS.decl("left", "0"),
                        CSS.decl("right", "0"),
                        CSS.decl("bottom", "0"),
                        CSS.decl("top", "var(--wc-docs-sticky-offset, 112px)"),
                        CSS.decl("z-index", "997"),
                        CSS.decl("box-sizing", "border-box"),
                        CSS.decl("width", "auto"),
                        CSS.decl("height", "auto"),
                        CSS.decl("max-width", "none"),
                        CSS.decl("max-height", "none"),
                        CSS.decl("margin", "0"),
                        CSS.decl("padding", "0"),
                        CSS.decl("border", "0"),
                        CSS.decl("border-top", "1px solid var(--wc-color-border-subtle, var(--border-color))"),
                        CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                        CSS.decl("background", "var(--wc-color-surface, var(--background-color))"),
                        CSS.decl("overflow-y", "auto"),
                        CSS.decl("overscroll-behavior", "contain"),
                        CSS.decl("visibility", "hidden"),
                        CSS.decl("transform", "translateX(-100%)"),
                        CSS.decl("transition", "transform 180ms ease, visibility 0s linear 180ms"),
                        CSS.decl("will-change", "transform")
                    ),

                    CSS.rule(
                        ".\(drawerBlock)[open]",
                        CSS.decl("visibility", "visible"),
                        CSS.decl("transform", "translateX(0)"),
                        CSS.decl("transition", "transform 180ms ease, visibility 0s")
                    ),

                    // the header stays visible; a click on it lands on the
                    // backdrop and closes the drawer
                    CSS.rule(
                        ".\(drawerBlock)::backdrop",
                        CSS.decl("background", "transparent")
                    ),

                    CSS.rule(
                        ".\(block)--drawer",
                        CSS.decl("position", "static"),
                        CSS.decl("border-right", "0"),
                        CSS.decl("overflow", "visible")
                    ),

                    // for keyboard and screen readers; out of sight until focused
                    CSS.rule(
                        ".\(drawerBlock)__close",
                        CSS.decl("position", "absolute"),
                        CSS.decl("top", "8px"),
                        CSS.decl("right", "8px"),
                        CSS.decl("z-index", "1"),
                        CSS.decl("width", "34px"),
                        CSS.decl("height", "34px"),
                        CSS.decl("border", "1px solid var(--wc-color-border-subtle, var(--border-color))"),
                        CSS.decl("border-radius", "999px"),
                        CSS.decl("background", "var(--wc-color-surface, var(--background-color))"),
                        CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                        CSS.decl("font", "inherit"),
                        CSS.decl("font-size", "1.2rem"),
                        CSS.decl("line-height", "1"),
                        CSS.decl("cursor", "pointer"),
                        CSS.decl("clip-path", "inset(50%)")
                    ),

                    CSS.rule(
                        ".\(drawerBlock)__close:focus-visible",
                        CSS.decl("clip-path", "none")
                    )
                ),

                CSS.media(
                    "(max-width: 1200px) and (prefers-reduced-motion: reduce)",
                    CSS.rule(
                        ".\(drawerBlock), .\(drawerBlock)[open]",
                        CSS.decl("transition", "none")
                    )
                )
            ]
        )
    }
}
