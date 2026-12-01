import Constructors
import HTML
import TestFlows
import WebComponents

/// The web platform guidance pass: semantics the components render.
enum PlatformGuidanceFlowSuite: TestFlowRegistry {
    static let title = "Platform guidance"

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
        return DocsSite(
            id: "fixture-docs",
            title: "Fixture docs",
            projects: [tool]
        )
    }()

    static let flows: [TestFlow] = [
        TestFlow(
            "form-flow-validation-markup",
            title: "FormFlow is one form with a submit button its runtime validates",
            tags: [
                "flow",
                "forms",
                "a11y",
            ]
        ) {
            var copy = FormFlow.Copy.dutch
            copy.loadFailedTitle = "Kon niet laden"

            let flow = FormFlow(
                .init(
                    id: "intake-flow",
                    link: .init(url: "https://api.example/decrypt"),
                    submit: .init(url: "https://api.example/submit", fields: [("form", .form)]),
                    copy: copy
                )
            ) {
                FormFields(
                    id: "intake",
                    items: [
                        .input(name: "name", label: "Naam", required: true),
                        .content([FormFlow.submitButton("Verstuur")]),
                    ]
                ).element
                ConsentChecklist([
                    .init(id: "cb-offer") { HTML.text("Akkoord") },
                ]).element
            }

            let html = flow.nodes.body.snippet()

            try Expect.true(html.contains("<form id=\"intake-flow\""), "flow.root-form")
            try Expect.true(html.contains("novalidate"), "flow.novalidate")
            try Expect.equal(html.components(separatedBy: "<form").count - 1, 1, "flow.one-form")
            try Expect.true(html.contains("data-wc-fields"), "flow.fields-group")
            try Expect.true(html.contains("type=\"submit\""), "flow.submit-type")
            try Expect.true(!html.contains("disabled"), "flow.submit-enabled")
            try Expect.true(html.contains("\"invalidRequired\":\"Vul dit veld in.\""), "flow.copy-invalid")
            try Expect.true(html.contains("id=\"cb-offer\"") && html.contains("required"), "flow.consent-required")

            let standalone = [FormFields(id: "alone", standalone: true, items: []).element].snippet()
            try Expect.true(standalone.hasPrefix("<form"), "fields.standalone-form")

            let runtime = FormFlow.runtimeSource
            try Expect.true(runtime.contains("aria-invalid"), "runtime.aria-invalid")
            try Expect.true(runtime.contains("aria-describedby"), "runtime.describedby")
            try Expect.true(runtime.contains("history.replaceState"), "runtime.token-replace-state")
            try Expect.true(runtime.contains("sessionStorage"), "runtime.token-session")

            return []
        },
        TestFlow(
            "navigation-menu-aria",
            title: "The nested menu names and points its submenu toggles and marks the current page",
            tags: [
                "navigation",
                "a11y",
            ]
        ) {
            let navigation = NavigationStructure(
                roots: [
                    NavigationNode(label: "Home", path: "/"),
                    NavigationNode(
                        label: "Diensten",
                        path: "/diensten",
                        children: [NavigationNode(label: "Training", path: "/diensten/training")]
                    ),
                ]
            )
            let menu = StandardNavigationMenu(navigation: navigation, currentPath: "/diensten/training/")
            let desktop = [menu.desktop_menu_html()].snippet()
            let mobile = [menu.mobile_menu_html()].snippet()

            try Expect.true(!desktop.contains("aria-haspopup"), "menu.no-haspopup")
            try Expect.true(desktop.contains("aria-controls=\"nested-navigation-menu-group-1\""), "menu.toggle-controls")
            try Expect.true(desktop.contains("id=\"nested-navigation-menu-group-1\""), "menu.group-id")
            try Expect.true(desktop.contains("aria-label=\"Submenu Diensten\""), "menu.toggle-label")
            try Expect.true(desktop.contains("aria-current=\"page\""), "menu.current")
            try Expect.equal(desktop.components(separatedBy: "aria-current").count - 1, 1, "menu.one-current")
            try Expect.true(mobile.contains("aria-controls=\"nested-navigation-menu-mobile-group-1\""), "menu.mobile-controls")

            return []
        },
        TestFlow(
            "notifier-toggle-name",
            title: "The notifier's history toggle is named with its count",
            tags: [
                "notification",
                "a11y",
            ]
        ) {
            let notifier = SiteNotifier(
                .init(copy: .dutch, report: .init(to: "help@example.org", subject: "Problem"))
            )
            let html = notifier.nodes.body.snippet()

            try Expect.true(html.contains("aria-label=\"Meldingen (0)\""), "notifier.toggle-label")

            return []
        },
        TestFlow(
            "docs-platform-semantics",
            title: "The docs app follows the OS theme early and uses search, dialog and caption",
            tags: [
                "docs",
                "a11y",
            ]
        ) {
            let head = DocsThemeScript.head.snippet()
            try Expect.true(head.contains("name=\"color-scheme\" content=\"light dark\""), "docs.color-scheme-meta")
            try Expect.true(head.contains("prefers-color-scheme: dark"), "docs.os-default")

            let theme = DocsThemeToggle.stylesheet().render()
            try Expect.true(theme.contains("color-scheme: light") || theme.contains("color-scheme:light"), "docs.color-scheme-root")

            let chrome = DocsSite.App.Chrome(
                block: "fx-docs-app",
                header: { _ in [] },
                drawer: { _ in nil }
            )
            let app = DocsSite.App(
                site: site,
                route: .home,
                hub: .init(title: "Docs", lead: "Everything", searchPlaceholder: "Zoek"),
                chrome: chrome
            ).nodes
            try Expect.true(app.head.snippet().contains("color-scheme"), "docs.app-head")
            let body = app.body.snippet()
            try Expect.true(body.contains("<search"), "docs.search-element")
            try Expect.true(body.contains("<dialog") && body.contains("closedby=\"any\""), "docs.drawer-dialog")

            let badge = DocsBrandBadge(markURL: "/mark.svg", fallbackText: "D").nodes.body.snippet()
            try Expect.true(!badge.contains("onload=") && !badge.contains("onerror="), "docs.badge-no-inline-handlers")
            try Expect.true(badge.contains("addEventListener('load'"), "docs.badge-listener")

            let table = DocsSwitchableTable(
                columns: [.init(id: "term", title: "Term", isRowHeader: true), .init(id: "meaning", title: "Meaning")],
                rows: [.init(id: "a", cells: [.init(expanded: "A"), .init(expanded: "First")])]
            ).nodes.body.snippet()
            try Expect.true(table.contains("<caption") && table.contains("Term, Meaning"), "docs.table-caption")

            return []
        },
        TestFlow(
            "docs-preview-index",
            title: "The docs index lists projects and categories as absolute links without script",
            tags: [
                "docs",
                "preview",
            ]
        ) {
            let index = DocsPreview.Index(
                site: site,
                destinationOrigin: "https://docs.example.org/",
                labels: .dutch
            ).nodes
            let html = index.body.snippet()

            try Expect.true(html.contains("href=\"https://docs.example.org/tool/\""), "index.project-link")
            try Expect.true(html.contains("href=\"https://docs.example.org/tool/overview/\""), "index.category-link")
            try Expect.true(html.contains("What it is"), "index.summary")
            try Expect.true(html.contains("Open de kennisbank"), "index.open-link")
            try Expect.true(!html.contains("hidden"), "index.no-hidden-panels")
            try Expect.true(index.scripts.isEmpty && !html.contains("<script"), "index.no-script")

            // inside a section with its own heading and link
            let embedded = DocsPreview.Index(
                site: site,
                destinationOrigin: "https://docs.example.org/",
                labels: .dutch,
                action: [],
                showsHeading: false
            ).nodes.body.snippet()
            try Expect.true(!embedded.contains("<h2") && !embedded.contains("<section"), "index.embedded-no-heading")
            try Expect.true(!embedded.contains("Open de kennisbank"), "index.embedded-no-action")
            try Expect.true(embedded.contains("href=\"https://docs.example.org/tool/overview/\""), "index.embedded-links")

            return []
        },
    ]
}
