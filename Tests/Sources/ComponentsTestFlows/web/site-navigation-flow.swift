import Constructors
import CSS
import Foundation
import HTML
import TestFlows
import WebComponents

/// A declared site with a menu that differs from its URL tree.
private enum FixtureNavigated: Site.Declaring {
    static let host = "navigated.example"

    static let home = Site.Page(FixtureNavigated.self, path: [], title: "Welkom", summary: "Home")
    static let about = Site.Page(FixtureNavigated.self, path: ["over-ons"], title: "Over ons", summary: "Wie we zijn")
    static let area = Site.Page(FixtureNavigated.self, path: ["werkgebied"], title: "Werkgebied", summary: "Waar we werken")
    static let news = Site.Page(FixtureNavigated.self, path: ["nieuws"], title: "Nieuws", summary: "Nieuws")
    static let offer = Site.Page(FixtureNavigated.self, path: ["aanbod"], title: "Aanbod", summary: "Wat we doen")
    static let legal = Site.Page(FixtureNavigated.self, path: ["voorwaarden"], title: "Voorwaarden", summary: "Voorwaarden", listing: .unlisted)

    static var pages: [Site.Page] {
        [home, about, area, news, offer, legal]
    }

    static var navigation: Site.Navigation {
        .init([
            .label(home, "Home"),
            .move(area, under: about),
            .move(news, under: about),
            .place(offer, .primary),
            .place(about, .secondary),
        ])
    }
}

enum SiteNavigationFlowSuite: TestFlowRegistry {
    static let title = "Site navigation"

    static let rendering = StandardNavigation()

    static func context(
        _ page: Site.Page
    ) -> Site.NavigationContext {
        FixtureNavigated.navigationTree(in: .public).context(for: page)
    }

