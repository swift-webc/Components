import Constructors
import CSS
import HTML

public struct DocsProjectContextNav: SelectableComponent {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-docs-project-context-nav"

    public let site: DocsSite
    public let context: DocsNavigationContext
    public let lexicon: DocsLexicon
    public let switcherLinks: [DocsNavigationCrumb]?
    /// Origin for relative links (`https://docs.example.org`), when the nav
    /// is shown on another site (an embedded preview); nil keeps them
    /// relative.
    public let origin: String?
    public let includeStyles: Bool
    /// The parts switcher beside the trail; off when the site tree lists
    /// every part (`DocsSiteTree`).
    public let showsSwitcher: Bool

    public init(
        site: DocsSite,
        context: DocsNavigationContext,
        lexicon: DocsLexicon = .english,
        switcherLinks: [DocsNavigationCrumb]? = nil,
        origin: String? = nil,
        includeStyles: Bool = true,
        switcher: Bool = true
    ) {
        self.showsSwitcher = switcher
        self.site = site
        self.context = context
        self.lexicon = lexicon
        self.switcherLinks = switcherLinks
        self.origin = origin
        self.includeStyles = includeStyles
    }

    public var nodes: ReusableComponentNodes {
        .body(
            [
                HTML.nav(
                    [
                        "class": "docs-project-context-nav \(Self.block)",
                        "aria-label": lexicon.docsContextAriaLabel
                    ]
                ) {
                    HTML.div(["class": "\(Self.block)__inner"]) {
                        breadcrumbs()

                        if !showsSwitcher {
                            // the tree has it
                        } else if effectiveSwitcherLinks.count > 1 {
                            switcher()
                        } else if let project = context.activeProject(in: site) {
                            HTML.a(
                                resolved(project.href),
                                ["class": "\(Self.block)__project-home"]
                            ) {
                                HTML.text(lexicon.projectHome)
                            }
                        }
                    }
                }
            ],
            stylesheets: includeStyles ? [Self.stylesheet()] : [],
            scripts: effectiveSwitcherLinks.count > 1 ? DocsProjectContextNavScript().nodes.scripts : []
        )
    }

    /// A root-relative href on `origin`; absolute and special hrefs as given.
    private func resolved(
        _ href: String
    ) -> String {
        guard let origin, !origin.isEmpty, href.hasPrefix("/"), !href.hasPrefix("//") else {
            return href
        }
        return (origin.hasSuffix("/") ? String(origin.dropLast()) : origin) + href
    }

    private var effectiveSwitcherLinks: [DocsNavigationCrumb] {
        if let switcherLinks {
            return switcherLinks
        }

        return site.projects.map { project in
            DocsNavigationCrumb(
                label: project.label,
                href: project.href,
                isCurrent: project.id == context.activeProjectID
            )
        }
    }

    private var activeSwitcherLink: DocsNavigationCrumb? {
        effectiveSwitcherLinks.first { link in
            link.isCurrent
        }
    }

    private func breadcrumbs() -> any HTMLNode {
        let project = context.activeProject(in: site)
        let category = context.activeCategory(in: site)

        return HTML.div(["class": "\(Self.block)__breadcrumbs"]) {
            breadcrumbCrumb(
                label: lexicon.allDocs,
                href: site.homeHref
            )

            for crumb in context.parentBreadcrumbs {
                separator()

                breadcrumbCrumb(
                    label: crumb.label,
                    href: crumb.href,
                    isCurrent: crumb.isCurrent
                )
            }

            if let project {
                separator()

                breadcrumbCrumb(
                    label: project.label,
                    href: project.href,
                    isCurrent: category == nil && context.extraBreadcrumbs.isEmpty
                )
            }

            if let category {
                separator()

                breadcrumbCrumb(
                    label: category.label,
                    href: category.href,
                    isCurrent: context.extraBreadcrumbs.isEmpty
                )
            }

            for crumb in context.extraBreadcrumbs {
                separator()

                breadcrumbCrumb(
                    label: crumb.label,
                    href: crumb.href,
                    isCurrent: crumb.isCurrent
                )
            }
        }
    }

    private func breadcrumbCrumb(
        label: String,
        href: String? = nil,
        isCurrent: Bool = false
    ) -> any HTMLNode {
        let attributes: HTMLAttribute = {
            if isCurrent {
                return [
                    "class": "\(Self.block)__crumb \(Self.block)__crumb--active",
                    "aria-current": "page"
                ]
            }

            return [
                "class": "\(Self.block)__crumb"
            ]
        }()

        if let href, !href.isEmpty {
            return HTML.a(
                resolved(href),
                attributes
            ) {
                HTML.text(label)
            }
        }

        return HTML.span(attributes) {
            HTML.text(label)
        }
    }

