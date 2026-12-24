import Constructors
import CSS
import HTML
import JS

public enum DocsCategoryContentMode: Sendable {
    case scrollDocument
    case definitionsIndex
}

public struct DocsCategoryPane: ReusableComponent {
    public enum Surface: Sendable {
        case page
        case embedded(id: String)
    }

    public let category: DocsCategory
    public let mode: DocsCategoryContentMode
    public let surface: Surface
    public let currentHref: String?
    public let lexicon: DocsLexicon
    public let definitionRelatedLinks: DocsDefinitionRelatedLinkProvider
    public let includeReferences: Bool
    public let includeStyles: Bool
    public let includeScript: Bool
    /// The site's tree for the contents sidebar (`DocsScopedTOC.tree`).
    public let tree: DocsSiteTree?
    /// After the chapter, inside its article (revisions, previous and next).
    public let after: HTMLFragment
    public let lastRevision: DocsRevision?

    public init(
        category: DocsCategory,
        mode: DocsCategoryContentMode = .scrollDocument,
        surface: Surface = .page,
        currentHref: String? = nil,
        lexicon: DocsLexicon = .english,
        definitionRelatedLinks: @escaping DocsDefinitionRelatedLinkProvider = { _, _ in [] },
        includeReferences: Bool = true,
        includeStyles: Bool = true,
        includeScript: Bool = true,
        tree: DocsSiteTree? = nil,
        after: HTMLFragment = [],
        lastRevision: DocsRevision? = nil
    ) {
        self.tree = tree
        self.after = after
        self.lastRevision = lastRevision
        self.category = category
        self.mode = mode
        self.surface = surface
        self.currentHref = currentHref
        self.lexicon = lexicon
        self.definitionRelatedLinks = definitionRelatedLinks
        self.includeReferences = includeReferences
        self.includeStyles = includeStyles
        self.includeScript = includeScript
    }

    public var nodes: ReusableComponentNodes {
        let contentNodes = content()
        let tocNodes = DocsScopedTOC(
            id: tocID,
            navigation: navigation(),
            title: lexicon.tocTitle,
            currentHref: currentHref,
            drawer: embeddedID == nil,
            closeLabel: lexicon.closeNavigationLabel,
            includeStyles: false
        ).nodes

        return .init(
            head: tocNodes.head + contentNodes.head,
            body: [
                HTML.div(rootAttributes()) {
                    if let rail {
                        rail.node()
                    } else {
                        tocNodes.body
                    }
                    mainNodes(contentNodes.body)
                }
            ],
            stylesheets: stylesheets(
                content: contentNodes
            ),
            scripts: scripts(
                content: contentNodes
            )
        )
    }

    /// On a page the content is the `<main id="content">` the skip link
    /// targets; the scroll document renders its own.
    private func mainNodes(
        _ body: HTMLFragment
    ) -> HTMLFragment {
        guard embeddedID == nil,
              case .definitionsIndex = mode
        else {
            return body
        }

        return [
            HTML.main(["id": DocsSkipLink.target, "class": "docs-definitions-content"]) {
                body
            },
        ]
    }

    private var embeddedID: String? {
        switch surface {
        case .page:
            return nil

        case .embedded(let id):
            return id
        }
    }

    private var tocID: String {
        guard let embeddedID else {
            return "toc"
        }

        return "\(embeddedID)-toc"
    }

    private var documentSurface: DocsScrollDocument.Surface {
        guard let embeddedID else {
            return .page
        }

        return .embedded(
            id: "\(embeddedID)-document"
        )
    }

    private func navigation() -> NavigationStructure {
        switch mode {
        case .scrollDocument:
            return DocsScrollDocument(
                category: category,
                lexicon: lexicon,
                surface: documentSurface,
                includeReferences: includeReferences,
                includeStyles: false,
                includeScript: false
            )
            .navigation(
                includeReferencesTitle: lexicon.referencesTitle
            )

        case .definitionsIndex:
            return category.navigation
        }
    }

    private func content() -> ReusableComponentNodes {
        switch mode {
        case .scrollDocument:
            return DocsScrollDocument(
                category: category,
                lexicon: lexicon,
                surface: documentSurface,
                includeReferences: includeReferences,
                includeStyles: includeStyles,
                includeScript: includeScript,
                after: after,
                lastRevision: lastRevision
            ).nodes

        case .definitionsIndex:
            return DocsDefinitionIndex(
                category: category,
                lexicon: lexicon,
                relatedLinks: definitionRelatedLinks,
                includeStyles: includeStyles
            ).nodes
        }
    }

    /// With the site's tree, on a page: the contents are `ContentsRail`
    /// (its structure, the tree around the chapter's topics), not the
    /// sidebar list and its drawer.
    private var rail: ContentsRail? {
        guard let tree, embeddedID == nil else { return nil }
        func entries(_ nodes: [NavigationNode]) -> [(String, String)] {
            nodes.flatMap { node -> [(String, String)] in
                guard let path = node.path, path.hasPrefix("#") else { return entries(node.children) }
                return [(String(path.dropFirst()), node.label)] + entries(node.children)
            }
        }
        let found = entries(navigation().roots)
        return ContentsRail(
            label: lexicon.tocTitle,
            entries: found.enumerated().map { index, entry in
                // the references close the chapter, unnumbered
                ContentsRail.Entry(target: entry.0, number: entry.0 == "references" ? nil : "\(index + 1)", title: entry.1)
            },
            position: lexicon.reading.position,
            below: "#global-header",
            tree: tree
        )
    }

