import Constructors
import CSS
import HTML

public struct DocsMobileNavigationDrawer: SelectableComponent {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-docs-mobile-navigation-drawer"

    public let site: DocsSite
    public let context: DocsNavigationContext
    public let lexicon: DocsLexicon
    public let targetID: String
    public let globalNavigation: NavigationStructure?
    public let includeStyles: Bool

    public init(
        site: DocsSite,
        context: DocsNavigationContext,
        lexicon: DocsLexicon = .english,
        targetID: String? = nil,
        globalNavigation: NavigationStructure? = nil,
        includeStyles: Bool = true
    ) {
        self.site = site
        self.context = context
        self.lexicon = lexicon
        self.targetID = targetID ?? Self.targetID(for: context)
        self.globalNavigation = globalNavigation
        self.includeStyles = includeStyles
    }

    /// The site drawer's id where it isn't the contents (`toc`): the hubs,
    /// and chapters whose contents are `ContentsRail`.
    public static let siteTargetID = "docs-mobile-navigation"

    public static func targetID(
        for context: DocsNavigationContext
    ) -> String {
        switch context.surface {
        case .categoryPage:
            return "toc"

        case .siteHub,
             .projectHub:
            return "docs-mobile-navigation"
        }
    }

    /// A modal `<dialog>` (`DocsMobileTOCMenuScript` opens it with
    /// `showModal()`): focus moves in, Esc and a click outside close it,
    /// and focus returns to the menu button. It stays rendered while closed
    /// (hidden, off-screen) so it slides in and out.
    public var nodes: ReusableComponentNodes {
        let titleID = "\(targetID)-title"

        return .body(
            [
                HTML.el(
                    .dialog,
                    [
                        "id": targetID,
                        "class": "docs-mobile-navigation \(Self.block)",
                        "aria-labelledby": titleID,
                        "closedby": "any",
                        "data-docs-mobile-menu-target": "",
                        "data-docs-mobile-menu-desktop-open": "false"
                    ]
                ) {
                    HTML.button(
                        [
                            "type": "button",
                            "class": "\(Self.block)__close",
                            "aria-label": lexicon.closeNavigationLabel,
                            "data-docs-mobile-menu-close": ""
                        ]
                    ) {
                        HTML.span(["aria-hidden": "true"]) { HTML.text("×") }
                    }

                    HTML.nav(
                        [
                            "class": "\(Self.block)__inner",
                            "aria-label": lexicon.docsContextAriaLabel
                        ]
                    ) {
                        HTML.p(["class": "\(Self.block)__eyebrow"]) {
                            HTML.text(eyebrow())
                        }

                        HTML.h2(["id": titleID, "class": "\(Self.block)__title"]) {
                            HTML.text(title())
                        }

                        HTML.ul(["class": "\(Self.block)__list"]) {
                            renderNodes(navigation().roots)
                        }
                    }
                }
            ],
            stylesheets: includeStyles ? [Self.stylesheet()] : []
        )
    }

    private func eyebrow() -> String {
        switch context.surface {
        case .siteHub,
             .projectHub:
            return lexicon.projects

        case .categoryPage:
            return lexicon.tocTitle
        }
    }

    private func title() -> String {
        switch context.surface {
        case .siteHub,
             .projectHub:
            return site.title

        case .categoryPage:
            return context.activeCategory(in: site)?.label ?? lexicon.tocTitle
        }
    }

