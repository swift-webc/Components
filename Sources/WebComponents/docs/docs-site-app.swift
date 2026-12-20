import Constructors
import DSL
import CSS
import JS
import HTML
import Primitives

public extension DocsSite {
    /// A page the docs model declares by itself: the site's home, a
    /// project's hub, or one of its categories.
    enum Route:
        Sendable
    {
        case home
        case project(DocsProject)
        case category(DocsProject, DocsCategory)
    }

    /// Every route the model declares, home first, then each project
    /// followed by its categories.
    var routes: [Route] {
        [.home] + projects.flatMap { project in
            [.project(project)] + project.knowledgeBase.categories.map { category in
                .category(project, category)
            }
        }
    }

    /// The route whose href is `href` (trailing slash and case of the
    /// slash ignored), or nil when the model doesn't declare it.
    func route(
        href: String
    ) -> Route? {
        let key = Self.normalized(href)
        return routes.first { Self.normalized($0.href(in: self)) == key }
    }

    private static func normalized(
        _ href: String
    ) -> String {
        var value = href
        if !value.hasPrefix("/") { value = "/" + value }
        if !value.hasSuffix("/") { value += "/" }
        return value
    }
}

public extension DocsSite.Route {
    func href(
        in site: DocsSite
    ) -> String {
        switch self {
        case .home:
            return site.homeHref
        case .project(let project):
            return project.href
        case .category(_, let category):
            return category.href
        }
    }

    var project: DocsProject? {
        switch self {
        case .home:
            return nil
        case .project(let project), .category(let project, _):
            return project
        }
    }
}