    private func separator() -> any HTMLNode {
        HTML.span(["class": "\(Self.block)__separator", "aria-hidden": "true"]) {
            HTML.text("/")
        }
    }

    /// The projects menu: a `popover` its button opens
    /// (`popovertarget`), so Esc and a click outside close it and focus
    /// returns to the button. `DocsProjectContextNavScript` places it under
    /// the button.
    private func switcher() -> any HTMLNode {
        let menuID = "\(Self.block)-menu-\(context.activeProjectID ?? "site")"

        return HTML.div(["class": "\(Self.block)__switcher"]) {
            HTML.button(
                [
                    "type": "button",
                    "class": "\(Self.block)__toggle",
                    "popovertarget": menuID
                ]
            ) {
                HTML.span(["class": "\(Self.block)__toggle-label"]) {
                    HTML.text(
                        activeSwitcherLink?.label
                            ?? context.activeProject(in: site)?.label
                            ?? lexicon.projects
                    )
                }
            }

            HTML.div(
                [
                    "id": menuID,
                    "class": "\(Self.block)__menu",
                    "popover": "auto",
                    "data-docs-project-menu": ""
                ]
            ) {
                for link in effectiveSwitcherLinks {
                    switcherLink(link)
                }
            }
        }
    }

    private func switcherLink(
        _ link: DocsNavigationCrumb
    ) -> any HTMLNode {
        let attrs: HTMLAttribute = {
            if link.isCurrent {
                return [
                    "class": "\(Self.block)__project-link \(Self.block)__project-link--active",
                    "aria-current": "page"
                ]
            }

            return [
                "class": "\(Self.block)__project-link"
            ]
        }()

        return HTML.a(
            link.href.map(resolved) ?? "#",
            attrs
        ) {
            HTML.span(["class": "\(Self.block)__project-label"]) {
                HTML.text(link.label)
            }
        }
    }

    public static func stylesheet() -> CSSStyleSheet {
        CSSStyleSheet(
            rules: [
                CSS.rule(
                    ".\(block)",
                    CSS.decl("position", "sticky"),
                    CSS.decl("top", "var(--wc-docs-header-height, 60px)"),
                    CSS.decl("z-index", "999"),
                    CSS.decl("height", "44px"),
                    CSS.decl("box-sizing", "border-box"),
                    CSS.decl("border-bottom", "1px solid var(--wc-color-border-subtle, var(--border-color))"),
                    CSS.decl("background", "var(--header-bg-color, var(--wc-color-surface, var(--background-color)))"),
                    CSS.decl("backdrop-filter", "blur(16px)")
                ),

                CSS.rule(
                    ".\(block)__inner",
                    CSS.decl("width", "min(1180px, calc(100% - 32px))"),
                    CSS.decl("height", "44px"),
                    CSS.decl("margin", "0 auto"),
                    CSS.decl("display", "flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("justify-content", "space-between"),
                    CSS.decl("gap", "18px"),
                    CSS.decl("box-sizing", "border-box")
                ),

                CSS.rule(
                    ".\(block)__breadcrumbs",
                    CSS.decl("display", "flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "8px"),
                    CSS.decl("min-width", "0"),
                    CSS.decl("font-size", ".84rem"),
                    CSS.decl("font-weight", "650")
                ),

                CSS.rule(
                    ".\(block)__crumb",
                    CSS.decl("display", "block"),
                    CSS.decl("min-width", "0"),
                    CSS.decl("max-width", "220px"),
                    CSS.decl("overflow", "hidden"),
                    CSS.decl("text-overflow", "ellipsis"),
                    CSS.decl("white-space", "nowrap"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))"),
                    CSS.decl("text-decoration", "none")
                ),

                // CSS.rule(
                //     ".\(block)__crumb",
                //     CSS.decl("display", "inline-flex"),
                //     CSS.decl("align-items", "center"),
                //     CSS.decl("min-width", "0"),
                //     CSS.decl("max-width", "220px"),
                //     CSS.decl("overflow", "hidden"),
                //     CSS.decl("text-overflow", "ellipsis"),
                //     CSS.decl("white-space", "nowrap"),
                //     CSS.decl("color", "var(--muted-text-color)"),
                //     CSS.decl("text-decoration", "none")
                // ),

                CSS.rule(
                    ".\(block)__crumb:hover",
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                    CSS.decl("text-decoration", "none")
                ),

                CSS.rule(
                    ".\(block)__crumb--active",
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))")
                ),

                CSS.rule(
                    ".\(block)__separator",
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))")
                ),

