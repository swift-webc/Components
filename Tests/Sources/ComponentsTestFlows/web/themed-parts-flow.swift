import Constructors
import CSS
import DSL
import Foundation
import HTML
import TestFlows
@_spi(Testing) import WebComponents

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
                (SnapRail.block, SnapRail.css().render(), SnapRail.Token.allCases.map(SnapRail.variable)),
                (FilterChips.block, FilterChips.css().render(), FilterChips.Token.allCases.map(FilterChips.variable)),
                (ReviewCard.block, ReviewCard.css().render(), ReviewCard.Token.allCases.map(ReviewCard.variable)),
                (RatingSummary.block, RatingSummary.css().render(), RatingSummary.Token.allCases.map(RatingSummary.variable)),
                (RegionMap.block, RegionMap.css().render(), RegionMap.Token.allCases.map(RegionMap.variable)),
                (PlaceList.block, PlaceList.css().render(), PlaceList.Token.allCases.map(PlaceList.variable)),
                (AreaCheck.block, AreaCheck.css().render(), AreaCheck.Token.allCases.map(AreaCheck.variable)),
                (NewsCard.block, NewsCard.css().render(), NewsCard.Token.allCases.map(NewsCard.variable)),
                (PostFeed.block, PostFeed.css().render(), PostFeed.Token.allCases.map(PostFeed.variable)),
                (ContentsRail.block, ContentsRail.css().render(), ContentsRail.Token.allCases.map(ContentsRail.variable)),
                (LegalDocument.block, LegalDocument.css().render(), LegalDocument.Token.allCases.map(LegalDocument.variable)),
                (ProductCard.block, ProductCard.css().render(), ProductCard.Token.allCases.map(ProductCard.variable)),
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
            var linked = nav
            linked.footerCopy = .init(legal: "© Voorbeeld", links: [.init("Voorwaarden", href: "/voorwaarden/"), .init("Cookie-instellingen", action: "cookie-settings")])
            let footer = render(linked.footer(onChild))
            try Expect.true(footer.contains("<a class=\"wc-card-nav__footer-link\" href=\"/voorwaarden/\">"), "footer.link-as-page")
            try Expect.true(footer.contains("data-footer-action=\"cookie-settings\"") && footer.contains("type=\"button\""), "footer.link-as-action")
            try Expect.false(render(nav.footer(onChild)).contains("wc-card-nav__footer-links"), "footer.no-links-no-list")
            var detailed = nav
            detailed.footerCopy = .init(text: "Wat we doen.", details: [.init(lines: ["Straat 1", "1234 AB Plaats"], kind: .address), .init("Openingstijden", lines: ["Elke dag 9:00 – 21:00"])])
            let details = render(detailed.footer(onChild))
            let compact = details.replacingOccurrences(of: ">\\s+<", with: "><", options: .regularExpression).replacingOccurrences(of: ">\\s+([^<]*?)\\s+<", with: ">$1<", options: .regularExpression)
            try Expect.true(compact.contains("<address class=\"wc-card-nav__footer-detail\"><span class=\"wc-card-nav__footer-detail-line\">Straat 1</span><span class=\"wc-card-nav__footer-detail-line\">1234 AB Plaats</span></address>"), "footer.address-lines")
            try Expect.true(compact.contains("<span class=\"wc-card-nav__footer-detail-label\">Openingstijden</span>"), "footer.detail-label")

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
        TestFlow(
            "content-parts",
            title: "Rail, chips, review card and summary, region map, place list and area check render what their scripts expect",
            tags: ["theme", "reviews", "regions"]
        ) {
            func html(_ node: any HTMLNode) -> String { node.render(options: .init(), indent: 0) }

            let rail = html(SnapRail(label: "Beoordelingen", items: { [HTML.text("a"), HTML.text("b")] }).node())
            try Expect.true(rail.contains("data-rail") && rail.contains("data-hint-key=\"wc-rail-hint\""), "rail.markers")
            try Expect.equal(rail.components(separatedBy: "wc-rail__item").count - 1, 2, "rail.items")
            try Expect.true(rail.contains("aria-label=\"Vorige\"") && rail.contains("disabled"), "rail.arrows-start-disabled")
            try Expect.false(html(SnapRail(label: "x", hintKey: nil, items: { [] }).node()).contains("wc-rail__hint"), "rail.no-hint")

            let chips = html(FilterChips(
                label: "Probleem",
                target: "grid",
                all: .init(value: "x", label: "Alle", count: 3, status: "Alle 3"),
                options: [.init(value: "angst", label: "Angst", count: 1, status: "1 over angst")],
                parameter: "probleem"
            ).node())
            try Expect.true(chips.contains("data-target=\"grid\"") && chips.contains("data-param=\"probleem\""), "chips.target")
            try Expect.equal(chips.components(separatedBy: "aria-pressed=\"true\"").count - 1, 1, "chips.one-chosen")
            try Expect.true(chips.contains("data-status=\"1 over angst\""), "chips.status")
            try Expect.true(html(HTML.div(FilterChips.item(["a", "b"])) {}).contains("data-filter-values=\"a b\""), "chips.item")

            let card = ReviewCard(text: "Een.\nTwee.", author: "Sophie Hafkamp", date: "5 mei 2026", datetime: "2026-05-05", rating: 5, tags: ["Angst"], filterValues: ["angst"], variant: .compact)
            let cardHTML = html(card.node())
            try Expect.equal(card.initials, "SH", "card.initials")
            try Expect.true(cardHTML.contains("class=\"wc-review wc-review--compact\""), "card.one-class")
            try Expect.true(cardHTML.contains("data-filter-values=\"angst\"") && cardHTML.contains("data-review-cut"), "card.filter-and-cut")
            try Expect.equal(cardHTML.components(separatedBy: "<p>").count - 1, 2, "card.paragraphs")
            // "Lees meer" opens the reader; the card never opens in place
            try Expect.true(cardHTML.contains("aria-haspopup=\"dialog\"") && cardHTML.contains("data-next=\"Volgende\"") && !cardHTML.contains("aria-expanded"), "card.more-opens-reader")
            try Expect.true(cardHTML.contains("lang=\"nl\"") && !cardHTML.contains("<template"), "card.lang-without-translation")
            let translated = html(ReviewCard(text: "Een.", language: "nl", translation: .init(text: "One.", language: "en", label: "English", note: "By Google"), author: "A", variant: .compact).node())
            try Expect.true(translated.contains("<template class=\"wc-review__translation\" lang=\"en\"") || (translated.contains("<template") && translated.contains("data-label=\"English\"") && translated.contains("data-original-label=\"Nederlands\"")), "card.translation-template")
            try Expect.true(translated.contains("data-note=\"By Google\"") && translated.contains("One."), "card.translation-text")
            let replied = html(ReviewCard(text: "Top.", reply: .init(text: "Dank!", by: "Hondenmeesters", date: "15 december 2026", datetime: "2026-12-15"), author: "A", variant: .compact).node())
            try Expect.true(replied.contains("wc-review__reply") && replied.contains("Reactie van Hondenmeesters") && replied.contains("datetime=\"2026-12-15\"") && replied.contains("Dank!"), "card.reply")
            if let by = replied.range(of: "wc-review__by"), let answer = replied.range(of: "wc-review__reply\"") {
                try Expect.true(by.lowerBound < answer.lowerBound, "card.reply-after-author")
            } else {
                try Expect.true(false, "card.reply-after-author")
            }
            try Expect.true(!cardHTML.contains("wc-review__reply\""), "card.no-reply")
            try Expect.true(!ReviewCard.css().render().contains("data-open") && ReviewCard.css().render().contains("wc-review-reader"), "card.reader-styles")
            let featured = html(ReviewCard(text: "Lang.", author: "A.B.", pull: "Kort.", route: .init(lead: "Ook?", label: "Meer", href: "/x"), variant: .featured).node())
            try Expect.true(featured.contains("wc-review__pull") && !featured.contains("data-review-cut") && featured.contains("href=\"/x\""), "card.featured")

            let summary = html(RatingSummary(average: 4.9, count: 39, distribution: [5: 36, 4: 2, 1: 1], latest: .init(datetime: "2026-11-17", shown: "17 november 2026")).node())
            try Expect.true(summary.contains("4,9") && summary.contains("data-relative"), "summary.value-and-latest")
            try Expect.true(summary.contains("--wc-rating-summary-share: 92%") && summary.contains("--wc-rating-summary-share: 0%"), "summary.shares")

            let ring: RegionMap.Ring = [[4.6, 52.6], [4.9, 52.6], [4.9, 52.9], [4.6, 52.9], [4.6, 52.6]]
            let map = html(RegionMap(
                title: "Werkgebied",
                summary: "Kaart",
                outline: [ring],
                areas: [.init(name: "Alkmaar", shape: [ring], highlighted: true)],
                places: [.init(name: "Alkmaar", lon: 4.75, lat: 52.63, emphasis: .core), .init(name: "Heiloo", lon: 4.7, lat: 52.6, labeled: false)],
                focus: .init(lon: 4.75, lat: 52.63, radiusKm: 15)
            ).node())
            try Expect.true(map.contains("data-place=\"Alkmaar\"") && map.contains("wc-region-map__area--highlighted"), "map.places-and-areas")
            // the focus: an even tint on the land (reach) and a dashed ring
            try Expect.true(map.contains("wc-region-map__reach") && map.contains("wc-region-map__focus"), "map.focus")
            try Expect.equal(map.components(separatedBy: "wc-region-map__label").count - 1, 2, "map.core-labelled-near-not")

            let places = html(PlaceList(groups: [.init(title: "Kern", places: [.init("Alkmaar", core: true), .init("Heiloo", href: "/heiloo")])]).node())
            try Expect.true(places.contains("data-place=\"Heiloo\"") && places.contains("href=\"/heiloo\"") && places.contains("<h3"), "places.chips")

            try Expect.equal(AreaCheck.normalized("Gemeente  Bergen-op-Zoom"), "bergen op zoom", "check.normalized")
            try Expect.equal(AreaCheck.normalized("Café's"), "cafes", "check.accents")
            let check = AreaCheck(
                entries: [.init("Alkmaar", zone: "core"), .init("Hollands Kroon", zone: "region", suggested: false)],
                zones: [.init(id: "core", title: "Ja: {place}", message: "", tone: .success), .init(id: "region", title: "Ook {place}", message: "", tone: .info)],
                unknown: .init(id: "unknown", title: "Onbekend </script>", message: "", tone: .warning)
            )
            let checkHTML = html(check.node())
            try Expect.true(checkHTML.contains("<option value=\"Alkmaar\"") && !checkHTML.contains("<option value=\"Hollands Kroon\""), "check.suggestions")
            try Expect.true(check.data.contains("\"hollands kroon\":\"region\"") && !check.data.contains("</script>"), "check.data")
            try Expect.false(check.data.contains("pdok"), "check.no-lookup-by-default")
            let looked = AreaCheck(entries: [], zones: [], unknown: .init(id: "unknown", title: "?", message: "", tone: .warning), lookup: .pdok)
            try Expect.true(looked.data.contains("api.pdok.nl") && looked.data.contains("{municipality}"), "check.pdok-lookup")
            let trip = AreaCheck(entries: [.init("Heiloo", zone: "core", lon: 4.7, lat: 52.6)], zones: [], unknown: .init(id: "unknown", title: "?", message: "", tone: .warning), trip: .init(origin: "Alkmaar", lon: 4.75, lat: 52.63))
            try Expect.true(trip.data.contains("\"heiloo\":[4.7,52.6]") && trip.data.contains("\"origin\":\"Alkmaar\""), "check.trip-data")
            try Expect.true(check.data.contains("\"trip\":null") || !check.data.contains("\"trip\""), "check.no-trip-by-default")

            let news = html(NewsCard(kind: "In de media", date: "20 oktober 2025", datetime: "2025-10-20", title: "PowNed", links: [.init(label: "Artikel", href: "https://x"), .init(label: "Video", href: "https://y")], id: "powned", filterValues: ["press"], variant: .featured, level: 2).node())
            try Expect.true(news.contains("class=\"wc-news wc-news--featured\"") && news.contains("id=\"powned\"") && news.contains("<h2"), "news.card")
            try Expect.equal(news.components(separatedBy: "wc-news__link--primary").count - 1, 1, "news.one-primary")
            try Expect.true(news.contains("noopener") && news.contains("data-filter-values=\"press\""), "news.external-and-filter")

            let feed = PostFeed(
                [
                    .init(id: "powned", by: [.init("Site", mark: "ST")], date: "20 oktober 2025", datetime: "2025-10-20", words: "Samen gemaakt.", cards: [.init("PowNed", tag: .init("In de media"), href: "https://x", external: true)], links: [.init("Video", href: "https://y")], facets: ["soort": ["press"]]),
                    .init(by: [.init("Ada Lovelace"), .init("Bo")], date: "1 mei 2025", datetime: "2025-05-01", words: "Hoi", media: [.image(.init(src: "/a.webp", alt: "Hond")), .video(.init(src: "/b.mp4", poster: .init(src: "/b.webp", alt: "Training", width: 9, height: 16)))], cards: [.init("Film", href: "https://z", external: true, image: .init(src: "/z.webp", alt: ""), playable: true)], facets: ["soort": ["bericht"]]),
                ],
                facets: [.init("soort", label: "Soort", options: [.init("press", "In de media"), .init("bericht", "Bericht")])],
                copy: .init(count: "{n} berichten", countOf: "{n} van {total} berichten", and: "en"),
                id: "news",
                level: 2
            )
            let feedHTML = feed.node().map { html($0) }.joined()
                .replacingOccurrences(of: ">\\s+", with: ">", options: .regularExpression)
                .replacingOccurrences(of: "\\s+<", with: "<", options: .regularExpression)
            try Expect.true(feedHTML.contains("id=\"powned\"") && feedHTML.contains("data-soort=\"press\"") && feedHTML.contains("<h2 class=\"wc-feed__title\""), "feed.post")
            try Expect.true(feedHTML.contains("data-facet=\"soort\" data-value=\"press\"") && feedHTML.contains("2 berichten"), "feed.filters")
            try Expect.true(feedHTML.contains("Ada Lovelace en Bo") && feedHTML.contains(">AL<") && feedHTML.contains(">ST<"), "feed.authors")
            try Expect.true(feedHTML.contains("noopener") && !feedHTML.contains("<iframe") && !feedHTML.contains("type=\"search\""), "feed.external-links-and-no-search")
            try Expect.true(feedHTML.contains("href=\"#powned\""), "feed.permalink")
            try Expect.true(feedHTML.contains("wc-feed__media--set") && feedHTML.contains("poster=\"/b.webp\"") && feedHTML.contains("preload=\"none\""), "feed.media")
            try Expect.equal(feedHTML.components(separatedBy: "wc-feed__play").count - 1, 1, "feed.playable-card")

            let product = RecommendedProduct(
                id: "lijn",
                name: "Lijn",
                brand: "Merk",
                summary: "Een lijn.",
                recommendation: .preferred,
                links: [
                    .init(label: "Fabrikant", url: URL(string: "https://maker.test")!, kind: .manufacturer),
                    .init(label: "Winkel", url: URL(string: "https://shop.test")!, kind: .affiliateReseller, referral: .init(relationship: .affiliate, disclosure: "Wij ontvangen een vergoeding.")),
                ],
                specification: .line([.init("Lengte", "10 m")]),
                suitableFor: ["wandelen"]
            )
            let productHTML = html(ProductCard(product, listNotes: [.init(list: "puppy", label: "Voor een pup", text: "Licht.")], filterValues: ["puppy"]).node())
            try Expect.true(productHTML.contains("href=\"https://shop.test\"") && productHTML.contains("wc-product__button") && productHTML.contains("sponsored"), "product.primary-is-the-reseller")
            try Expect.true(productHTML.contains("Wij ontvangen een vergoeding.") && productHTML.contains("wc-product__disclosure"), "product.disclosure")
            try Expect.true(productHTML.contains("data-list-note=\"puppy\"") && productHTML.contains("data-filter-values=\"puppy\""), "product.list-note-and-filter")
            try Expect.true(productHTML.contains("Lengte") && productHTML.contains("https://maker.test"), "product.details")
            let linked = html(ProductCard(product, href: "/materieel/lijn/", shopHref: "/naar/lijn").node())
            try Expect.true(linked.contains("href=\"/materieel/lijn/\"") && linked.contains("href=\"/naar/lijn\"") && !linked.contains("href=\"https://shop.test\""), "product.own-links")

            // the docs tree: a rule that names its container twice matches nothing,
            // and the reset is as specific as `ul` + a class: the indent must be too
            let tree = DocsSiteTree.stylesheet().render()
            let container = ":is(.wc-contents, .wc-docs-tree-panel)"
            for rule in tree.components(separatedBy: "}") {
                let selectors = (rule.components(separatedBy: "{").first ?? "").replacingOccurrences(of: container, with: "@")
                for selector in selectors.components(separatedBy: ",") {
                    try Expect.true(selector.filter { $0 == "@" }.count < 2, "docs-tree.container-once: \(selector)")
                }
            }
            try Expect.true(tree.contains(container + " .wc-docs-tree ul.wc-docs-tree__children"), "docs-tree.children-indented")
            let contents = html(ContentsRail(entries: [.init(target: "a", number: "Artikel 1", title: "Definities"), .init(target: "b", title: "Betaling")]).node())
            try Expect.true(contents.contains("data-contents") && contents.contains("data-position=\"{n} van {total}\""), "contents.markers")
            try Expect.equal(contents.components(separatedBy: "aria-current=\"location\"").count - 1, 1, "contents.first-current")
            try Expect.true(contents.contains("href=\"#b\"") && contents.contains("data-contents-target=\"b\"") && contents.contains("wc-contents__number"), "contents.entries")
            try Expect.false(html(ContentsRail(entries: [], showsProgress: false).node()).contains("wc-contents__progress"), "contents.no-progress")
            try Expect.true(html(ContentsRail(entries: [], below: ".bar").node()).contains("data-below=\".bar\"") && !contents.contains("data-below"), "contents.below")
            return []
        },
    ]
}
