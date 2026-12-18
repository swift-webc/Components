import Constructors
import CSS
import DSL
import Foundation
import TestFlows
import WebComponents

enum BuildInspectorFlowSuite: TestFlowRegistry {
    static let title = "Build inspector"

    static let flows: [TestFlow] = [
        TestFlow(
            "build-inspector-appearance",
            title: "The inspector's colours come from a theme, follow the system scheme by default, and hold no colours of their own",
            tags: ["inspector", "theme"]
        ) {
            let standard = Site.Inspection.standard.stylesheet.render()
            try Expect.true(standard.contains("color-scheme: light dark"), "system.default-scheme")
            try Expect.true(standard.contains("--wci-ink: light-dark(#1f2328, #e6edf3)"), "system.light-dark-from-standard-tokens")
            try Expect.true(standard.contains(".wc-inspector-document"), "page.document-root")

            // no colour outside the palette rule
            let palette = standard.components(separatedBy: "}").first ?? ""
            let rest = standard.dropFirst(palette.count)
            try Expect.true(rest.range(of: #"#[0-9a-fA-F]{3,6}\b"#, options: .regularExpression) == nil, "palette.only-source-of-colour")

            var tokens = Theme.Tokens.standard
            tokens.colors[.text] = .init(hex: 0x112233)
            let light = Site.Inspection.themed(tokens, scheme: .light).stylesheet.render()
            try Expect.true(light.contains("color-scheme: light") && !light.contains("light dark"), "light.fixed")
            try Expect.true(light.contains("--wci-ink: #112233"), "light.theme-token")
            let dark = Site.Inspection.themed(scheme: .dark).stylesheet.render()
            try Expect.true(dark.contains("color-scheme: dark") && dark.contains("--wci-ink: #e6edf3"), "dark.fixed")

            // a light-only theme borrows the standard dark roles
            var lightOnly = Theme.Tokens.standard
            lightOnly.darkColors = [:]
            let borrowed = Site.Inspection.themed(lightOnly).stylesheet.render()
            try Expect.true(borrowed.contains("--wci-ink: light-dark(#1f2328, #e6edf3)"), "dark.borrowed")
            return []
        },
    ]
}