                CSS.rule(
                    ".\(block)__project-home",
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("height", "30px"),
                    CSS.decl("padding", "0 10px"),
                    CSS.decl("border", "1px solid var(--wc-color-border-subtle, var(--border-color))"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                    CSS.decl("text-decoration", "none"),
                    CSS.decl("font-size", ".82rem"),
                    CSS.decl("font-weight", "650")
                ),

                CSS.rule(
                    ".\(block)__project-home:hover",
                    CSS.decl("background", "color-mix(in srgb, var(--wc-color-text, var(--text-color)) 7%, transparent)"),
                    CSS.decl("text-decoration", "none")
                ),

                CSS.rule(
                    ".\(block)__switcher",
                    CSS.decl("position", "relative"),
                    CSS.decl("flex", "0 0 auto")
                ),

                CSS.rule(
                    ".\(block)__toggle",
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("height", "30px"),
                    CSS.decl("padding", "0 10px"),
                    CSS.decl("border", "1px solid var(--wc-color-border-subtle, var(--border-color))"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("background", "transparent"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                    CSS.decl("cursor", "pointer"),
                    CSS.decl("font", "inherit"),
                    CSS.decl("font-size", ".82rem"),
                    CSS.decl("font-weight", "650")
                ),

                CSS.rule(
                    ".\(block)__toggle:focus-visible",
                    CSS.decl("outline", "2px solid var(--wc-color-text, var(--text-color))"),
                    CSS.decl("outline-offset", "2px")
                ),

                CSS.rule(
                    ".\(block)__toggle::after",
                    CSS.decl("content", "\"⌄\" / \"\""),
                    CSS.decl("margin-left", "8px"),
                    CSS.decl("font-size", ".72rem"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))")
                ),

                // a popover in the top layer; the script places it under
                // its button (`top`, `right`)
                CSS.rule(
                    ".\(block)__menu",
                    CSS.decl("position", "fixed"),
                    CSS.decl("inset", "auto"),
                    CSS.decl("margin", "8px 0 0"),
                    CSS.decl("box-sizing", "border-box"),
                    CSS.decl("width", "min(360px, calc(100vw - 32px))"),
                    CSS.decl("padding", "8px"),
                    CSS.decl("border", "1px solid var(--wc-color-border-subtle, var(--border-color))"),
                    CSS.decl("border-radius", "16px"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                    CSS.decl("background", "var(--wc-color-surface-raised, var(--surface-color, var(--background-color)))"),
                    CSS.decl("box-shadow", "0 18px 44px rgba(0, 0, 0, .16)")
                ),

                CSS.rule(
                    ".\(block)__project-link",
                    CSS.decl("display", "block"),
                    CSS.decl("padding", "12px"),
                    CSS.decl("border-radius", "12px"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                    CSS.decl("text-decoration", "none")
                ),

                CSS.rule(
                    ".\(block)__project-link:hover",
                    CSS.decl("background", "color-mix(in srgb, var(--wc-color-text, var(--text-color)) 7%, transparent)"),
                    CSS.decl("text-decoration", "none")
                ),

                CSS.rule(
                    ".\(block)__project-link--active",
                    CSS.decl("background", "color-mix(in srgb, var(--wc-color-text, var(--text-color)) 9%, transparent)")
                ),

                CSS.rule(
                    ".\(block)__project-label",
                    CSS.decl("display", "block"),
                    CSS.decl("font-weight", "750"),
                    CSS.decl("line-height", "1.2")
                ),

                CSS.rule(
                    ".\(block)__project-description",
                    CSS.decl("display", "block"),
                    CSS.decl("margin-top", "4px"),
                    CSS.decl("font-size", ".78rem"),
                    CSS.decl("line-height", "1.35"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))")
                )
            ],
            media: [
                CSS.media(
                    "(max-width: 720px)",
                    CSS.rule(
                        ".\(block)__inner",
                        CSS.decl("width", "calc(100% - 20px)")
                    ),
                    CSS.rule(
                        ".\(block)__project-home",
                        CSS.decl("display", "none")
                    ),
                    CSS.rule(
                        ".\(block)__crumb",
                        CSS.decl("max-width", "142px")
                    )
                )
            ]
        )
    }
}
