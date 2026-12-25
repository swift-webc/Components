import Constructors
import DSL
import HTML
import JS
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
            "notifier-overlays",
            title: "Toasts sit in one named manual popover; the history is a native modal dialog",
            tags: [
                "notification",
                "a11y",
                "overlays",
            ]
        ) {
            let notifier = SiteNotifier(
                .init(copy: .dutch, report: .init(to: "help@example.org", subject: "Problem"))
            )
            let html = notifier.nodes.body.snippet()

            try Expect.true(html.contains("role=\"region\""), "notifier.region-role")
            try Expect.true(html.contains("aria-label=\"Meldingen\""), "notifier.region-name")
            try Expect.true(html.contains("popover=\"manual\""), "notifier.region-popover")
            try Expect.true(html.contains("<dialog") && html.contains("closedby=\"any\""), "notifier.history-dialog")
            try Expect.true(html.contains("aria-labelledby=\"wc-site-notifier-history-title\""), "notifier.history-name")
            try Expect.true(!html.contains("role=\"dialog\""), "notifier.no-aria-dialog")
            try Expect.true(!html.contains("aria-expanded"), "notifier.no-expanded-on-modal-opener")

            let css = SiteNotifier.css(model: notifier.model).render()
            try Expect.true(css.contains("forced-colors: active") || css.contains("forced-colors:active"), "notifier.forced-colors")
            try Expect.true(!css.contains("outline: none") && !css.contains("outline:none"), "notifier.no-outline-none")

            guard case .inline(let source, _) = SiteNotifier.script(model: notifier.model) else {
                throw TestFlowAssertionFailure(label: "notifier.script-inline", message: "expected an inline script")
            }
            let script = source.render()
            try Expect.true(script.contains("showModal()"), "notifier.show-modal")
            try Expect.true(script.contains("showPopover()"), "notifier.show-popover")
            try Expect.true(script.contains("dialog:modal"), "notifier.held-behind-modal")
            try Expect.true(script.contains("notice.type === \"loading\""), "notifier.loading-not-announced")

            return []
        },
        TestFlow(
            "form-flow-guide-pass",
            title: "FormFlow states, FormFields autocomplete and the calendar's names",
            tags: [
                "flow",
                "forms",
                "a11y",
            ]
        ) {
            let fields = [
                FormFields(
                    id: "support",
                    items: [
                        .input(name: "name", label: "Naam", autocomplete: "name"),
                        .input(name: "email", label: "E-mail", kind: .email, autocomplete: "work email"),
                        .checkbox(name: "privacy", label: [HTML.text("Akkoord")], required: true),
                    ]
                ).element,
            ].snippet()
            try Expect.true(fields.contains("autocomplete=\"name\""), "fields.autocomplete-option")
            try Expect.true(fields.contains("autocomplete=\"work email\"") && !fields.contains("autocomplete=\"email\""), "fields.autocomplete-replaces-kind")
            try Expect.equal(fields.components(separatedBy: "aria-invalid=\"false\"").count - 1, 3, "fields.aria-invalid-false")

            let consent = [ConsentChecklist([.init(id: "cb") { HTML.text("Ja") }]).element].snippet()
            try Expect.true(consent.contains("aria-invalid=\"false\""), "consent.aria-invalid-false")

            let sent = [FormFlow.show(.sent) { HTML.text("Verstuurd") }].snippet()
            try Expect.true(sent.contains("tabindex=\"-1\""), "flow.sent-focusable")
            let ready = [FormFlow.show(.ready) { HTML.text("Formulier") }].snippet()
            try Expect.true(!ready.contains("tabindex"), "flow.ready-not-focusable")

            let loading = [FormFlow.loading("Pagina laden")].snippet()
            try Expect.true(loading.contains("<progress") && !loading.contains("value="), "flow.loading-progress")
            try Expect.true(loading.contains("<label for=\"wc-form-flow-loading\""), "flow.loading-label")
            try Expect.true(loading.contains("data-wc-show=\"loading\""), "flow.loading-state")
            try Expect.true(!loading.contains("aria-live") && !loading.contains("role=\"status\""), "flow.loading-not-announced")

            let failed = [FormFlow.loadFailed(title: "Kon niet laden")].snippet()
            try Expect.true(failed.contains("data-wc-show=\"failed\"") && failed.contains("data-wc-load-error"), "flow.load-failed")
            try Expect.true(failed.contains("role=\"alert\"") && failed.contains("tabindex=\"-1\""), "flow.load-failed-alert")

            let flow = FormFlow(
                .init(
                    id: "planning",
                    submit: .init(url: "https://api.example/submit", fields: [("form", .form)]),
                    copy: .dutch
                )
            ) {
                FormFlow.error()
            }
            let html = flow.nodes.body.snippet()
            try Expect.true(html.contains("\"submitFailedMessage\":\"Je antwoorden zijn niet verstuurd."), "flow.copy-submit-failed")
            try Expect.true(html.contains("\"networkFailed\":\"Er is geen verbinding"), "flow.copy-network")

            let runtime = FormFlow.runtimeSource
            try Expect.true(runtime.contains("setAttribute(\"aria-invalid\", \"false\")"), "runtime.invalid-false")
            try Expect.true(!runtime.contains("removeAttribute(\"aria-invalid\")"), "runtime.invalid-not-removed")
            try Expect.true(runtime.contains("focusShown(\"sent\")"), "runtime.sent-focus")

            let calendar = AvailabilityCalendar(
                .init(
                    name: "availability",
                    slots: [.init(id: "A", label: "Ochtend", from: "09:00", to: "12:00")],
                    requirement: .init(sessionsPath: "sessions"),
                    locale: "nl-NL",
                    copy: .dutch
                )
            ).nodes.body.snippet()
            try Expect.true(calendar.contains("aria-labelledby=\"wc-availability-availability-date\""), "calendar.panel-named")
            try Expect.true(calendar.contains("id=\"wc-availability-availability-date\""), "calendar.panel-heading-id")
            try Expect.true(calendar.contains("data-wc-panel-message"), "calendar.panel-message")
            try Expect.true(calendar.contains("Kies minstens {required} tijdslots in de kalender."), "calendar.invalid-copy")
            try Expect.true(calendar.contains("Verwijder {from}–{to} op {date}"), "calendar.remove-copy")
            try Expect.true(calendar.contains("{date}, {count} gekozen"), "calendar.chosen-copy")

            let calendarRuntime = AvailabilityCalendar.runtimeSource
            try Expect.true(calendarRuntime.contains("window.sessionStorage"), "calendar.session-storage")
            try Expect.true(!calendarRuntime.contains("flow.token"), "calendar.not-keyed-by-token")
            try Expect.true(!calendarRuntime.contains("flow.notify"), "calendar.no-toast-from-panel")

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
                drawer: { _ in nil },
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
