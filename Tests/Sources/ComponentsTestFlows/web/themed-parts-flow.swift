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

            let appearance = ThemeAppearance.selectable(key: "site-theme")
            let row = try Expect.notNil(appearance.toggle(), "appearance.toggle").node().render(options: .init(), indent: 0)
            try Expect.true(row.contains("wc-theme-toggle--labeled") && row.contains("class=\"wc-label\"") && row.contains("Weergave"), "appearance.labeled-row")
            try Expect.false(row.contains("--floating"), "appearance.inline")
            try Expect.isNil(ThemeAppearance.lightOnly.toggle(), "appearance.light-only")
            try Expect.true(appearance.stylesheet(.standard).render(options: .init()).contains("prefers-color-scheme: dark"), "appearance.follows-system")
            try Expect.false(ThemeAppearance.selectable(key: "k", initial: .light).stylesheet(.standard).render(options: .init()).contains("prefers-color-scheme"), "appearance.light-until-chosen")
            return []
        },
    ]
}