public extension DocsSite {
    /// The docs app: one shell (header, context navigation, an optional
    /// drawer and footer) around the home hub, the project hubs and the
    /// category pages, routed from the model. A site supplies its look and
    /// copy through `Hub` and `Chrome`, and renders its own extra pages
    /// inside the same shell with `shell(_:context:content:)`.
    struct App:
        ReusableComponent
    {
        public struct Hub:
            Sendable
        {
            public var title: String
            public var lead: String
            public var eyebrow: String?
            public var searchPlaceholder: String?
            /// Projects listed on the home hub; nil lists every project.
            public var projects: [DocsProject]?
            public var afterGrid: @Sendable () -> HTMLFragment
            /// A project hub's search placeholder; nil uses the lexicon's.
            public var projectSearchPlaceholder: @Sendable (DocsProject) -> String?
            /// The hubs' own search fields; off when the header searches
            /// the site (`DocsSite.Search`).
            public var search: Bool
            /// The home as a featured page beside the site's tree
            /// (`DocsHome`); nil keeps the project hub.
            public var home: (@Sendable () -> DocsHome)?

            public init(
                title: String,
                lead: String,
                eyebrow: String? = nil,
                searchPlaceholder: String? = nil,
                projects: [DocsProject]? = nil,
                afterGrid: @escaping @Sendable () -> HTMLFragment = { [] },
                projectSearchPlaceholder: @escaping @Sendable (DocsProject) -> String? = { _ in nil },
                search: Bool = true,
                home: (@Sendable () -> DocsHome)? = nil
            ) {
                self.search = search
                self.home = home
                self.title = title
                self.lead = lead
                self.eyebrow = eyebrow
                self.searchPlaceholder = searchPlaceholder
                self.projects = projects
                self.afterGrid = afterGrid
                self.projectSearchPlaceholder = projectSearchPlaceholder
            }
        }

        public struct Chrome:
            Sendable
        {
            /// The app's block class (`<prefix>-docs-app`); shells add
            /// `--project-hub`, `--hub` or a page's own modifier.
            public var block: String
            public var header: @Sendable (DocsNavigationContext) -> HTMLFragment
            /// Breadcrumbs above a project (a grouping plane, say).
            public var parentBreadcrumbs: @Sendable (DocsProject) -> [DocsNavigationCrumb]
            /// The context navigation's switcher; nil shows the projects.
            public var switcherLinks: @Sendable (DocsNavigationContext) -> [DocsNavigationCrumb]?
            /// The mobile drawer's global navigation; no drawer when nil.
            public var drawer: (@Sendable (DocsNavigationContext) -> NavigationStructure?)?
            /// Rendered at the end of every shell; the shell gets
            /// `--with-footer` when set.
            public var footer: (@Sendable () -> ReusableComponentNodes)?
            public var categoryMode: @Sendable (DocsProject, DocsCategory) -> DocsCategoryContentMode
            public var definitionRelatedLinks: DocsDefinitionRelatedLinkProvider
            /// The theme's toggle: its head script and script replace the
            /// docs' own (`DocsThemeScript`), and the header shows it when
            /// the site passes it to `DocsSite.Header`.
            public var themeToggle: ThemeToggle?
            /// The site's theme (`Theme.Language.….tokens()`): with it the
            /// app brings the theme sheet under `appearance`, docs' own
            /// variables on the theme's roles (`DocsSite.themeBridge`), the
            /// chrome (`DocsSite.chromeStylesheet(header:)` on
            /// `headerBlock`) and, unless given, the theme's toggle.
            public var theme: Theme.Tokens?
            public var appearance: ThemeAppearance
            /// The header's BEM block (`DocsSite.Header.block`), for the chrome.
            public var headerBlock: String?
            /// The site's tree for a page (`DocsSiteTree`): with it a
            /// chapter's sidebar is the tree with the chapter's topics
            /// nested, the parts switcher and the row of sibling chapters
            /// go, previous and next close the chapter.
            public var siteTree: (@Sendable (DocsNavigationContext) -> DocsSiteTree?)?
            /// A chapter's history, newest first (`DocsRevision.history`).
            public var revisions: (@Sendable (DocsCategory) -> [DocsRevision])?
            /// Chapter pages remember where the reader stopped, for the
            /// home's "continue" (`DocsReadingMemory`).
            public var readingMemory: DocsReadingMemory?

            public init(
                block: String,
                header: @escaping @Sendable (DocsNavigationContext) -> HTMLFragment,
                parentBreadcrumbs: @escaping @Sendable (DocsProject) -> [DocsNavigationCrumb] = { _ in [] },
                switcherLinks: @escaping @Sendable (DocsNavigationContext) -> [DocsNavigationCrumb]? = { _ in nil },
                drawer: (@Sendable (DocsNavigationContext) -> NavigationStructure?)? = nil,
                footer: (@Sendable () -> ReusableComponentNodes)? = nil,
                categoryMode: @escaping @Sendable (DocsProject, DocsCategory) -> DocsCategoryContentMode = { _, _ in .scrollDocument },
                definitionRelatedLinks: @escaping DocsDefinitionRelatedLinkProvider = { _, _ in [] },
                themeToggle: ThemeToggle? = nil,
                theme: Theme.Tokens? = nil,
                appearance: ThemeAppearance = .selectable(key: "theme"),
                headerBlock: String? = nil,
                siteTree: (@Sendable (DocsNavigationContext) -> DocsSiteTree?)? = nil,
                revisions: (@Sendable (DocsCategory) -> [DocsRevision])? = nil,
                readingMemory: DocsReadingMemory? = nil
            ) {
                self.siteTree = siteTree
                self.revisions = revisions
                self.readingMemory = readingMemory
                self.block = block
                self.header = header
                self.parentBreadcrumbs = parentBreadcrumbs
                self.switcherLinks = switcherLinks
                self.drawer = drawer
                self.footer = footer
                self.categoryMode = categoryMode
                self.definitionRelatedLinks = definitionRelatedLinks
                self.theme = theme
                self.appearance = appearance
                self.headerBlock = headerBlock
                self.themeToggle = themeToggle ?? (theme == nil ? nil : appearance.toggle(placement: .inline, showsLabel: true))
            }
        }

        public let site: DocsSite
        public let route: Route
        public let hub: Hub
        public let chrome: Chrome
        public let lexicon: DocsLexicon

        public init(
            site: DocsSite,
            route: Route,
            hub: Hub,
            chrome: Chrome,
            lexicon: DocsLexicon = .english
        ) {
            self.site = site
            self.route = route
            self.hub = hub
            self.chrome = chrome
            self.lexicon = lexicon
        }

        public var nodes: ReusableComponentNodes {
            switch route {
            case .home:
                return home()
            case .project(let project):
                return projectHub(project)
            case .category(let project, let category):
                return categoryPage(project: project, category: category)
            }
        }

        // MARK: - Pages

        public func home() -> ReusableComponentNodes {
            if let make = hub.home {
                return shell(["home"], context: .siteHub(), content: make().nodes)
            }
            let content = DocsProjectHubPage(
                title: hub.title,
                lead: hub.lead,
                projects: hub.projects ?? site.projects,
                eyebrow: hub.eyebrow,
                searchPlaceholder: hub.searchPlaceholder,
                afterGrid: hub.afterGrid(),
                lexicon: lexicon,
                search: hub.search
            ).nodes

            return shell(
                ["project-hub"],
                context: .siteHub(),
                content: content
            )
        }

        public func projectHub(
            _ project: DocsProject
        ) -> ReusableComponentNodes {
            let content = DocsHubPage(
                knowledgeBase: project.knowledgeBase,
                title: project.label,
                lead: project.description,
                searchPlaceholder: hub.projectSearchPlaceholder(project),
                lexicon: lexicon,
                search: hub.search
            ).nodes

            return shell(
                ["hub"],
                context: .projectHub(
                    project,
                    parentBreadcrumbs: chrome.parentBreadcrumbs(project)
                ),
                content: content
            )
        }

        /// A category page. `navigationCategory` marks a different category
        /// active in the navigation (an article under its category), and
        /// `categories` narrows the category navigation.
        public func categoryPage(
            project: DocsProject,
            category: DocsCategory,
            navigationCategory: DocsCategory? = nil,
            categories: [DocsCategory]? = nil,
            extraBreadcrumbs: [DocsNavigationCrumb] = []
        ) -> ReusableComponentNodes {
            let context = DocsNavigationContext(
                surface: .categoryPage,
                activeProjectID: project.id,
                activeCategoryID: (navigationCategory ?? category).id,
                parentBreadcrumbs: chrome.parentBreadcrumbs(project),
                extraBreadcrumbs: extraBreadcrumbs
            )

            let chrome = chrome
            let navigation = contextNavigation(context)
            let tree = chrome.siteTree?(context)
            // with the tree the contents are the rail (its own bar on phones);
            // the header's menu opens the site's drawer, as on the hubs
            let drawer: ReusableComponentNodes = tree == nil ? .init() : (chrome.drawer.map { globalNavigation in
                DocsMobileNavigationDrawer(
                    site: site,
                    context: context,
                    lexicon: lexicon,
                    targetID: DocsMobileNavigationDrawer.siteTargetID,
                    globalNavigation: globalNavigation(context),
                    includeStyles: false
                ).nodes
            } ?? .init())

            let page = DocsCategoryPage(
                knowledgeBase: project.knowledgeBase,
                category: category,
                categoryNavCategories: categories,
                mode: chrome.categoryMode(project, category),
                currentHref: category.href,
                lexicon: lexicon,
                definitionRelatedLinks: chrome.definitionRelatedLinks,
                themeScript: chrome.themeToggle == nil,
                tree: tree,
                revisions: chrome.revisions?(category) ?? [],
                header: {
                    chrome.header(context) + navigation + drawer.body
                }
            ).nodes

            return .init(
                head: themeHead + drawer.head + page.head,
                body: page.body,
                stylesheets: page.stylesheets + drawer.stylesheets + themeSheets,
                scripts: page.scripts + drawer.scripts + DocsProjectContextNavScript().nodes.scripts + themeScripts + (chrome.readingMemory.map { [$0.recordScript] } ?? [])
            )
        }

        // MARK: - Shell

        /// `content` inside the app's shell, with `modifiers` on the block
        /// (`<block> <block>--<modifier>…`), after a skip link to
        /// `#content`: `content` holds the page's `<main id="content">`.
        /// Its head carries the theme's early part (`DocsThemeScript.head`)
        /// and the parts' heads.
        public func shell(
            _ modifiers: [String],
            context: DocsNavigationContext,
            content: ReusableComponentNodes
        ) -> ReusableComponentNodes {
            let drawer = chrome.drawer.map { globalNavigation in
                DocsMobileNavigationDrawer(
                    site: site,
                    context: context,
                    lexicon: lexicon,
                    globalNavigation: globalNavigation(context),
                    includeStyles: false
                ).nodes
            } ?? .body([])

            let footer = chrome.footer?() ?? .body([])

            var classes = ([chrome.block] + modifiers.map { "\(chrome.block)--\($0)" })
                .joined(separator: " ")
            if chrome.footer != nil {
                classes += " \(chrome.block)--with-footer"
            }

            let body: HTMLFragment = DocsSkipLink(lexicon: lexicon, includeStyles: false).nodes.body
                + chrome.header(context)
                + contextNavigation(context)
                + drawer.body
                + content.body
                + footer.body

            let attributes: HTMLAttribute = chrome.footer != nil
                ? ["class": classes, "data-docs-with-footer": ""]
                : ["class": classes]

            return .init(
                head: themeHead + drawer.head + content.head + footer.head,
                body: [HTML.div(attributes) { body }],
                stylesheets: [DocsSkipLink.stylesheet()] + drawer.stylesheets + content.stylesheets + footer.stylesheets + themeSheets,
                scripts: DocsProjectContextNavScript().nodes.scripts + drawer.scripts + content.scripts + footer.scripts + themeScripts
            )
        }

        // MARK: - Theme

        /// Before the page paints: the theme toggle's stored mode, or the
        /// docs' own theme script.
        private var themeHead: HTMLFragment {
            chrome.themeToggle.map { [$0.headScript] } ?? DocsThemeScript.head
        }

        /// The theme sheet, the bridge and the chrome first, so the
        /// components' own sheets read the theme; the toggle's after.
        private var themeSheets: [CSSStyleSheet] {
            var sheets: [CSSStyleSheet] = []
            if let theme = chrome.theme {
                sheets.append(chrome.appearance.stylesheet(theme))
                sheets.append(DocsSite.themeBridge)
                if let block = chrome.headerBlock {
                    sheets.append(DocsSite.chromeStylesheet(header: block))
                }
                if chrome.siteTree != nil {
                    sheets.append(Wayfinding.stylesheet())
                }
            }
            return sheets + (chrome.themeToggle?.sheets ?? [])
        }

        private var themeScripts: [JSScript] {
            chrome.themeToggle.map { [$0.script] } ?? []
        }

        /// With the site's tree: one row from the tree (`Wayfinding`), the
        /// same as the main site's; beside the chapter's rail only the trail.
        /// Without: the docs' own trail and parts switcher.
        public func contextNavigation(
            _ context: DocsNavigationContext
        ) -> HTMLFragment {
            if let tree = chrome.siteTree?(context) {
                return [Wayfinding(tree.context, treeAside: context.surface == .categoryPage).element]
            }
            return DocsProjectContextNav(
                site: site,
                context: context,
                lexicon: lexicon,
                switcherLinks: chrome.switcherLinks(context),
                includeStyles: false,
                switcher: chrome.siteTree == nil
            ).nodes.body
        }
    }
}
