import Primitives
import TestFlows
import WebComponents

enum SiteBackendFlowSuite: TestFlowRegistry {
    static let title = "Site backend"

    static let flows: [TestFlow] = [
        TestFlow(
            "site-backend-config",
            title: "SiteBackend bakes its configuration into one runtime script and lists its capabilities",
            tags: [
                "backend",
                "forms",
            ]
        ) {
            let model = SiteBackend.Model(
                capabilities: [
                    .submission("lead", url: "https://api.example/lead", idempotent: true),
                    .submission("contact", url: "https://api.example/contact"),
                    .token("captcha", url: "https://api.example/token"),
                    .read("lookup", url: "https://lookup.example/search"),
                    .beacon("stats", url: "https://api.example/collect"),
                ],
                notifier: "Notifier",
                copy: .dutch
            )
            let backend = SiteBackend(model)
            let source = SiteBackend.source(for: model)

            try Expect.true(backend.nodes.scripts.count == 1, "backend.one-script")
            try Expect.true(source.contains("\"globalName\":\"wcBackend\""), "backend.global")
            try Expect.true(source.contains("\"statusPath\":\"\\/_status\"") || source.contains("\"statusPath\":\"/_status\""), "backend.status-path")
            try Expect.true(source.contains("\"hostSuffix\":\".lan\""), "backend.environment")
            try Expect.true(source.contains("\"pollMS\":30000"), "backend.poll")
            try Expect.true(source.contains("\"confirmAfterMS\":600000"), "backend.confirm-after")
            try Expect.true(source.contains("Versturen staat even stil"), "backend.copy")
            try Expect.true(source.contains("Idempotency-Key"), "backend.idempotency")
            try Expect.true(source.contains("\"idempotent\":true") && source.contains("\"idempotent\":false"), "backend.idempotent-per-capability")
            try Expect.true(!source.contains("</script"), "backend.escaped")

            let manifest = SiteBackend.manifest(model)
            for kind in ["submission", "token", "read", "beacon"] {
                try Expect.true(manifest.contains("\"kind\" : \"\(kind)\""), "manifest.\(kind)")
            }

            return []
        },
        TestFlow(
            "site-backend-form-flow",
            title: "FormFlow names its backend and carries the waiting copy",
            tags: [
                "backend",
                "forms",
            ]
        ) {
            let flow = FormFlow(
                .init(
                    id: "lead",
                    submit: .init(url: "https://api.example/lead", fields: [("name", .field("name"))]),
                    copy: .dutch
                )
            ) {
                FormFlow.submitButton("Verstuur")
            }
            let html = flow.nodes.body.snippet()

            try Expect.true(html.contains("\"backend\":\"wcBackend\""), "flow.backend")
            try Expect.true(html.contains("Nu versturen?"), "flow.confirm-copy")
            try Expect.true(html.contains("\"waiting\":"), "flow.waiting-copy")
            try Expect.true(FormFlow.State.allCases.contains(.waiting), "flow.waiting-state")
            try Expect.true(FormFlow.stylesheet().render().contains("wc-form-flow__held"), "flow.held-style")

            let standalone = FormFlow(
                .init(
                    id: "plain",
                    submit: .init(url: "https://api.example/plain", fields: []),
                    backend: nil
                )
            ) {
                FormFlow.submitButton("Send")
            }
            try Expect.true(!standalone.nodes.body.snippet().contains("\"backend\""), "flow.no-backend")

            return []
        },
    ]
}
