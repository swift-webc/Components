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

/// A section whose pages are named by whole questions.
private enum FixtureLongNames: Site.Declaring {
    static let host = "long.example"

    static let home = Site.Page(FixtureLongNames.self, path: [], title: "Research", summary: "Home")
    static let studies = Site.Page(FixtureLongNames.self, path: ["studies"], title: "Studies", summary: "Studies")
    static let first = Site.Page(FixtureLongNames.self, path: ["studies", "first"], title: "What has been measured about the first subject so far?", summary: "First")
    static let second = Site.Page(FixtureLongNames.self, path: ["studies", "second"], title: "Does the second subject change once the work starts?", summary: "Second")
    static let third = Site.Page(FixtureLongNames.self, path: ["studies", "third"], title: "How the third subject came to its present form", summary: "Third")

    static var pages: [Site.Page] {
        [home, studies, first, second, third]
    }
}

enum SiteNavigationFlowSuite {
    static let rendering = StandardNavigation()

    static func context(
        _ page: Site.Page
    ) -> Site.NavigationContext {
        FixtureNavigated.navigationTree(in: .public).context(for: page)
    }

    static let suite = TestSuite("site-navigation", title: "Site navigation", tests: [
        Test(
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
        Test(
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
        Test(
            "wayfinding-fit",
            title: "Short names show as pills; names too long for the row go in the menu, every page still linked",
            tags: ["navigation", "wayfinding"]
        ) {
            let short = [Wayfinding(context(FixtureNavigated.news)).element].snippet()
            try Expect.true(short.contains("data-way=\"pills\"") && short.contains("data-way-fit=\"560\""), "way.short-pills")

            let long = [Wayfinding(FixtureLongNames.navigationTree(in: .public).context(for: FixtureLongNames.studies)).element].snippet()
            try Expect.true(long.contains("data-way=\"menu\"") && !long.contains("wc-way__pills"), "way.long-menu")
            for page in [FixtureLongNames.first, FixtureLongNames.second, FixtureLongNames.third] {
                try Expect.true(long.contains("href=\"\(page.href)\""), "way.long-linked")
            }

            let css = Wayfinding.stylesheet().render()
            try Expect.true(css.contains("[data-way-fit=\"920\"]"), "way.width-steps")
            return []
        },
        Test(
            "docs-header-fit",
            title: "The docs header shows the links it has room for; the rest are under More",
            tags: ["navigation", "docs"]
        ) {
            func header(_ labels: [String]) -> DocsSite.Header {
                DocsSite.Header(
                    block: "fx-docs-header",
                    mark: .text("FX"),
                    title: "fixture.lan",
                    subtitle: "A subtitle that is longer than its room",
                    navigation: .init(ariaLabel: "Main", links: labels.map { .init(href: "/\($0)/", label: $0) }),
                    menu: .drawer(targetID: "drawer", ariaLabel: "Open")
                )
            }

            let few = [header(["Systems", "Topics", "People"]).element].snippet()
            try Expect.true(!few.contains("fx-docs-header__more"), "header.few-no-more")

            let labels = (1...16).map { "Section\($0)" }
            let many = [header(labels).element].snippet()
            try Expect.true(many.contains("fx-docs-header__more"), "header.many-more")
            for label in labels {
                try Expect.equal(many.components(separatedBy: "href=\"/\(label)/\"").count - 1, 1, "header.each-once")
            }
            return []
        },
        Test(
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
        Test(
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
        Test(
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
    ])
}
