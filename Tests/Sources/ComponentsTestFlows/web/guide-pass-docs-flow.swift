import DSL
import Constructors
import Foundation
import HTML
import JS
import TestFlows
import WebComponents

/// The web guide's second pass over the docs app, the navigation menu and
/// the product catalog: names, overlays, search states and landmarks.
enum GuidePassDocsFlowSuite: TestFlowRegistry {
    static let title = "Guide pass: docs, navigation, catalog"

    static let site: DocsSite = {
        let overview = DocsCategory(
            id: "overview",
            label: "Overview",
            description: "What it is",
            href: "/tool/overview/",
            sections: []
        )
        let tool = DocsProject(
            id: "tool",
            label: "Tool",
            description: "A tool",
            href: "/tool/",
            knowledgeBase: DocsKnowledgeBase(
                title: "Tool",
                homeHref: "/tool/",
                categories: [overview]
            )
        )
        let guide = DocsProject(
            id: "guide",
            label: "Guide",
            description: "A guide",
            href: "/guide/",
            knowledgeBase: DocsKnowledgeBase(
                title: "Guide",
                homeHref: "/guide/",
                categories: []
            )
        )
        return DocsSite(
            id: "fixture-docs",
            title: "Fixture docs",
            projects: [tool, guide]
        )
    }()

    static func compact(
        _ css: String
    ) -> String {
        css.components(separatedBy: .whitespacesAndNewlines).joined()
    }

