import Constructors
import CSS
import DSL
import Foundation
import HTML
import TestFlows
import WebComponents

/// The themed parts: each reads only its own tokens and the theme's, has
/// no literal colour, and takes a tone from the container around it.
enum ThemedPartsFlowSuite:
    TestFlowRegistry
{
    static let title =
        "Themed parts flows"

    static let flows: [TestFlow] = [
        TestFlow(
            "themed-parts",
            title: "Label, button, segmented switch, card and band read their own tokens, defaulting to the theme",
            tags: ["theme", "tokens", "tones"]
        ) {
            let sheets: [(String, String, [String])] = [
                (ToneBand.block, ToneBand.css().render(), ToneBand.Token.allCases.map(ToneBand.variable)),
                (ThemeLabel.block, ThemeLabel.css().render(), ThemeLabel.Token.allCases.map(ThemeLabel.variable)),
                (ActionButton.block, ActionButton.css().render(), ActionButton.Token.allCases.map(ActionButton.variable)),
                (SegmentedSwitch.block, SegmentedSwitch.css().render(), SegmentedSwitch.Token.allCases.map(SegmentedSwitch.variable)),
                (SurfaceCard.block, SurfaceCard.css().render(), SurfaceCard.Token.allCases.map(SurfaceCard.variable)),
                (RatingPill.block, RatingPill.css().render(), RatingPill.Token.allCases.map(RatingPill.variable)),
                (ThemeToggle.block, ThemeToggle.css().render(), ThemeToggle.Token.allCases.map(ThemeToggle.variable) + SegmentedSwitch.Token.allCases.map(SegmentedSwitch.variable)),
            ]
            let theme = Set(CSSTheme.Key.all.map { $0.variable().rawValue })
            let reads = try NSRegularExpression(pattern: "var\\((--[a-z0-9-]+)")
            let hex = try NSRegularExpression(pattern: "#[0-9a-fA-F]{3,6}\\b")

            for (block, css, own) in sheets {
                let range = NSRange(css.startIndex..., in: css)
                let names = reads.matches(in: css, range: range).compactMap { Range($0.range(at: 1), in: css).map { String(css[$0]) } }
                let unknown = Set(names).subtracting(theme).subtracting(own)
                try Expect.equal(unknown.sorted(), [], "\(block): reads only its tokens and the theme's")

                // the standard fallbacks behind theme reads are the only colours written
                let stripped = css.replacingOccurrences(of: "var\\(--wc-[a-z0-9-]+, #[0-9a-fA-F]{6}\\)", with: "", options: .regularExpression)
                try Expect.equal(hex.numberOfMatches(in: stripped, range: NSRange(stripped.startIndex..., in: stripped)), 0, "\(block): no literal colour")
            }

            try Expect.equal(ActionButton.token(.fill), "var(--wc-button-fill, var(--wc-color-action, #0969da))", "button.fill")
            try Expect.false(ThemeLabel.Token.allCases.map(ThemeLabel.variable).contains("--wc-label-size"), "label tokens leave the theme's label tokens alone")

            let band = ToneBand(tone: .inverse, label: "Werkwijze") {
                [ThemeLabel("Werkwijze", variant: .brand).nodes.body[0], ActionButton("Lees meer", action: .link("#")).nodes.body[0]]
            }.nodes.body[0].render(options: .init(), indent: 0)
            try Expect.true(band.contains("data-tone=\"inverse\""), "band.tone")
            try Expect.true(band.contains("class=\"wc-label wc-label--brand\""), "band.label-variant: one class attribute")

            let secondary = ActionButton("Meer", action: .button, variant: .secondary).nodes.body[0].render(options: .init(), indent: 0)
            try Expect.true(secondary.contains("class=\"wc-button wc-button--secondary\""), "button.variant: one class attribute")
            try Expect.equal(secondary.components(separatedBy: "class=").count, 2, "button.single-class")

            let divider = SectionDivider(.init(label: "Of", variant: .subtle)).node().render(options: .init(), indent: 0)
            let opening = String(divider.prefix { $0 != ">" })
            try Expect.equal(opening.components(separatedBy: "class=").count, 2, "divider.single-class: \(opening)")
            try Expect.true(opening.contains("wc-section-divider--subtle") && opening.contains("wc-section-divider--labeled"), "divider.modifiers")

            let switcher = SegmentedSwitch(label: "In deze sectie", options: [.init("Aanbod", href: "/aanbod", current: true), .init("Reactiviteit", href: "/reactiviteit")])
                .nodes.body[0].render(options: .init(), indent: 0)
            try Expect.true(switcher.contains("aria-current=\"page\""), "switch.current")
            try Expect.true(switcher.hasPrefix("<nav"), "switch.links-in-nav")

            let toggle = ThemeToggle(key: "artifacts-theme", initial: .light)
            let body = toggle.node().render(options: .init(), indent: 0)
            try Expect.true(body.contains("data-theme-toggle"), "toggle.marker")
            for mode in ThemeToggle.Mode.allCases {
                try Expect.true(body.contains("data-value=\"\(mode.rawValue)\""), "toggle.\(mode.rawValue)")
            }
            try Expect.true(body.contains("aria-pressed=\"true\""), "toggle.initial-pressed")
            let head = toggle.headScript.render(options: .init(), indent: 0)
            try Expect.true(head.hasPrefix("<script>") && head.contains("(\"artifacts-theme\", \"light\")"), "toggle.head-script")
            try Expect.equal(toggle.nodes.head.count, 1, "toggle.head")
            try Expect.equal(ThemeToggle(key: "a\"</script>").headScript.render(options: .init(), indent: 0).contains("</script>\""), false, "toggle.key-escaped")
            try Expect.equal(ThemeToggle().initial, .system, "toggle.system-default")

            let pill = RatingPill(average: 4.6, count: 39, href: "/beoordelingen/").node().render(options: .init(), indent: 0)
            try Expect.equal(pill.components(separatedBy: "wc-rating__star--full").count - 1, 4, "rating.four-full")
            try Expect.equal(pill.components(separatedBy: "wc-rating__star--half").count - 1, 1, "rating.one-half")
            try Expect.true(pill.contains("aria-label=\"Google: 4,6 van 5 sterren, 39 beoordelingen\""), "rating.label")
            try Expect.true(pill.contains("39 beoordelingen"), "rating.count")
            try Expect.equal(RatingPill(average: 5).value, "5,0", "rating.one-decimal")
            try Expect.true(RatingPill(average: 5, count: 1).node().render(options: .init(), indent: 0).contains("1 beoordeling"), "rating.singular")
            try Expect.true(RatingPill(average: 4.9, href: "https://maps.example", external: true).node().render(options: .init(), indent: 0).contains("noopener"), "rating.external")

            let appearance = ThemeAppearance.selectable(key: "site-theme")
            let row = try Expect.notNil(appearance.toggle(), "appearance.toggle").node().render(options: .init(), indent: 0)
            try Expect.true(row.contains("wc-theme-toggle--labeled") && row.contains("class=\"wc-label\"") && row.contains("Weergave"), "appearance.labeled-row")
            try Expect.false(row.contains("--floating"), "appearance.inline")
            try Expect.isNil(ThemeAppearance.lightOnly.toggle(), "appearance.light-only")
            try Expect.true(appearance.stylesheet(.standard).render(options: .init()).contains("prefers-color-scheme: dark"), "appearance.follows-system")
            try Expect.false(ThemeAppearance.selectable(key: "k", initial: .light).stylesheet(.standard).render(options: .init()).contains("prefers-color-scheme"), "appearance.light-until-chosen")
            return []
        },
        TestFlow(
            "card-navigation",
            title: "CardNavigation draws a site's tree: bar, panel, menu, wayfinding and footer, theme tokens only",
            tags: ["navigation", "theme"]
        ) {
            func page(_ path: [String], _ title: String) -> Site.Page { Site.Page(host: "example.org", path: path, title: title) }
            let offer = page(["aanbod"], "Aanbod")
            let reactivity = page(["aanbod", "reactiviteit"], "Reactiviteit")
            let tree = Site.NavigationTree(
                home: .init(target: .page(page([], "Home")), label: "Home"),
                items: [
                    .init(target: .page(offer), label: "Aanbod", placement: .primary, children: [.init(target: .page(reactivity), label: "Reactiviteit")]),
                    .init(target: .page(page(["over-ons"], "Over ons")), label: "Over ons", placement: .primary, children: [.init(target: .page(page(["over-ons", "werkgebied"], "Werkgebied")), label: "Werkgebied")]),
                    .init(target: .page(page(["beoordelingen"], "Beoordelingen")), label: "Beoordelingen", placement: .secondary),
                    .init(target: .external(URL(string: "https://docs.example.org")!), label: "Kennisbank", placement: .secondary),
                ]
            )
            let nav = CardNavigation(
                brand: .init(name: "Voorbeeld", tagline: "Een regel", mark: "/mark.svg"),
                phone: .init(shown: "06 00 00 00 00", dial: "+31600000000"),
                mail: "hallo@example.org",
                action: .init(label: "Plan een gesprek", href: "/contact/", analytics: [.bar: "header_cta", .panel: "panel_cta"]),
                contact: .init(label: "Vraag?", text: "Bel of mail."),
                appearance: .selectable(key: "k")
            )
            let render = { (node: any HTMLNode) in node.render(options: .init(), indent: 0) }

            let onChild = tree.context(for: reactivity)
            let bar = render(nav.bar(onChild))
            try Expect.true(bar.contains("aria-current=\"true\""), "bar.section-marked")
            try Expect.true(bar.contains("wc-card-nav__wide"), "bar.secondary")
            try Expect.true(bar.contains("data-analytics-id=\"header_cta\"") && bar.contains("data-analytics-id=\"panel_cta\""), "bar.analytics")
            try Expect.true(bar.contains("data-groups=\"3\""), "panel.groups: two sections and Verder")
            try Expect.true(bar.contains("data-theme-toggle"), "panel.appearance")
            try Expect.true(render(nav.breadcrumbs(onChild)).contains("<span aria-current=\"page\">"), "crumbs.current-not-a-link")

            let row = render(nav.sectionLinks(onChild))
            try Expect.true(row.contains("wc-card-nav__section-label") && row.contains("Overzicht"), "section.label-and-overview")
            try Expect.true(render(nav.sectionLinks(tree.context(for: offer))).contains("<nav"), "section.on-the-section-page")
            try Expect.false(render(nav.breadcrumbs(tree.context(for: offer))).contains("<nav"), "crumbs.not-on-top-level")
            try Expect.true(render(nav.footer(onChild)).contains("data-groups=\"2\""), "footer.sections")

            let css = nav.css().render()
            let stripped = css.replacingOccurrences(of: "var\\(--wc-[a-z0-9-]+, #[0-9a-fA-F]{6}\\)", with: "", options: .regularExpression)
            try Expect.equal(try NSRegularExpression(pattern: "#[0-9a-fA-F]{3,6}\\b").numberOfMatches(in: stripped, range: NSRange(stripped.startIndex..., in: stripped)), 0, "css.no-literal-colour")
            try Expect.true(css.contains("url(\"/mark.svg\")"), "css.mark-mask")
            try Expect.true(css.contains("var(--wc-card-nav-wide, var(--wc-layout-width, 1240px))"), "css.wide-from-the-theme")
            let fit = nav.wideFit(onChild, layout: .init())
            try Expect.true(fit.fits, "fit.sample-bar: needs \(Int(fit.needed)) of \(Int(fit.available))")
            try Expect.false(nav.wideFit(onChild, layout: .init(width: 700)).fits, "fit.narrow-layout-fails")
            try Expect.equal(nav.fitted(onChild, layout: .init()).breakpoints.wide, nav.breakpoints.wide, "fit.unchanged-when-it-fits")
            var long = nav
            long.action = .init(label: "Plan vandaag nog een gratis en vrijblijvend adviesgesprek met ons", href: "/contact/")
            try Expect.false(long.wideFit(onChild, layout: .init()).fits, "fit.long-cta-does-not-fit-at-1240")
            // a wider frame has the room: the wide bar shows from a later window
            let roomy = Theme.Tokens.Layout(width: 1600)
            let raised = long.fitted(onChild, layout: roomy)
            try Expect.true(raised.breakpoints.wide > 1240, "fit.raised: \(raised.breakpoints.wide)")
            try Expect.true(raised.wideFit(onChild, layout: roomy).fits, "fit.fits-after-raising: needs \(Int(raised.wideFit(onChild, layout: roomy).needed))")
            // in the default frame it never fits: raising stops where the content stops growing
            try Expect.true(long.fitted(onChild, layout: .init()).breakpoints.wide <= 1320, "fit.stops-at-the-full-width")
            return []
        },
    ]
}
