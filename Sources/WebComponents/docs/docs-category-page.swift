import Constructors
import CSS
import HTML
import JS

public struct DocsCategoryPage: ReusableComponent {
    public let knowledgeBase: DocsKnowledgeBase
    public let category: DocsCategory
    public let categoryNavCategories: [DocsCategory]?
    public let mode: DocsCategoryContentMode
    public let header: @Sendable () -> HTMLFragment
    public let currentHref: String?
    public let lexicon: DocsLexicon
    public let definitionRelatedLinks: DocsDefinitionRelatedLinkProvider
    /// The docs' own theme script; off when the site runs the theme's
    /// toggle (`ThemeToggle`) instead.
    public let themeScript: Bool
    /// The site's tree in the contents sidebar.
    public let tree: DocsSiteTree?
    /// The chapter's history, newest first (Revisies after the references).
    public let revisions: [DocsRevision]

    public init(
        knowledgeBase: DocsKnowledgeBase,
        category: DocsCategory,
        categoryNavCategories: [DocsCategory]? = nil,
        mode: DocsCategoryContentMode = .scrollDocument,
        currentHref: String? = nil,
        lexicon: DocsLexicon = .english,
        definitionRelatedLinks: @escaping DocsDefinitionRelatedLinkProvider = { _, _ in [] },
        themeScript: Bool = true,
        tree: DocsSiteTree? = nil,
        revisions: [DocsRevision] = [],
        header: @escaping @Sendable () -> HTMLFragment
    ) {
        self.tree = tree
        self.revisions = revisions
        self.knowledgeBase = knowledgeBase
        self.category = category
        self.categoryNavCategories = categoryNavCategories
        self.mode = mode
        self.currentHref = currentHref
        self.lexicon = lexicon
        self.definitionRelatedLinks = definitionRelatedLinks
        self.themeScript = themeScript
        self.header = header
    }

    public var nodes: ReusableComponentNodes {
        let siblings = categoryNavCategories ?? knowledgeBase.categories
        // with the site's tree the siblings are in the sidebar: no row of
        // them on top, previous and next at the end instead
        let navNodes = tree != nil ? ReusableComponentNodes() : DocsCategoryNav(
            categories: categoryNavCategories
                ?? knowledgeBase.categories,
            activeID: category.id,
            ariaLabel: lexicon.categoryNavAriaLabel,
            includeStyles: false
        ).nodes

        let paneNodes = DocsCategoryPane(
            category: category,
            mode: mode,
            surface: .page,
            currentHref: currentHref,
            lexicon: lexicon,
            definitionRelatedLinks: definitionRelatedLinks,
            includeReferences: true,
            includeStyles: true,
            includeScript: true,
            tree: tree,
            after: [
                DocsRevisionList(
                    revisions,
                    words: lexicon.reading.revisions,
                    topicTitles: Dictionary(category.sections.flatMap(\.items).map { ($0.id, $0.title) }, uniquingKeysWith: { first, _ in first })
                ).element,
            ] + (tree == nil ? [] : [DocsSiblingLinks.around(category, in: siblings, lexicon: lexicon).element]),
            lastRevision: revisions.first
        ).nodes

        let body: HTMLFragment = [
            HTML.div(
                [
                    "class": "layout docs-category-layout wc-docs-category-page",
                    "data-wc-docs-category-page": category.id
                ]
            ) {
                DocsSkipLink(lexicon: lexicon, includeStyles: false).nodes.body
                header()
                navNodes.body
                paneNodes.body
            }
        ]

        return .init(
            head: navNodes.head + paneNodes.head,
            body: body,
            stylesheets: [
                DocsShell.stylesheet(),
                DocsSkipLink.stylesheet(),
                DocsCategoryNav.stylesheet(),
                Self.stylesheet()
            ]
                + navNodes.stylesheets
                + paneNodes.stylesheets,
            scripts: (themeScript ? DocsThemeScript().nodes.scripts : [])
                + DocsCategoryNavScript().nodes.scripts
                + navNodes.scripts
                + paneNodes.scripts
        )
    }

    public static func stylesheet() -> CSSStyleSheet {
        CSSStyleSheet(
            rules: [
                CSS.rule(
                    ".wc-docs-category-page",
                    CSS.decl("--wc-docs-header-height", "60px"),
                    CSS.decl(
                        "--wc-docs-project-context-height",
                        "44px"
                    ),
                    CSS.decl(
                        "--wc-docs-category-nav-height",
                        "66px"
                    ),
                    CSS.decl(
                        "--wc-docs-category-nav-top",
                        "calc(var(--wc-docs-header-height) + var(--wc-docs-project-context-height))"
                    ),
                    CSS.decl(
                        "--wc-docs-sticky-offset",
                        "calc(var(--wc-docs-category-nav-top) + var(--wc-docs-category-nav-height))"
                    ),
                    CSS.decl(
                        "background",
                        "var(--wc-color-surface, var(--background-color))"
                    ),
                    CSS.decl(
                        "color",
                        "var(--wc-color-text, var(--text-color))"
                    )
                ),

                CSS.rule(
                    ".wc-docs-category-page .docs-project-context-nav",
                    CSS.decl(
                        "top",
                        "var(--wc-docs-header-height)"
                    ),
                    CSS.decl("z-index", "999")
                ),

                CSS.rule(
                    ".wc-docs-category-page .docs-category-nav",
                    CSS.decl(
                        "top",
                        "var(--wc-docs-category-nav-top)"
                    ),
                    CSS.decl("z-index", "998")
                ),

                CSS.rule(
                    ".wc-docs-category-page nav#toc",
                    CSS.decl(
                        "top",
                        "var(--wc-docs-sticky-offset)"
                    ),
                    CSS.decl(
                        "height",
                        "calc(100dvh - var(--wc-docs-sticky-offset))"
                    )
                ),

                CSS.rule(
                    ".wc-docs-category-page #content",
                    CSS.decl("min-width", "0")
                ),

                CSS.rule(
                    ".wc-docs-category-page [data-docs-section]",
                    CSS.decl(
                        "scroll-margin-top",
                        "calc(var(--wc-docs-sticky-offset) + 24px)"
                    )
                )
            ],

            media: [
                CSS.media(
                    "(max-width: 720px)",

                    CSS.rule(
                        ".wc-docs-category-page",
                        CSS.decl(
                            "--wc-docs-category-nav-height",
                            "46px"
                        )
                    )
                )
            ]
        )
    }
}