    static let flows: [TestFlow] = [
        TestFlow(
            "docs-header-brand",
            title: "The brand link is named by its text and holds no version link",
            tags: [
                "docs",
                "a11y",
                "names",
            ]
        ) {
            let header = DocsSite.Header(
                block: "fx-docs-header",
                mark: .text("FX"),
                title: "Fixture",
                subtitle: "Documentatie",
                release: .init(
                    version: "1.2",
                    notesHref: "/release-notes/",
                    versionLabel: { "Documentatieversie \($0)" },
                    maturity: "Beta"
                ),
                menu: .contents(targetID: "toc", ariaLabel: "Inhoud"),
                lexicon: .dutch
            )
            let html = [header.element].snippet()

            guard let marker = html.range(of: "class=\"fx-docs-header__brand\""),
                  let start = html.range(of: "<a", options: .backwards, range: html.startIndex..<marker.lowerBound),
                  let end = html.range(of: "</a>", range: marker.upperBound..<html.endIndex)
            else {
                throw TestFlowAssertionFailure(label: "header.brand", message: "expected the brand link")
            }
            let brand = String(html[start.lowerBound..<end.upperBound])

            try Expect.true(!brand.contains("aria-label"), "header.brand-no-aria-label")
            try Expect.true(brand.contains("Fixture") && brand.contains("Documentatie"), "header.brand-text")
            try Expect.true(!brand.contains("1.2") && !brand.contains("Beta"), "header.brand-no-release")
            try Expect.true(html.contains("fx-docs-header__brand-group"), "header.brand-group")
            try Expect.true(html.contains("aria-label=\"Documentatieversie 1.2\""), "header.version-label")
            try Expect.true(html.contains("class=\"fx-docs-header__release\""), "header.release")

            return []
        },
        TestFlow(
            "docs-theme-toggle",
            title: "The theme toggle keeps one name and reports dark mode with aria-pressed",
            tags: [
                "docs",
                "a11y",
                "names",
            ]
        ) {
            let symbols = DocsThemeToggle(lexicon: .dutch, includeStyles: false, includeScript: false).nodes.body.snippet()
            try Expect.true(symbols.contains("aria-label=\"Donkere modus\""), "theme.fixed-name")
            try Expect.true(symbols.contains("aria-pressed=\"false\""), "theme.pressed")
            try Expect.true(!symbols.contains("title="), "theme.no-title")
            try Expect.equal(symbols.components(separatedBy: "aria-hidden=\"true\"").count - 1, 2, "theme.symbols-hidden")

            let words = DocsThemeToggle(lexicon: .dutch, labelStyle: .words, includeStyles: false, includeScript: false).nodes.body.snippet()
            try Expect.true(!words.contains("aria-label") && words.contains("Donkere modus"), "theme.words-visible-name")

            guard case .inline(let source, _)? = DocsThemeScript().nodes.scripts.first else {
                throw TestFlowAssertionFailure(label: "theme.script-inline", message: "expected an inline script")
            }
            let script = source.render()
            try Expect.true(script.contains("aria-pressed"), "theme.script-pressed")
            try Expect.true(!script.contains("'aria-label'") && !script.contains("textContent"), "theme.script-keeps-name")

            return []
        },
        TestFlow(
            "docs-search-and-landmarks",
            title: "Docs hubs have a skip link, main#content, a labelled search and a result status",
            tags: [
                "docs",
                "a11y",
                "forms",
            ]
        ) {
            let chrome = DocsSite.App.Chrome(
                block: "fx-docs-app",
                header: { _ in [HTML.header(["class": "fx-header"]) {}] },
                theme: Theme.Language().tokens(),
                headerBlock: "fx-header",
                siteTree: { _ in
                    let tree = Site.NavigationTree(
                        home: .init(target: .page(Site.Page(host: "example.org", path: [], title: "Docs")), label: "Docs"),
                        items: []
                    )
                    return DocsSiteTree(Site.NavigationContext(tree: tree, current: nil, trail: [], section: nil))
                }
            )
            let home = DocsSite.App(
                site: site,
                route: .home,
                hub: .init(title: "Docs", lead: "Everything", searchPlaceholder: "Zoek"),
                chrome: chrome,
                lexicon: .dutch
            ).nodes
            let body = home.body.snippet()

            guard let skip = body.range(of: "href=\"#content\""),
                  let header = body.range(of: "fx-header")
            else {
                throw TestFlowAssertionFailure(label: "docs.skip-link", message: "expected a skip link and the header")
            }
            try Expect.true(skip.lowerBound < header.lowerBound, "docs.skip-link-first")
            try Expect.true(body.contains("Naar de inhoud"), "docs.skip-link-copy")
            try Expect.true(body.contains("<main") && body.contains("id=\"content\""), "docs.main-content")
            try Expect.true(!body.contains("content-area"), "docs.no-content-area")

            try Expect.true(body.contains("<label") && body.contains("for=\"docs-project-hub-search-input\""), "search.visible-label")
            try Expect.true(body.contains("id=\"docs-project-hub-search-input\""), "search.input-id")
            try Expect.true(!body.contains("aria-label=\"Zoek in documentatieonderdelen\""), "search.no-aria-label")
            try Expect.true(body.contains("role=\"status\"") && body.contains("data-docs-search-status"), "search.status")
            try Expect.true(body.contains("Geen resultaten. Probeer een ander zoekwoord."), "search.no-results-copy")
            try Expect.true(body.contains("{count} resultaten"), "search.count-copy")

            let category = DocsSite.App(
                site: site,
                route: .category(site.projects[0], site.projects[0].knowledgeBase.categories[0]),
                hub: .init(title: "Docs", lead: "Everything"),
                chrome: chrome,
                lexicon: .dutch
            ).nodes.body.snippet()
            try Expect.true(category.contains("href=\"#content\""), "docs.category-skip-link")
            try Expect.true(category.contains("id=\"content\""), "docs.category-main")

            return []
        },
        TestFlow(
            "docs-toc-drawer",
            title: "The article TOC is a labelled nav without headings; under 1200px a modal dialog",
            tags: [
                "docs",
                "a11y",
                "overlays",
            ]
        ) {
            let navigation = NavigationStructure(
                roots: [
                    NavigationNode(
                        label: "Basis",
                        path: "/tool/overview/#basis",
                        children: [NavigationNode(label: "Begrip", path: "/tool/overview/#begrip")]
                    ),
                ]
            )
            let toc = DocsScopedTOC(navigation: navigation, title: "Inhoud", closeLabel: "Sluit navigatie")
            let html = toc.nodes.body.snippet()

            try Expect.true(!html.contains("<h2") && !html.contains("<h3"), "toc.no-headings")
            try Expect.true(html.contains("aria-labelledby=\"toc-title\"") && html.contains("id=\"toc-title\""), "toc.nav-named")
            try Expect.true(html.contains("data-docs-mobile-menu-drawer=\"toc-drawer\""), "toc.sidebar-drawer")
            try Expect.true(html.contains("<dialog") && html.contains("id=\"toc-drawer\""), "toc.drawer-dialog")
            try Expect.true(html.contains("closedby=\"any\""), "toc.drawer-light-dismiss")
            try Expect.true(html.contains("aria-labelledby=\"toc-drawer-title\""), "toc.drawer-named")
            try Expect.true(!html.contains("aria-modal"), "toc.native-modal")

            let css = compact(DocsScopedTOC.stylesheet().render())
            try Expect.true(css.contains(".wc-docs-toc:not(.wc-docs-toc--drawer){display:none"), "toc.sidebar-hidden-mobile")
            try Expect.true(css.contains(".wc-docs-toc-drawer[open]"), "toc.drawer-open-state")

            let embedded = DocsScopedTOC(id: "x-toc", navigation: navigation, drawer: false).nodes.body.snippet()
            try Expect.true(!embedded.contains("<dialog"), "toc.embedded-no-drawer")

            return []
        },
        TestFlow(
            "docs-project-popover",
            title: "The projects dropdown is a popover its button opens",
            tags: [
                "docs",
                "a11y",
                "overlays",
            ]
        ) {
            let nav = DocsProjectContextNav(
                site: site,
                context: .projectHub(site.projects[0]),
                lexicon: .dutch
            ).nodes
            let html = nav.body.snippet()

            try Expect.true(!html.contains("<details") && !html.contains("<summary"), "projects.no-details")
            try Expect.true(html.contains("popovertarget=\"wc-docs-project-context-nav-menu-tool\""), "projects.popovertarget")
            try Expect.true(html.contains("id=\"wc-docs-project-context-nav-menu-tool\"") && html.contains("popover=\"auto\""), "projects.popover")
            try Expect.true(!nav.scripts.isEmpty, "projects.placement-script")

            let css = compact(DocsCategoryNav.stylesheet().render())
            // the theme's text role first, the docs' own variable behind it: still 70%
            try Expect.true(css.contains("var(--wc-color-text,var(--text-color))70%"), "category-nav.description-contrast")

            return []
        },
        TestFlow(
            "navigation-more-panel-hidden",
            title: "The closed desktop panel leaves the tab order with a delayed visibility",
            tags: [
                "navigation",
                "a11y",
            ]
        ) {
            let css = compact(StandardNavigationMenu.desktop_menu_styles().render())

            try Expect.true(css.contains("visibility:hidden"), "menu.panel-hidden")
            try Expect.true(css.contains("visibility0slinear0.15s"), "menu.panel-hide-after-fade")
            try Expect.true(css.contains("visibility:visible"), "menu.panel-open-visible")

            return []
        },
        TestFlow(
            "product-catalog-dialog",
            title: "The product dialog is named by its heading, locks scroll without overflow, keeps visible names",
            tags: [
                "recommendation",
                "a11y",
                "overlays",
            ]
        ) {
            let product = RecommendedProduct(
                id: "lijn",
                name: "Lange lijn",
                summary: "Een lijn",
                images: [
                    .init(url: URL(string: "https://example.org/a.jpg")!, alt: "Lijn"),
                    .init(url: URL(string: "https://example.org/b.jpg")!, alt: "Lijn opgerold"),
                ],
                links: [],
                specification: .generic([])
            )
            let catalog = RecommendedProductCatalog(
                categories: [
                    .init(id: "lijnen", title: "Lijnen", summary: "Lange lijnen", products: [product]),
                ],
                productInteraction: .detailSheet()
            )
            let nodes = catalog.nodes
            let html = nodes.body.snippet()

            try Expect.true(!html.contains("aria-label=\"Productdetails\""), "catalog.dialog-no-generic-label")
            try Expect.true(html.contains("setAttribute(") && html.contains("'aria-labelledby'"), "catalog.dialog-labelledby")
            try Expect.true(!html.contains("Sluit productdetails"), "catalog.close-visible-name")

            guard let summaryStart = html.range(of: "<summary"),
                  let summaryEnd = html.range(of: "</summary>", range: summaryStart.upperBound..<html.endIndex)
            else {
                throw TestFlowAssertionFailure(label: "catalog.summary", message: "expected a collapsible category")
            }
            let summary = String(html[summaryStart.lowerBound..<summaryEnd.upperBound])
            try Expect.true(!summary.contains("<h3") && !summary.contains("<p") && !summary.contains("<div"), "catalog.summary-phrasing")
            try Expect.true(summary.contains("Lijnen"), "catalog.summary-title")

            let css = compact(nodes.stylesheets.map { $0.render() }.joined(separator: "\n"))
            try Expect.true(!css.contains("html.wc-product-dialog-open"), "catalog.no-html-overflow")
            try Expect.true(css.contains("overscroll-behavior:contain"), "catalog.overscroll")
            try Expect.true(css.contains("min-width:24px") && css.contains("height:24px"), "catalog.dot-target")

            try Expect.true(html.contains("data-image-gallery=\"true\"") && html.contains("data-image-gallery-dot=\"1\""), "catalog.gallery")
            let script = [ImageGallery.script()].snippet()
            try Expect.true(script.contains("'data-image-gallery-slide'") && script.contains("window.__wcImageGallery"), "gallery.build")
            try Expect.true(script.contains("wc-image-gallery__viewport"), "gallery.build-classes")

            return []
        },
    ]
}
