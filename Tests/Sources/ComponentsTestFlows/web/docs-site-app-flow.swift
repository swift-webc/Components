import Constructors
import DSL
import HTML
import TestFlows
import WebComponents

enum DocsSiteAppFlowSuite: TestFlowRegistry {
    static let title = "Docs site app"

    static let flows: [TestFlow] = [
        TestFlow(
            "docs-site-app",
            title: "DocsSite routes from its model; the app wraps hubs in one shell",
            tags: [
                "docs",
                "site",
            ]
        ) {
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
            let site = DocsSite(
                id: "fixture-docs",
                title: "Fixture docs",
                projects: [tool]
            )

            try Expect.equal(
                site.routes.map { $0.href(in: site) },
                ["/", "/tool/", "/tool/overview/"],
                "docs-site-app.routes"
            )
            try Expect.equal(site.route(href: "/tool/overview")?.project?.id, "tool", "docs-site-app.lookup")
            try Expect.equal(site.route(href: "/missing/") == nil, true, "docs-site-app.missing")

            let chrome = DocsSite.App.Chrome(
                block: "fx-docs-app",
                header: { _ in [HTML.header(["class": "fx-header"]) {}] },
                footer: { .body([HTML.footer(["class": "fx-footer"]) {}]) },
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
            let hub = DocsSite.App.Hub(title: "Docs", lead: "Everything")

            guard let route = site.route(href: "/tool/") else {
                throw TestFlowAssertionFailure(label: "docs-site-app.project-route", message: "expected the project route")
            }

            let rendered = DocsSite.App(site: site, route: route, hub: hub, chrome: chrome)
                .nodes
                .body
                .snippet()

            try Expect.true(rendered.contains("fx-docs-app fx-docs-app--hub fx-docs-app--with-footer"), "docs-site-app.shell-class")
            try Expect.true(rendered.contains("fx-header"), "docs-site-app.header")
            try Expect.true(rendered.contains("fx-footer"), "docs-site-app.footer")

            return [
                .field("routes", "\(site.routes.count)"),
            ]
        },
    ]
}