    private func rootAttributes() -> HTMLAttribute {
        switch surface {
        case .page:
            return [
                "class": rail == nil ? "container wc-docs-category-pane wc-docs-category-pane--page" : "container wc-docs-category-pane wc-docs-category-pane--page wc-docs-category-pane--rail",
                "data-wc-docs-category-pane": category.id,
                "data-docs-category-pane-surface": "page"
            ]

        case .embedded(let id):
            return [
                "id": id,
                "class": "wc-docs-category-pane wc-docs-category-pane--embedded",
                "data-wc-docs-category-pane": category.id,
                "data-docs-category-pane-surface": "embedded"
            ]
        }
    }

    private func stylesheets(
        content: ReusableComponentNodes
    ) -> [CSSStyleSheet] {
        guard includeStyles else {
            return []
        }

        var sheets: [CSSStyleSheet] = [
            DocsScopedTOC.stylesheet(),
            ContentsRail.css(),
            DocsSiteTree.stylesheet(),
            DocsSiblingLinks.stylesheet(),
            DocsRevisionList.stylesheet(),
            Self.stylesheet()
        ]

        if case .definitionsIndex = mode {
            sheets += [
                HoverPreviewLink.stylesheet(),
                DocsDefinitionCard.stylesheet()
            ]
        }

        sheets += content.stylesheets

        return sheets
    }

    private func scripts(
        content: ReusableComponentNodes
    ) -> [JSScript] {
        guard includeScript else {
            return []
        }

        var scripts: [JSScript] = []

        if case .page = surface {
            scripts += rail?.scripts ?? DocsMobileTOCMenuScript().nodes.scripts

            if case .scrollDocument = mode {
                scripts += DocsReadingPreferencesScript().nodes.scripts
            }
        }

        scripts += content.scripts

        return scripts
    }

    public static func stylesheet() -> CSSStyleSheet {
        CSSStyleSheet(
            rules: [
                CSS.rule(
                    ".wc-docs-category-pane",
                    CSS.decl("display", "grid"),
                    CSS.decl(
                        "grid-template-columns",
                        "280px minmax(0, 1fr)"
                    ),
                    CSS.decl("gap", "0"),
                    CSS.decl("width", "min(1280px, 100%)"),
                    CSS.decl("margin", "0 auto"),
                    CSS.decl("min-width", "0"),
                    CSS.decl("box-sizing", "border-box")
                ),

                CSS.rule(
                    ".wc-docs-category-pane > *",
                    CSS.decl("min-width", "0")
                ),

                // the rail beside the chapter: the column's width, room on its sides
                CSS.rule(
                    ".wc-docs-category-pane--rail > .wc-contents",
                    CSS.decl("--wc-contents-width", "auto"),
                    CSS.decl("align-self", "start"),
                    CSS.decl("margin", "16px 20px 0 var(--wc-layout-gutter, 20px)")
                ),

                CSS.rule(
                    ".wc-docs-category-pane--embedded",
                    CSS.decl("width", "100%"),
                    CSS.decl("height", "100%"),
                    CSS.decl("min-height", "0"),
                    CSS.decl("margin", "0")
                ),

                CSS.rule(
                    ".wc-docs-category-pane--embedded .wc-docs-toc",
                    CSS.decl("position", "sticky"),
                    CSS.decl("top", "0"),
                    CSS.decl("left", "auto"),
                    CSS.decl("right", "auto"),
                    CSS.decl("bottom", "auto"),
                    CSS.decl("z-index", "1"),
                    CSS.decl("width", "100%"),
                    CSS.decl("height", "100%"),
                    CSS.decl("max-height", "100%"),
                    CSS.decl("transform", "none"),
                    CSS.decl("border-top", "0")
                ),

                CSS.rule(
                    ".wc-docs-category-pane--embedded .wc-docs-scroll-document--embedded",
                    CSS.decl("min-width", "0")
                )
            ],

            media: [
                CSS.media(
                    "(max-width: 1200px)",

                    CSS.rule(
                        ".wc-docs-category-pane--page",
                        CSS.decl("display", "block"),
                        CSS.decl("width", "100%")
                    ),

                    // with the rail: its column stays until the rail folds into its bar
                    CSS.rule(
                        ".wc-docs-category-pane--page.wc-docs-category-pane--rail",
                        CSS.decl("display", "grid"),
                        CSS.decl("grid-template-columns", "250px minmax(0, 1fr)")
                    )
                ),

                CSS.media(
                    "(max-width: 959px)",

                    CSS.rule(
                        ".wc-docs-category-pane--page.wc-docs-category-pane--rail",
                        CSS.decl("display", "block")
                    ),

                    CSS.rule(
                        ".wc-docs-category-pane--rail > .wc-contents",
                        CSS.decl("margin", "8px var(--wc-layout-gutter, 16px) 0")
                    )
                ),

                CSS.media(
                    "(max-width: 760px)",

                    CSS.rule(
                        ".wc-docs-category-pane--embedded",
                        CSS.decl(
                            "grid-template-columns",
                            "minmax(0, 1fr)"
                        )
                    ),

                    CSS.rule(
                        ".wc-docs-category-pane--embedded .wc-docs-toc",
                        CSS.decl("display", "none")
                    )
                )
            ]
        )
    }
}