    static let flows: [TestFlow] = [
        TestFlow(
            "standard-navigation-bar",
            title: "The bar shows placed items; the panel has every item, the current one marked and its branch open",
            tags: ["navigation", "a11y"]
        ) {
            let html = [rendering.bar(context(FixtureNavigated.news))].snippet()

            try Expect.true(html.contains("site-nav__bar-item--primary"), "bar.primary")
            try Expect.true(html.contains("site-nav__bar-item--secondary"), "bar.secondary")
            try Expect.equal(html.components(separatedBy: "aria-current=\"page\"").count - 1, 1, "bar.one-current")
            try Expect.true(html.contains("aria-label=\"Submenu Over ons\""), "bar.toggle-label")
            try Expect.true(html.contains("aria-expanded=\"true\""), "bar.trail-open")
            try Expect.true(!html.contains("/voorwaarden"), "bar.no-unlisted")
            try Expect.true(!html.contains("aria-haspopup"), "bar.no-haspopup")

            let dots = [StandardNavigation(more: .dots).bar(context(FixtureNavigated.news))].snippet()
            try Expect.true(dots.contains("site-nav__more-trigger--dots") && dots.contains("aria-label=\"Meer\""), "bar.dots-named")
            try Expect.true(dots.contains("href=\"/werkgebied/\""), "bar.dots-panel-links")
            return []
        },
        TestFlow(
            "standard-navigation-wayfinding",
            title: "Breadcrumbs from two levels deep; the section row on the page that has children",
            tags: ["navigation", "a11y"]
        ) {
            let deep = [rendering.breadcrumbs(context(FixtureNavigated.news))].snippet()
            try Expect.true(deep.contains("aria-label=\"Kruimelpad\""), "crumbs.named")
            try Expect.true(deep.contains("Home") && deep.contains("href=\"/over-ons/\""), "crumbs.trail")
            try Expect.true(deep.contains("aria-current=\"page\""), "crumbs.current")

            let top = [rendering.breadcrumbs(context(FixtureNavigated.about))].snippet()
            try Expect.true(!top.contains("site-breadcrumbs"), "crumbs.none-top-level")

            let section = [rendering.sectionLinks(context(FixtureNavigated.about))].snippet()
            try Expect.true(section.contains("In deze sectie: Over ons"), "section.named")
            try Expect.true(section.contains("href=\"/werkgebied/\"") && section.contains("href=\"/nieuws/\""), "section.children")

            let child = [rendering.sectionLinks(context(FixtureNavigated.news))].snippet()
            try Expect.true(!child.contains("site-section-nav"), "section.not-on-child")
            return []
        },
        TestFlow(
            "standard-navigation-menu",
            title: "The menu is a popover with a named close button, the footer at its end, and its own script",
            tags: ["navigation", "a11y", "overlays"]
        ) {
            let html = [rendering.menu(context(FixtureNavigated.news), footer: [HTML.a("/contact") { HTML.text("Contact") }])].snippet()
            try Expect.true(html.contains("popover=\"auto\""), "menu.popover")
            try Expect.true(html.contains("aria-label=\"Menu sluiten\""), "menu.close-named")
            try Expect.true(html.contains("site-menu__footer"), "menu.footer")

            let button = [rendering.menuButton()].snippet()
            try Expect.true(button.contains("popovertarget=\"site-menu\""), "menu.button-target")

            let css = rendering.stylesheets.map { $0.render() }.joined()
            try Expect.true(css.contains("min-width: 768px") || css.contains("min-width:768px"), "menu.breakpoint")
            try Expect.true(css.contains("visibility"), "menu.panel-visibility")
            try Expect.equal(rendering.scripts.count, 1, "menu.script")
            return []
        },
        TestFlow(
            "menu-toggle-icon",
            title: "The menu icon's three lines morph into an ✕ when its button is expanded; the docs button uses it",
            tags: ["motion", "navigation"]
        ) {
            let icon = MenuToggleIcon(block: "menu-button")
            try Expect.equal(icon.lines.count, 3, "icon.three-lines")
            let css = CSSStyleSheet(rules: icon.rules).render().filter { !$0.isWhitespace }
            try Expect.true(css.contains(".menu-button[aria-expanded=\"true\"].menu-button__line:nth-child(1)"), "icon.open-state")
            try Expect.true(css.contains("rotate(45deg)") && css.contains("rotate(-45deg)"), "icon.cross")

            let docs = DocsMobileMenuButton.stylesheet().render().filter { !$0.isWhitespace }
            try Expect.true(docs.contains(".wc-docs-mobile-menu-button__line:nth-child(3)") && docs.contains("rotate(-45deg)"), "icon.docs-uses-it")
            return []
        },
        TestFlow(
            "build-inspector",
            title: "The inspector panel: this page, the site tree with hidden pages, findings of both builds; no script",
            tags: ["inspection", "a11y"]
        ) {
            let finding = Site.Diagnostic(rule: .orphan, severity: .warning, page: "/nieuws/", message: "no other page in this build links here")
            let run = Site.CheckRun(rule: .orphan, scope: .page, pages: ["/nieuws/", "/over-ons/"])
            let evaluation = Site.Evaluation(findings: [finding], checks: [run], metrics: [:])
            let report = FixtureNavigated.buildReport(in: .test, evaluation: evaluation, publicEvaluation: evaluation, tree: ArtifactTree())
            let panel = Site.Inspection.standard.panel(report, FixtureNavigated.news).snippet()

            try Expect.true(panel.contains(Site.Inspection.marker), "inspector.marker")
            try Expect.true(panel.contains("popover=\"auto\"") && panel.contains("popovertarget=\"wc-inspector-panel\""), "inspector.popover")
            try Expect.true(panel.contains("Over ons › Nieuws"), "inspector.menu-trail")
            try Expect.true(panel.contains(">unlisted<") || panel.contains("unlisted"), "inspector.unlisted-badge")
            try Expect.true(panel.contains("graph.orphan"), "inspector.finding")
            try Expect.true(panel.contains("wc-inspector__figures") && panel.contains(">passed<") || panel.contains("passed"), "inspector.overview")
            try Expect.true(panel.contains("Checks (") && panel.contains("This page"), "inspector.english")
            try Expect.true(panel.contains("1/2"), "inspector.passing-pages")
            try Expect.true(panel.contains("n/a"), "inspector.not-applicable")
            try Expect.true(panel.contains("Site graph") && panel.contains("Accessibility"), "inspector.areas")
            try Expect.true(panel.contains("data-inspector-copy=\"report\"") && panel.contains("data-inspector-copy=\"page\""), "inspector.copy-buttons")
            try Expect.true(!panel.contains("type=\"application/json\""), "inspector.no-embedded-report")
            try Expect.true(Site.Inspection.standard.script?.contains("/_build/report.json") == true, "inspector.copy-fetches")
            try Expect.true(Site.Inspection.standard.script?.contains("clipboard") == true, "inspector.copy-script")

            let page = Site.Inspection.standard.page(report).render()
            try Expect.true(page.contains("noindex") && page.contains("Public build") && page.contains("wc-inspector__table"), "inspector.page")
            return []
        },
    ]
}
