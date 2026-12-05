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
            "popover-blur-entrance",
            title: "The kept menu entrance: blur, scale and fade in, the backdrop dims and blurs, none without motion",
            tags: ["motion", "overlays"]
        ) {
            let css = PopoverBlurEntrance(selector: ".site-menu", name: "menu").stylesheet.render()
            let compact = css.filter { !$0.isWhitespace }
            try Expect.true(compact.contains(".site-menu:popover-open"), "entrance.open-state")
            try Expect.true(compact.contains("blur(7px)") && compact.contains("scale:1.2"), "entrance.from")
            try Expect.true(compact.contains("menu-in") && compact.contains("menu-backdrop-in"), "entrance.keyframes")
            try Expect.true(compact.contains("backdrop-filter:blur(6px)"), "entrance.backdrop")
            try Expect.true(compact.contains("prefers-reduced-motion"), "entrance.reduced-motion")
            return []
        },
    ]
}
