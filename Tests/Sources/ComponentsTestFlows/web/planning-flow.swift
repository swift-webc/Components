import Constructors
import CSS
import HTML
import JS
import TestFlows
import WebComponents

/// Issue and matter lists, the differences, UX flows and page trees
/// (`Planning`), and a record's stage.
enum PlanningFlowSuite {
    static let issues = IssueList(
        title: "open",
        issues: [
            .bug("B1", "The button moves", area: "Form", kind: .interface, severity: 4.5, opened: "2026-01-05", location: "On hover", happens: "It moves.", why: "A width.", fix: "Keep the width."),
        ]
    )

    static let matters = MatterList(
        title: "to decide",
        matters: [
            .init(
                id: "M1",
                title: "Two periods?",
                topic: "Offer",
                location: "Two pages",
                blocking: true,
                decides: "Ada",
                known: "They differ.",
                figures: {
                    [
                        ValueDiff(sources: ["One", "Two"], rows: [.init(field: "Period", cells: [.init("4 weeks"), .init("6 weeks")], proposed: "6 weeks")]).node,
                        WordingDiff(before: .init(label: "Now", text: "within a <day>"), after: .init(label: "Draft", text: "within a week")).node,
                    ]
                },
                proposal: "Six."
            ),
        ]
    )

    static let flow = UXFlow(
        id: "pick",
        title: "Pick",
        screens: [("home", .init("Home", job: .enter)), ("form", .init("Form", job: .commit))],
        moves: [("home", "form", .init("start"))],
        pathways: [("all", "Everyone", ["home", "form"])],
        entries: ["home"]
    )

    static func source(
        _ script: JSScript
    ) -> String {
        guard case .inline(let source, _) = script else { return "" }
        return source.code
    }

    static let suite = TestSuite("planning", title: "Planning parts and record stages", tests: [
        Test("planning-lists", title: "issue and matter lists render on the theme's roles, figures included") {
            let html = [issues.node, matters.node].snippet()
            try Expect.true(html.contains("id=\"B1\"") && html.contains("id=\"M1\""), "planning.anchors")
            try Expect.true(html.contains("1 of 1</b> disagree"), "planning.values")
            try Expect.true(html.contains("&lt;day&gt;") && !html.contains("<day>"), "planning.escaped")
            try Expect.true([UXFlowFigure(flow: flow, caption: "The flow").node].snippet().contains("<svg"), "planning.flow")
        },
        Test("planning-stylesheet", title: "the sheet uses only the theme's own names and wins inside a chapter body") {
            let css = Planning.stylesheet().render()
            for name in ["--ink", "--paper", "--line", "--mute", "--soft", "--warm"] {
                try Expect.false(css.contains("var(\(name))"), "planning.no-\(name)")
            }
            try Expect.true(css.contains(":root .wc-tracker"), "planning.specific")
        },
        Test("planning-resets", title: "a reset keeps its selector whole and weighs less than a part's own rule") {
            let css = Planning.stylesheet().render()
            try Expect.true(css.contains(":root :where(.wc-tracker, .wc-diff, .wc-ux-flow, .wc-page-tree, .wc-scenario) :is(ul, ol)"), "planning.reset-selector")
            try Expect.false(css.contains(", :root ul"), "planning.reset-not-split")
        },
        Test("planning-script", title: "the page's log names the service, the script is the same everywhere") {
            let log = [Tracker.log(.init(path: "/_items", nameKey: "example.who"))].snippet()
            try Expect.true(log.contains("data-tracker-log=\"/_items\"") && log.contains("data-tracker-name-key=\"example.who\""), "planning.service")
            try Expect.true(log.contains("hidden"), "planning.log-hidden")
            let script = source(Tracker.script())
            try Expect.false(script.contains("</script>") || script.contains("__SERVICE__") || script.contains("__NAME_KEY__"), "planning.script-complete")
        },
        Test("planning-page-tree", title: "a plan against the live tree counts what it adds and removes") {
            let page = Site.Page(host: "example.org", path: ["a"], title: "A")
            let tree = PageTreeComparison(site: "example.org", pages: [page], changes: [.add(href: "/b/", title: "B", note: "New"), .remove(href: page.href, note: "Old")])
            try Expect.equal(tree.counts[.added, default: 0], 1, "planning.added")
            try Expect.equal(tree.counts[.removed, default: 0], 1, "planning.removed")
        },
        Test("planning-scenarios", title: "a scenario figure draws its parts once, writes every scenario out, and says which ids it does not know") {
            var canvas = ScenarioFigure.Canvas(width: 400, height: 200, label: "Two parts")
            canvas.part("a", "Browser", ["visitor"], x: 10, y: 10, width: 100)
            canvas.part("b", "Server <1>", x: 200, y: 10, width: 100)
            canvas.connection("ab", "M110 40 H200")
            let figure = ScenarioFigure(id: "two", canvas: canvas, scenarios: [
                .init(id: "hit", label: "Hit", active: ["a", "ab"], steps: ["Asks."], facts: [("Cost", "None")]),
                .init(id: "off", label: "Off", active: ["a"], down: ["b", "gone"], steps: ["Fails."]),
            ])
            let html = [figure.node].snippet()
            try Expect.true(html.contains("data-parts=\"a:active ab:active\"") && html.contains("b:down"), "scenarios.parts")
            try Expect.true(html.contains("Asks.") && html.contains("Fails."), "scenarios.written-out")
            try Expect.true(html.contains("Server &lt;1&gt;"), "scenarios.escaped")
            try Expect.equal(figure.unknownParts, ["gone"], "scenarios.unknown")
        },
        Test("planning-patch", title: "a patch marks added and removed lines and escapes them") {
            let html = [PatchDiff(file: "a.swift", lines: " let a = 1\n-<b>\n+<i>").node].snippet()
            try Expect.true(html.contains("wc-patch__line--del") && html.contains("wc-patch__line--add") && html.contains("&lt;i&gt;"), "patch.lines")
        },
        Test("docs-record-stage", title: "a record with a stage says where it stands above its chapter; one without says nothing") {
            let page = Site.Page(host: "example.org", path: ["plan"], title: "Plan")
            func record(_ stage: DocsCompendium.Stage?) -> DocsCompendium.Record {
                .init(id: "plan", kind: .decision, page: page, stage: stage, decides: ["Ada", "Bo"], revisions: [.init(.init(2026, 1, 5), .published, "First.")], sections: [])
            }
            let compendium = DocsCompendium(records: [record(.proposed)])
            let notice = compendium.chapter(record(.proposed)).notice().snippet()
            try Expect.true(notice.contains("Proposed") && notice.contains("Ada and Bo decide") && notice.contains("5 Jan 2026"), "stage.line")
            try Expect.true(compendium.chapter(record(nil)).notice().isEmpty, "stage.none")
        },
    ])
}
