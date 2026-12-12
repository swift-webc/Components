import HTML
import Primitives
import TestFlows
import WebComponents

enum FormFlowFlowSuite: TestFlowRegistry {
    static let title = "Link flow"

    static let flows: [TestFlow] = [
        TestFlow(
            "form-flow-markup",
            title: "FormFlow renders its configuration and the bindings its runtime reads",
            tags: [
                "flow",
                "forms",
            ]
        ) {
            let flow = FormFlow(
                .init(
                    id: "agreement",
                    link: .init(url: "https://api.example/decrypt", dataPath: "decrypted"),
                    submit: .init(
                        url: "https://api.example/submit",
                        body: .object([
                            "encrypted": FormFlow.Source.token.value,
                            "agreement": FormFlow.Source.data("deliverable").value,
                            "termsInfo": FormFlow.Source.statics("terms").value,
                            "dog": FormFlow.Source.when(.field("dog"), ["name": FormFlow.Source.field("dog").value]),
                        ])
                    ),
                    statics: ["note": .string("</script><b>")],
                    mock: .init(data: .object(["name": .string("Ada")])),
                    captchaRefresh: [.init("status", ["captcha_refresh_required"])],
                    outcomes: [
                        .init(
                            when: [.init("status", ["validation_error"])],
                            title: "Check",
                            message: "Check your request.",
                            event: "form_submit_validation_error"
                        ),
                    ],
                    tracking: .init(id: "#agreement")
                )
            ) {
                FieldCard(
                    title: "Client",
                    rows: [
                        .field("Name", "data.name"),
                        .field("Price", "data.price", format: .fixed(2), template: "€ {}"),
                    ]
                ).element
                ConsentChecklist([
                    .init(id: "cb-offer") { HTML.text("I agree") },
                ]).element
                FormFlow.show(.ready, .sending) {
                    FormFlow.submitButton("Confirm")
                }
                FormFlow.error()
            }

            let html = flow.nodes.body.snippet()

            try Expect.true(html.contains("data-wc-flow=\"\""), "flow.root")
            try Expect.true(html.contains("data-state=\"loading\""), "flow.state")
            try Expect.true(html.contains("data-wc-flow-config"), "flow.config")
            try Expect.true(html.contains("\"$data.deliverable\""), "flow.body-source")
            try Expect.true(html.contains("\"$static.terms\""), "flow.static-source")
            try Expect.true(!html.contains("</script><b>"), "flow.config-escaped")
            try Expect.true(html.contains("data-wc-format=\"fixed:2\""), "flow.format")
            try Expect.true(html.contains("data-wc-template=\"€ {}\""), "flow.template")
            try Expect.true(html.contains("data-wc-gate"), "flow.gate")
            try Expect.true(html.contains("data-wc-show=\"ready sending\""), "flow.show")
            try Expect.true(html.contains("data-wc-submit"), "flow.submit")
            try Expect.true(html.contains("\"$when\":\"$field.dog\""), "flow.when")
            try Expect.true(html.contains("\"link\":{"), "flow.link")
            try Expect.true(flow.nodes.scripts.count == 1, "flow.runtime-inline")
            try Expect.true(html.contains("\"captchaRefresh\":[{\"path\":\"status\",\"values\":[\"captcha_refresh_required\"]}]"), "flow.captcha-refresh")
            try Expect.true(html.contains("\"kind\":\"warning\"") && html.contains("\"event\":\"form_submit_validation_error\""), "flow.outcomes")
            try Expect.true(html.contains("\"tracking\":{\"dataLayer\":true,\"global\":\"analytics\",\"id\":\"#agreement\"}"), "flow.tracking")

            let css = FormFlow.stylesheet().render()
            try Expect.true(css.contains("var(--wc-color-brand, #1f2328)"), "flow.tokens")

            return [
                .field("html", "\(html.count) bytes"),
            ]
        },
        TestFlow(
            "autocomplete-list-and-field",
            title: "Autocomplete registers its list, marks its field and styles the listbox",
            tags: [
                "flow",
                "forms",
            ]
        ) {
            let list = Autocomplete.List(
                name: "breeds",
                options: ["Duitse Herder", "Mechelse Herder"],
                aliases: ["Malinois": "Mechelse Herder"],
                locale: "nl"
            )
            let source = list.scriptSource
            try Expect.true(source.hasPrefix("(window.wcAutocompleteLists = window.wcAutocompleteLists || {})[\"breeds\"] = {"), "autocomplete.register")
            try Expect.true(source.contains("\"aliases\":{\"Malinois\":\"Mechelse Herder\"}"), "autocomplete.aliases")
            try Expect.true(source.contains("\"limit\":12") && source.contains("\"locale\":\"nl\""), "autocomplete.settings")

            let inline = HTMLFragment([list.inline]).snippet()
            try Expect.true(inline.contains("data-wc-autocomplete-list=\"breeds\""), "autocomplete.inline")

            let field = FormFields(
                id: "lead",
                items: [
                    .input(name: "dog_breed", label: "Breed", suggestions: "breeds"),
                    .input(name: "phone", label: "Phone", kind: .phone, pattern: "[0-9 ]{8,}"),
                ]
            ).nodes.body.snippet()
            try Expect.true(field.contains("data-wc-autocomplete=\"breeds\"") && field.contains("autocomplete=\"off\""), "autocomplete.field")
            try Expect.true(field.contains("pattern=\"[0-9 ]{8,}\""), "fields.pattern")

            let styled = FormFlow(
                .init(id: "offer", submit: .init(url: "https://api.example/lead", body: .object([:]))),
                includeScript: false,
                className: "offer-form",
                attributes: ["data-offer-form": "", "id": "ignored"]
            ) {}.nodes.body.snippet()
            try Expect.true(styled.contains("class=\"wc-form-flow offer-form\"") && styled.contains("data-offer-form") && styled.contains("id=\"offer\""), "flow.root-attributes")

            let css = Autocomplete.stylesheet().render()
            try Expect.true(css.contains(".wc-autocomplete__list") && css.contains(".wc-autocomplete__option.is-active"), "autocomplete.css")

            return [
                .field("list", "\(source.count) bytes"),
            ]
        },
        TestFlow(
            "form-fields-markup",
            title: "FormFields renders inputs, choices, revealed groups and the gate",
            tags: [
                "flow",
                "forms",
            ]
        ) {
            let form = FormFields(
                id: "intake",
                items: [
                    .input(name: "date", label: "Date", kind: .date(today: true, locked: true), required: true),
                    .section("About you"),
                    .choice(name: "previous_dogs", label: "Dogs before?", options: [.init("yes", "Yes"), .init("no", "No")]),
                    .revealed(when: "previous_dogs", equals: "yes", items: [
                        .input(name: "count", label: "How many?", kind: .number(minimum: 0)),
                    ]),
                    .longText(name: "notes", label: "Notes", rows: 3),
                ]
            )

            let html = form.nodes.body.snippet()

            try Expect.true(html.contains("data-wc-gate"), "form.gate")
            try Expect.true(html.contains("data-wc-today=\"locked\""), "form.today")
            try Expect.true(html.contains("type=\"radio\" name=\"previous_dogs\" value=\"yes\""), "form.choice")
            try Expect.true(html.contains("data-wc-show-when=\"previous_dogs=yes\""), "form.revealed")
            try Expect.true(html.contains("min=\"0\""), "form.number-minimum")
            try Expect.true(html.contains("rows=\"3\""), "form.rows")
            try Expect.true(html.contains("for=\"intake-notes\""), "form.label-for")

            return []
        },
        TestFlow(
            "availability-calendar-markup",
            title: "AvailabilityCalendar renders as a gating FormFlow component with its configuration",
            tags: [
                "flow",
                "calendar",
            ]
        ) {
            let calendar = AvailabilityCalendar(
                .init(
                    name: "availability",
                    slots: [.init(id: "A", label: "Morning", from: "10:00", to: "14:00")],
                    requirement: .init(sessionsPath: "sessions", perSession: 2, maximum: 20),
                    closedWeekdaysPath: "closed"
                )
            )

            let html = calendar.nodes.body.snippet()

            try Expect.true(html.contains("data-wc-component=\"availability\""), "calendar.component")
            try Expect.true(html.contains("data-wc-name=\"availability\""), "calendar.name")
            try Expect.true(html.contains("data-wc-gate"), "calendar.gate")
            try Expect.true(html.contains("\"from\":\"10:00\""), "calendar.slots")
            try Expect.true(html.contains("\"closedWeekdaysPath\":\"closed\""), "calendar.closed")
            try Expect.true(html.contains("data-wc-grid"), "calendar.grid")
            try Expect.true(calendar.nodes.scripts.count == 1, "calendar.runtime-inline")
            try Expect.equal(FormFlow.Source.component("availability").value, .string("$component.availability"), "calendar.source")
            try Expect.equal(FormFlow.Source.provider("analytics.attribution").value, .string("$provider.analytics.attribution"), "provider.source")
            try Expect.true(FormFlow.runtimeSource.contains("source.startsWith(\"$provider.\")"), "provider.runtime")

            return []
        },
        TestFlow(
            "help-prompt-markup",
            title: "HelpPrompt renders a sticky help line with its link",
            tags: [
                "site",
                "help",
            ]
        ) {
            let html = HelpPrompt(text: "Need help?", linkText: "Help page", href: "/support", id: "help").nodes.body.snippet()

            try Expect.true(html.contains("id=\"help\""), "help.id")
            try Expect.true(html.contains("wc-help wc-help--sticky"), "help.sticky")
            try Expect.true(html.contains("href=\"/support\""), "help.href")
            try Expect.true(html.contains("rel=\"noopener noreferrer\""), "help.new-tab")
            try Expect.true(HelpPrompt.stylesheet().render().contains("prefers-reduced-motion"), "help.reduced-motion")

            return []
        },
    ]
}