    private func navigation() -> NavigationStructure {
        switch context.surface {
        case .siteHub,
             .projectHub:
            if let globalNavigation {
                return globalNavigation
            }

            return NavigationStructure(
                roots: site.projects.map { project in
                    NavigationNode(
                        label: project.label,
                        path: project.href,
                        children: project.knowledgeBase.categories.map { category in
                            NavigationNode(
                                label: category.label,
                                path: category.href
                            )
                        }
                    )
                }
            )

        case .categoryPage:
            guard let category = context.activeCategory(in: site) else {
                return NavigationStructure(roots: [])
            }

            return category.navigation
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
        HTML.li([
            "class": node.hasChildren
                ? "\(Self.block)__item \(Self.block)__item--group"
                : "\(Self.block)__item"
        ]) {
            if let path = node.path {
                HTML.a(path, ["class": "\(Self.block)__link"]) {
                    HTML.text(node.label)
                }
            } else {
                HTML.span(["class": "\(Self.block)__label"]) {
                    HTML.text(node.label)
                }
            }

            if node.hasChildren {
                HTML.ul(["class": "\(Self.block)__sublist"]) {
                    renderNodes(node.children)
                }
            }
        }
    }

    public static func stylesheet() -> CSSStyleSheet {
        CSSStyleSheet(
            rules: [
                CSS.rule(
                    ".\(block)",
                    CSS.decl("display", "none")
                )
            ],
            media: [
                CSS.media(
                    "(max-width: 1200px)",
                    // stays displayed while closed (hidden, off-screen) so
                    // it slides; the overrides undo the dialog's UA box
                    CSS.rule(
                        ".\(block)",
                        CSS.decl("display", "block"),
                        CSS.decl("position", "fixed"),
                        CSS.decl("left", "0"),
                        CSS.decl("right", "0"),
                        CSS.decl("bottom", "0"),
                        CSS.decl("top", "calc(var(--wc-docs-header-height, 60px) + var(--wc-docs-project-context-height, 44px))"),
                        CSS.decl("z-index", "997"),
                        CSS.decl("box-sizing", "border-box"),
                        CSS.decl("width", "auto"),
                        CSS.decl("height", "auto"),
                        CSS.decl("max-width", "none"),
                        CSS.decl("max-height", "none"),
                        CSS.decl("margin", "0"),
                        CSS.decl("padding", "22px"),
                        CSS.decl("border", "0"),
                        CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                        CSS.decl("background", "var(--wc-color-surface, var(--background-color))"),
                        CSS.decl("border-top", "1px solid var(--wc-color-border-subtle, var(--border-color))"),
                        CSS.decl("overflow-y", "auto"),
                        CSS.decl("overscroll-behavior", "contain"),
                        CSS.decl("visibility", "hidden"),
                        CSS.decl("transform", "translateX(-100%)"),
                        CSS.decl("transition", "transform 180ms ease, visibility 0s linear 180ms"),
                        CSS.decl("will-change", "transform")
                    ),

                    CSS.rule(
                        ".\(block)[open], .\(block).open",
                        CSS.decl("visibility", "visible"),
                        CSS.decl("transform", "translateX(0)"),
                        CSS.decl("transition", "transform 180ms ease, visibility 0s")
                    ),

                    // the header stays visible; a click on it lands on the
                    // backdrop and closes the drawer
                    CSS.rule(
                        ".\(block)::backdrop",
                        CSS.decl("background", "transparent")
                    ),

                    // for keyboard and screen readers; out of sight until focused
                    CSS.rule(
                        ".\(block)__close",
                        CSS.decl("position", "absolute"),
                        CSS.decl("top", "8px"),
                        CSS.decl("right", "8px"),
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
                        ".\(block)__close:focus-visible",
                        CSS.decl("clip-path", "none")
                    ),

                    CSS.rule(
                        ".\(block)__inner",
                        CSS.decl("width", "min(760px, 100%)"),
                        CSS.decl("margin", "0 auto")
                    ),

                    CSS.rule(
                        ".\(block)__eyebrow",
                        CSS.decl("margin", "0 0 8px"),
                        CSS.decl("font-size", ".76rem"),
                        CSS.decl("font-weight", "800"),
                        CSS.decl("letter-spacing", ".12em"),
                        CSS.decl("text-transform", "uppercase"),
                        CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))")
                    ),

                    CSS.rule(
                        ".\(block)__title",
                        CSS.decl("margin", "0 0 20px"),
                        CSS.decl("font-size", "1.35rem"),
                        CSS.decl("line-height", "1.1"),
                        CSS.decl("letter-spacing", "-.03em")
                    ),

                    CSS.rule(
                        ".\(block)__list, .\(block)__sublist",
                        CSS.decl("list-style", "none"),
                        CSS.decl("padding", "0"),
                        CSS.decl("margin", "0")
                    ),

                    CSS.rule(
                        ".\(block)__item",
                        CSS.decl("margin", "6px 0")
                    ),

                    CSS.rule(
                        ".\(block)__item--group",
                        CSS.decl("margin", "12px 0 18px")
                    ),

                    CSS.rule(
                        ".\(block)__link, .\(block)__label",
                        CSS.decl("display", "block"),
                        CSS.decl("box-sizing", "border-box"),
                        CSS.decl("border-radius", "10px"),
                        CSS.decl("padding", "8px 10px"),
                        CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                        CSS.decl("text-decoration", "none"),
                        CSS.decl("font-weight", "700")
                    ),

                    CSS.rule(
                        ".\(block)__link:hover",
                        CSS.decl("background", "color-mix(in srgb, var(--wc-color-text, var(--text-color)) 8%, transparent)")
                    ),

                    CSS.rule(
                        ".\(block)__sublist",
                        CSS.decl("margin", "4px 0 0 12px"),
                        CSS.decl("padding-left", "10px"),
                        CSS.decl("border-left", "1px solid var(--wc-color-border-subtle, var(--border-color))")
                    ),

                    CSS.rule(
                        ".\(block)__sublist .\(block)__link",
                        CSS.decl("font-weight", "600"),
                        CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))")
                    )
                )
            ]
        )
    }
}
