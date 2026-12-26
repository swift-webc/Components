import Constructors
import CSS
import Foundation
import HTML
import Primitives

/// The build inspector's look. In builds with `.inspection` (test, local) a
/// "Build" button on every page opens a panel:
/// - an overview per build (the public build first, then this one): checks
///   failed, with warnings and passed, as three figures;
/// - this page: what it is (audience, listing, index, menu) and its findings;
/// - the checks, like a test suite, each with its findings;
/// - the site: every declared page by path, hidden ones as links.
/// `/_build/` is the same as a full page, with a table of every page.
/// Opening is a popover and `<details>`; the one script copies the report
/// (whole, or this page's part) as JSON. English, its colours from a theme
/// it is given (`themed`), in the system's scheme unless told otherwise,
/// scoped to its own roots so the page's theme stays as it is. It sits in the bottom-left corner beside whatever else docks
/// there (`--wc-dock-bottom-left`, which the notifier sets while it shows).
public extension Site.Inspection {
    /// The standard theme's neutral colours, in the system's scheme.
    static var standard: Self {
        themed()
    }

    /// The standard look, with the states a site's pages can be opened in.
    static func standard(
        presets: @escaping @Sendable (Site.Page) -> [Preset]
    ) -> Self {
        themed(presets: presets)
    }

    /// A state to open a page in: what a visitor chose earlier, carried in
    /// the link (`?probleem=…`). The panel lists them under "States", with
    /// a button that clears the tab's saved state.
    struct Preset: Sendable {
        public let label: String
        /// Appended to the page's address: `?probleem=uitvallen_lijn`.
        public let query: String

        public init(
            _ label: String,
            query: String
        ) {
            self.label = label
            self.query = query
        }
    }
}

enum BuildInspector {
    typealias Report = Site.BuildReport
    typealias Rule = Site.DiagnosticRule

    static let panelID = "wc-inspector-panel"

    // MARK: - Checks

    enum Status: String {
        case failed
        case warning
        case passed
        /// The check ran on nothing in this build.
        case skipped
    }

    /// A rule's result in one build: failed with an error finding, a warning
    /// with warnings only, passed otherwise (notices included), skipped when
    /// it ran on nothing. For a page check, `pages` is how many pages it ran
    /// on and `passing` how many of those have no warning or error.
    struct Result {
        let status: Status
        let findings: [Site.Diagnostic]
        let scope: Site.CheckRun.Scope
        let pages: Int
        let passing: Int
    }

    static func result(
        _ rule: Rule,
        in build: Build
    ) -> Result {
        let own = build.findings.filter { $0.rule == rule }
        let run = build.checks?.first { $0.rule == rule }
        let scope = run?.scope ?? (own.contains { $0.page == nil } ? .site : .page)
        let pages = run?.pages.count ?? 0
        let failing = Set(own.filter { $0.severity != .notice }.compactMap(\.page))
        let passing = run.map { $0.pages.filter { !failing.contains($0) }.count } ?? 0

        let status: Status
        if own.contains(where: { $0.severity == .error }) {
            status = .failed
        } else if own.contains(where: { $0.severity == .warning }) {
            status = .warning
        } else if let run, run.scope == .page, run.pages.isEmpty {
            status = .skipped
        } else if build.checks != nil, run == nil {
            status = .skipped
        } else {
            status = .passed
        }
        return .init(status: status, findings: own, scope: scope, pages: pages, passing: passing)
    }

    /// The area a rule belongs to: its id's prefix.
    static func area(
        _ rule: Rule
    ) -> String {
        switch rule.rawValue.split(separator: ".").first.map(String.init) ?? "" {
        case "meta": return "Metadata"
        case "index": return "Indexing"
        case "social": return "Social"
        case "content": return "Content"
        case "link": return "Links"
        case "graph": return "Site graph"
        case "schema": return "Structured data"
        case "img": return "Images"
        case "perf": return "Performance"
        case "a11y": return "Accessibility"
        case "facts": return "Facts"
        case "term": return "Terms"
        case "nav": return "Navigation"
        case "markdown": return "AI readiness"
        case "asset": return "Assets"
        case "html": return "Markup"
        case "conversion": return "Conversion"
        default: return "Build"
        }
    }

    /// The catalogue, plus any rule a finding names that it doesn't list.
    static func rules(
        _ report: Report
    ) -> [Rule] {
        var seen = Set(Rule.catalog)
        let extra = (report.findings + (report.publicFindings ?? [])).map(\.rule).filter { seen.insert($0).inserted }
        return Rule.catalog + extra
    }

    struct Build {
        let title: String
        let short: String
        let findings: [Site.Diagnostic]
        /// What each check ran on; nil in a report without it.
        let checks: [Site.CheckRun]?
    }

    /// The public build first (what goes live), then this one.
    static func builds(
        _ report: Report
    ) -> [Build] {
        var out: [Build] = []
        if let publicFindings = report.publicFindings {
            out.append(.init(title: "Public build", short: "public", findings: publicFindings, checks: report.publicChecks))
        }
        out.append(.init(title: "This build", short: report.environment, findings: report.findings, checks: report.checks))
        return out
    }

    // MARK: - Panel and page

    static func panel(
        _ report: Report,
        current page: Site.Page,
        presets: [Site.Inspection.Preset] = []
    ) -> any HTMLNode {
        let blocking = (report.publicFindings ?? report.findings).filter { $0.severity == .error }.count

        return HTML.div([Site.Inspection.marker: "", "class": "wc-inspector"]) {
            HTML.button(
                [
                    "type": "button",
                    "class": blocking > 0 ? "wc-inspector__launcher wc-inspector__launcher--blocking" : "wc-inspector__launcher",
                    "popovertarget": panelID,
                    "aria-label": "Open the build inspector",
                ]
            ) {
                HTML.span(["class": "wc-inspector__launcher-dot", "aria-hidden": "true"]) {}
                HTML.text("Build · \(report.environment)")
                if blocking > 0 {
                    HTML.span(["class": "wc-inspector__launcher-count"]) { HTML.text(String(blocking)) }
                }
                // script errors on this page, counted while it runs (`runtime`)
                HTML.span(HTML.attrs(["class": "wc-inspector__launcher-count wc-inspector__launcher-count--runtime", "data-inspector-errors": "", "title": "Script errors on this page"], .bool("hidden", true))) {}
            }
            HTML.div(["id": panelID, "class": "wc-inspector__panel", "popover": "auto", "aria-label": "Build inspector"]) {
                head(report, closable: true)
                HTML.div(["class": "wc-inspector__body"]) {
                    overview(report)
                    for comparison in report.comparisons {
                        HTML.details(["class": "wc-inspector__section"]) {
                            HTML.summary { HTML.text(changesTitle(comparison)) }
                            changes(comparison, page: page.href)
                        }
                    }
                    HTML.details(["class": "wc-inspector__section", "open": ""]) {
                        HTML.summary { HTML.text("This page") }
                        thisPage(report, page.href)
                    }
                    runtimeSections
                    if !presets.isEmpty {
                        states(presets, href: page.href)
                    }
                    HTML.details(["class": "wc-inspector__section"]) {
                        HTML.summary { HTML.text("Checks (\(rules(report).count))") }
                        HTML.p(["class": "wc-inspector__muted"]) {
                            HTML.text("Findings on this page; every finding is on the ")
                            HTML.a(Site.Inspection.pageHref) { HTML.text("dashboard") }
                            HTML.text(".")
                        }
                        checks(report, page: page.href)
                    }
                    HTML.details(["class": "wc-inspector__section"]) {
                        HTML.summary { HTML.text("Site (\(report.pages.count) pages)") }
                        siteTree(report, current: page.href)
                    }
                }
            }
        }
    }

    static func page(
        _ report: Report
    ) -> HTMLDocument {
        HTMLDocument(
            attributes: .init(html: ["lang": "en", "class": "wc-inspector-document"]),
            head: [
                HTML.meta(["charset": "utf-8"]),
                HTML.meta(["name": "viewport", "content": "width=device-width, initial-scale=1"]),
                HTML.meta(["name": "robots", "content": "noindex, nofollow"]),
                HTML.title("Build \(report.environment) · \(report.host)"),
                HTML.link(.stylesheet(href: Site.Inspection.stylesheetHref)),
                HTML.script(src: Site.Inspection.scriptHref, defer: true),
            ],
            body: [
                HTML.main([Site.Inspection.marker: "", "class": "wc-inspector wc-inspector--page"]) {
                    head(report, closable: false)
                    HTML.div(["class": "wc-inspector__body"]) {
                        overview(report)
                        for comparison in report.comparisons {
                            HTML.section(["class": "wc-inspector__section"]) {
                                HTML.h2 { HTML.text(changesTitle(comparison)) }
                                changes(comparison, page: nil)
                            }
                        }
                        HTML.section(["class": "wc-inspector__section"]) {
                            HTML.h2 { HTML.text("Checks (\(rules(report).count))") }
                            checks(report)
                        }
                        HTML.section(["class": "wc-inspector__section"]) {
                            HTML.h2 { HTML.text("Pages (\(report.pages.count))") }
                            pageTable(report)
                        }
                        HTML.section(["class": "wc-inspector__section"]) {
                            HTML.h2 { HTML.text("Site tree") }
                            siteTree(report, current: nil)
                        }
                    }
                },
            ]
        )
    }

    // MARK: - Head and overview

    static func head(
        _ report: Report,
        closable: Bool
    ) -> any HTMLNode {
        HTML.div(["class": "wc-inspector__head"]) {
            HTML.div(["class": "wc-inspector__identity"]) {
                HTML.p(["class": "wc-inspector__host"]) { HTML.text(report.host) }
                HTML.span(["class": "wc-inspector__env"]) { HTML.text(report.environment) }
            }
            HTML.div(["class": "wc-inspector__actions"]) {
                if closable {
                    HTML.a(Site.Inspection.pageHref, ["class": "wc-inspector__action"]) {
                        icon(.report)
                        HTML.span { HTML.text("Dashboard") }
                    }
                }
                HTML.a(Site.Inspection.reportHref, ["class": "wc-inspector__action"]) {
                    icon(.json)
                    HTML.span { HTML.text("JSON") }
                }
                copyButton("Copy report", scope: "report")
                if closable {
                    HTML.button(
                        [
                            "type": "button",
                            "class": "wc-inspector__action wc-inspector__action--icon",
                            "popovertarget": panelID,
                            "popovertargetaction": "hide",
                            "aria-label": "Close the inspector",
                        ]
                    ) {
                        icon(.close)
                    }
                }
            }
        }
    }

    static func overview(
        _ report: Report
    ) -> any HTMLNode {
        let rules = rules(report)

        return HTML.div(["class": "wc-inspector__overview"]) {
            for build in builds(report) {
                let results = rules.map { result($0, in: build) }
                let skipped = results.filter { $0.status == .skipped }.count
                HTML.div(["class": "wc-inspector__build"]) {
                    HTML.p(["class": "wc-inspector__build-title"]) {
                        HTML.strong { HTML.text(build.title) }
                        HTML.span(["class": "wc-inspector__muted"]) {
                            HTML.text(build.title == "Public build" ? " · what goes live" : " · \(build.short)")
                            if skipped > 0 {
                                HTML.text(" · \(skipped) n/a")
                            }
                        }
                    }
                    HTML.ul(["class": "wc-inspector__figures", "role": "list"]) {
                        figure(.failed, results.filter { $0.status == .failed }.count, "failed")
                        figure(.warning, results.filter { $0.status == .warning }.count, "warnings")
                        figure(.passed, results.filter { $0.status == .passed }.count, "passed")
                    }
                }
            }
        }
    }

    static func figure(
        _ status: Status,
        _ count: Int,
        _ label: String
    ) -> any HTMLNode {
        let quiet = count == 0 && status != .passed
        return HTML.li(["class": "wc-inspector__figure wc-inspector__figure--\(status.rawValue)\(quiet ? " wc-inspector__figure--quiet" : "")"]) {
            HTML.span(["class": "wc-inspector__ring"]) { HTML.text(String(count)) }
            HTML.span(["class": "wc-inspector__figure-label"]) { HTML.text(label) }
        }
    }

    // MARK: - Changes

    /// "Since live · 2 added, 5 fixed, 3 pages changed".
    static func changesTitle(
        _ comparison: Site.ReportComparison
    ) -> String {
        let since = comparison.against == "live" ? "Since live" : "Since the previous build"
        if comparison.isEmpty { return since + " · no changes" }
        var parts: [String] = []
        if !comparison.regressions.isEmpty { parts.append("\(comparison.regressions.count) regression\(comparison.regressions.count == 1 ? "" : "s")") }
        if !comparison.added.isEmpty { parts.append("\(comparison.added.count) added") }
        if !comparison.fixed.isEmpty { parts.append("\(comparison.fixed.count) fixed") }
        if !comparison.pages.isEmpty { parts.append("\(comparison.pages.count) page\(comparison.pages.count == 1 ? "" : "s") changed") }
        return since + " · " + parts.joined(separator: ", ")
    }

    /// Findings added and fixed (warnings and errors, public build) and
    /// what changed per page; with `page`, this page's changes come first.
    static func changes(
        _ comparison: Site.ReportComparison,
        page: String?
    ) -> any HTMLNode {
        let pages = comparison.pages.sorted { a, b in
            (a.href == page ? 0 : 1, a.href) < (b.href == page ? 0 : 1, b.href)
        }

        return HTML.div(["class": "wc-inspector__changes"]) {
            if comparison.isEmpty {
                HTML.p(["class": "wc-inspector__muted"]) { HTML.text("Nothing changed in the public build.") }
            }
            if !comparison.regressions.isEmpty {
                HTML.p(["class": "wc-inspector__group-title"]) { HTML.text("Regressions") }
                findingList(comparison.regressions, showPage: true)
            }
            if !comparison.added.isEmpty {
                HTML.p(["class": "wc-inspector__group-title"]) { HTML.text("Added") }
                findingList(comparison.added, showPage: true)
            }
            if !comparison.fixed.isEmpty {
                HTML.p(["class": "wc-inspector__group-title"]) { HTML.text("Fixed") }
                HTML.ul(["class": "wc-inspector__findings wc-inspector__findings--fixed", "role": "list"]) {
                    for finding in comparison.fixed {
                        HTML.li(["class": "wc-inspector__finding wc-inspector__finding--fixed"]) {
                            HTML.code { HTML.text(finding.rule.rawValue) }
                            if let href = finding.page {
                                HTML.a(href, ["class": "wc-inspector__finding-page"]) { HTML.text(href) }
                            }
                            HTML.span { HTML.text(finding.message) }
                        }
                    }
                }
            }
            if !pages.isEmpty {
                HTML.p(["class": "wc-inspector__group-title"]) { HTML.text("Pages") }
                HTML.ul(["class": "wc-inspector__page-changes", "role": "list"]) {
                    for change in pages {
                        HTML.li(change.href == page ? ["class": "wc-inspector__page-change is-current"] : ["class": "wc-inspector__page-change"]) {
                            HTML.a(change.href) { HTML.text(change.title) }
                            HTML.span(["class": "wc-inspector__href"]) { HTML.text(change.href) }
                            HTML.ul(["class": "wc-inspector__change-lines", "role": "list"]) {
                                for line in change.changes {
                                    HTML.li { HTML.text(line) }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - This page

    /// What happened while the page ran: script errors, and the analytics
    /// events it sent. Filled in by the inspector's script from what
    /// `runtime` collected since the page loaded.
    static var runtimeSections: [any HTMLNode] {
        [
            HTML.details(["class": "wc-inspector__section"]) {
                HTML.el(.summary, ["data-inspector-errors-title": ""]) { HTML.text("Runtime") }
                HTML.ul(["class": "wc-inspector__findings", "role": "list", "data-inspector-errors-list": ""]) {
                    HTML.li(["class": "wc-inspector__muted"]) { HTML.text("Collected while the page runs.") }
                }
            },
            HTML.details(["class": "wc-inspector__section"]) {
                HTML.el(.summary, ["data-inspector-events-title": ""]) { HTML.text("Events") }
                HTML.ul(["class": "wc-inspector__findings", "role": "list", "data-inspector-events-list": ""]) {
                    HTML.li(["class": "wc-inspector__muted"]) { HTML.text("The analytics events, as they fire.") }
                }
            },
        ]
    }

    /// The page in the states its site gave, and a way back to none.
    static func states(
        _ presets: [Site.Inspection.Preset],
        href: String
    ) -> any HTMLNode {
        HTML.details(["class": "wc-inspector__section"]) {
            HTML.summary { HTML.text("States (\(presets.count))") }
            HTML.p(["class": "wc-inspector__muted"]) { HTML.text("This page as a visitor sees it after choosing: the state goes in the link and stays for the tab.") }
            HTML.ul(["class": "wc-inspector__states", "role": "list"]) {
                for preset in presets {
                    HTML.li {
                        HTML.a(href + preset.query) { HTML.text(preset.label) }
                    }
                }
            }
            HTML.div(["class": "wc-inspector__row-actions"]) {
                HTML.button(["type": "button", "class": "wc-inspector__action", "data-inspector-clear-state": ""]) {
                    icon(.close)
                    HTML.span { HTML.text("Clear the saved state") }
                }
            }
        }
    }

    static func thisPage(
        _ report: Report,
        _ href: String
    ) -> any HTMLNode {
        let entry = report.page(href)
        let builds = builds(report)

        return HTML.div(["class": "wc-inspector__this-page"]) {
            if let entry {
                facts(entry)
                HTML.div(["class": "wc-inspector__row-actions"]) {
                    copyButton("Copy this page", scope: "page", href: href)
                }
                for build in builds {
                    let own = build.findings.filter { $0.page == href }
                    HTML.div(["class": "wc-inspector__group"]) {
                        HTML.p(["class": "wc-inspector__group-title"]) {
                            HTML.text(build.title)
                            HTML.span(["class": "wc-inspector__muted"]) {
                                HTML.text(" · " + (own.isEmpty ? "no findings on this page" : count(own)))
                            }
                        }
                        if !own.isEmpty {
                            findingList(own, showPage: false)
                        }
                    }
                }
            } else {
                HTML.p(["class": "wc-inspector__muted"]) { HTML.text("This page isn't declared.") }
            }
        }
    }

    static func facts(
        _ page: Report.Page
    ) -> any HTMLNode {
        HTML.dl(["class": "wc-inspector__facts"]) {
            fact("Page", page.title, detail: page.href)
            fact("Audience", page.audience == .internal ? "internal" : "everyone", detail: page.audience == .internal ? "test and local builds only" : nil)
            fact("Listing", page.listing == .listed ? "listed" : "unlisted", detail: page.listing == .listed ? "sitemap, llms.txt" : "reachable by link, noindex")
            fact("Index", page.noindex ? "noindex" : "indexable", detail: nil)
            fact("Markdown", page.markdown ? "yes" : "no", detail: nil)
            fact("Menu", navigation(page.navigation), detail: nil)
            fact("Kind", page.kind?.rawValue ?? "not declared", detail: nil)
            fact("Terms", page.terms.isEmpty ? "not declared" : page.terms.joined(separator: ", "), detail: page.terms.isEmpty ? nil : "primary first")
            if let summary = page.summary {
                fact("Summary", summary, detail: "\(summary.count) characters")
            }
            if let metrics = page.metrics {
                fact("Words", "\(metrics.words)", detail: "\(metrics.introWords) before the first h2")
                fact("Title", "\(metrics.titleLength) characters", detail: "description \(metrics.descriptionLength)")
                fact("Size", kilobytes(metrics.htmlBytes) + " HTML", detail: kilobytes(metrics.pageBytes) + " with assets")
                fact("Schema", metrics.schemaTypes.isEmpty ? "none" : metrics.schemaTypes.joined(separator: ", "), detail: nil)
                if let elements = metrics.elements {
                    fact("Elements", "\(elements)", detail: metrics.textShare.map { "text is \(Int(($0 * 100).rounded()))% of the HTML" })
                }
                if let styles = metrics.inlineStyleBytes, let scripts = metrics.inlineScriptBytes, let svg = metrics.inlineSVGBytes {
                    fact("Inline", kilobytes(styles + scripts + svg), detail: "CSS \(kilobytes(styles)), scripts \(kilobytes(scripts)), SVG \(kilobytes(svg))")
                }
                if let inlinks = metrics.inlinks, let content = metrics.contentInlinks {
                    fact("Linked from", "\(inlinks) page\(inlinks == 1 ? "" : "s")", detail: "\(content) from their content")
                }
            }
        }
    }

    static func fact(
        _ label: String,
        _ value: String,
        detail: String?
    ) -> any HTMLNode {
        HTML.div(["class": "wc-inspector__fact"]) {
            HTML.dt { HTML.text(label) }
            HTML.dd {
                HTML.text(value)
                if let detail {
                    HTML.span(["class": "wc-inspector__muted"]) { HTML.text(" · " + detail) }
                }
            }
        }
    }

    static func kilobytes(
        _ bytes: Int
    ) -> String {
        bytes >= 1_000_000 ? String(format: "%.1f MB", Double(bytes) / 1_000_000) : "\(max(1, bytes / 1000)) KB"
    }

    static func navigation(
        _ status: Report.Page.Navigation
    ) -> String {
        switch status {
        case .home: return "home"
        case .menu(let trail): return trail.joined(separator: " › ")
        case .excluded(let reason): return "excluded: \(reason)"
        case .unlisted: return "not in the menu (unlisted)"
        case .internal: return "not in the menu (internal)"
        }
    }

    // MARK: - Checks list

    /// Every check with its results; with `page`, the findings listed under
    /// each are that page's only (the panel), the counts stay the build's.
    static func checks(
        _ report: Report,
        page: String? = nil
    ) -> any HTMLNode {
        let builds = builds(report)
        let rules = rules(report)

        var areas: [String] = []
        for rule in rules where !areas.contains(area(rule)) {
            areas.append(area(rule))
        }

        return HTML.div(["class": "wc-inspector__areas"]) {
            for name in areas {
                HTML.p(["class": "wc-inspector__area"]) { HTML.text(name) }
                checkList(rules.filter { area($0) == name }, builds, page: page)
            }
        }
    }

    static func checkList(
        _ rules: [Rule],
        _ builds: [Build],
        page: String?
    ) -> any HTMLNode {
        HTML.ul(["class": "wc-inspector__checks", "role": "list"]) {
            for rule in rules {
                let results = builds.map { result(rule, in: $0) }
                let statuses = results.map(\.status)
                let worst: Status = statuses.contains(.failed) ? .failed
                    : statuses.contains(.warning) ? .warning
                    : statuses.allSatisfy({ $0 == .skipped }) ? .skipped : .passed
                let shown = results.map { result in result.findings.filter { page == nil || $0.page == page } }
                let any = shown.contains { !$0.isEmpty }

                HTML.li(["class": "wc-inspector__check"]) {
                    HTML.details {
                        HTML.summary(["class": "wc-inspector__check-row"]) {
                            HTML.span(["class": "wc-inspector__status wc-inspector__status--\(worst.rawValue)", "title": worst.rawValue]) {
                                icon(worst == .passed ? .check : worst == .failed ? .cross : worst == .skipped ? .dash : .alert)
                            }
                            HTML.span(["class": "wc-inspector__check-text"]) {
                                HTML.code { HTML.text(rule.rawValue) }
                                HTML.span(["class": "wc-inspector__muted"]) { HTML.text(rule.explanation) }
                            }
                            HTML.span(["class": "wc-inspector__check-counts"]) {
                                for index in builds.indices {
                                    HTML.span(["class": "wc-inspector__pill wc-inspector__pill--\(results[index].status.rawValue)", "title": builds[index].title]) {
                                        HTML.text(builds[index].short + " " + pill(results[index]))
                                    }
                                }
                            }
                        }
                        HTML.div(["class": "wc-inspector__check-detail"]) {
                            if !any {
                                HTML.p(["class": "wc-inspector__muted"]) {
                                    HTML.text(
                                        worst == .skipped ? "Applies to nothing in these builds."
                                            : page != nil && results.contains(where: { !$0.findings.isEmpty }) ? "Nothing on this page."
                                            : "Passes in every build."
                                    )
                                }
                            }
                            for index in builds.indices where !shown[index].isEmpty {
                                HTML.p(["class": "wc-inspector__group-title"]) {
                                    HTML.text(builds[index].title)
                                    HTML.span(["class": "wc-inspector__muted"]) { HTML.text(" · " + count(shown[index])) }
                                }
                                findingList(shown[index], showPage: page == nil)
                            }
                        }
                    }
                }
            }
        }
    }

    /// "21/34" for a page check, "✓" or a count for a site check, "n/a".
    static func pill(
        _ result: Result
    ) -> String {
        if result.status == .skipped { return "n/a" }
        if result.scope == .page, result.pages > 0 { return "\(result.passing)/\(result.pages)" }
        return result.findings.isEmpty ? "✓" : String(result.findings.count)
    }

    static func findingList(
        _ findings: [Site.Diagnostic],
        showPage: Bool
    ) -> any HTMLNode {
        HTML.ul(["class": "wc-inspector__findings", "role": "list"]) {
            for finding in findings {
                HTML.li(["class": "wc-inspector__finding wc-inspector__finding--\(finding.severity.rawValue)"]) {
                    if showPage {
                        if let page = finding.page {
                            HTML.a(page, ["class": "wc-inspector__finding-page"]) { HTML.text(page) }
                        }
                    } else {
                        HTML.code { HTML.text(finding.rule.rawValue) }
                    }
                    HTML.span { HTML.text(finding.message) }
                }
            }
        }
    }

    /// "2 errors, 5 warnings", or "none".
    static func count(
        _ findings: [Site.Diagnostic]
    ) -> String {
        let parts: [(Int, String)] = [
            (findings.filter { $0.severity == .error }.count, "error"),
            (findings.filter { $0.severity == .warning }.count, "warning"),
            (findings.filter { $0.severity == .notice }.count, "notice"),
        ]
        let text = parts.filter { $0.0 > 0 }.map { "\($0.0) \($0.1)\($0.0 == 1 ? "" : "s")" }
        return text.isEmpty ? "none" : text.joined(separator: ", ")
    }

    // MARK: - Site

    /// The declared pages nested by path, each with its badges; pages in
    /// this build are links.
    static func siteTree(
        _ report: Report,
        current: String?
    ) -> any HTMLNode {
        func children(of path: [String]) -> [Report.Page] {
            report.pages.filter { $0.path.count == path.count + 1 && Array($0.path.dropLast()) == path }
        }

        func list(_ pages: [Report.Page]) -> any HTMLNode {
            HTML.ul(["class": "wc-inspector__tree", "role": "list"]) {
                for page in pages {
                    HTML.li {
                        HTML.div(["class": "wc-inspector__node"]) {
                            if page.inBuild {
                                HTML.a(page.href, page.href == current ? ["aria-current": "page"] : [:]) {
                                    HTML.text(page.title)
                                }
                            } else {
                                HTML.span(["class": "wc-inspector__absent"]) { HTML.text(page.title) }
                            }
                            for badge in badges(page) {
                                HTML.span(["class": "wc-inspector__badge wc-inspector__badge--\(badge.kind)"]) {
                                    HTML.text(badge.label)
                                }
                            }
                        }
                        let below = children(of: page.path)
                        if !below.isEmpty {
                            list(below)
                        }
                    }
                }
            }
        }

        let roots = report.pages.filter { $0.path.isEmpty }
        return list(roots.isEmpty ? children(of: []) : roots)
    }

    static func badges(
        _ page: Report.Page
    ) -> [(kind: String, label: String)] {
        var out: [(kind: String, label: String)] = []
        if !page.inBuild { out.append(("absent", "not in this build")) }
        if page.audience == .internal { out.append(("internal", "internal")) }
        if page.listing == .unlisted { out.append(("unlisted", "unlisted")) }
        if case .excluded = page.navigation { out.append(("excluded", "not in menu")) }
        return out
    }

    /// Every page with its facts and finding counts (the dashboard).
    static func pageTable(
        _ report: Report
    ) -> any HTMLNode {
        let builds = builds(report)

        return HTML.div(["class": "wc-inspector__table-wrap"]) {
            HTML.table(["class": "wc-inspector__table"]) {
                HTML.thead {
                    HTML.tr {
                        HTML.th { HTML.text("Page") }
                        HTML.th { HTML.text("Audience") }
                        HTML.th { HTML.text("Listing") }
                        HTML.th { HTML.text("Menu") }
                        HTML.th { HTML.text("Words") }
                        HTML.th { HTML.text("Weight") }
                        for build in builds {
                            HTML.th { HTML.text(build.short) }
                        }
                    }
                }
                HTML.tbody {
                    for page in report.pages {
                        HTML.tr {
                            HTML.td {
                                if page.inBuild {
                                    HTML.a(page.href) { HTML.text(page.title) }
                                } else {
                                    HTML.span(["class": "wc-inspector__absent"]) { HTML.text(page.title) }
                                }
                                HTML.span(["class": "wc-inspector__href"]) { HTML.text(page.href) }
                            }
                            HTML.td { HTML.text(page.audience == .internal ? "internal" : "everyone") }
                            HTML.td { HTML.text(page.listing == .listed ? "listed" : "unlisted") }
                            HTML.td { HTML.text(navigation(page.navigation)) }
                            HTML.td { HTML.text(page.metrics.map { String($0.words) } ?? "–") }
                            HTML.td { HTML.text(page.metrics.map { kilobytes($0.pageBytes) } ?? "–") }
                            for build in builds {
                                let own = build.findings.filter { $0.page == page.href }
                                HTML.td(["class": own.isEmpty ? "wc-inspector__cell-ok" : "wc-inspector__cell-findings"]) {
                                    HTML.text(own.isEmpty ? "✓" : count(own))
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Small parts

    static func copyButton(
        _ label: String,
        scope: String,
        href: String? = nil
    ) -> any HTMLNode {
        var attributes: HTMLAttribute = ["type": "button", "class": "wc-inspector__action", "data-inspector-copy": scope]
        if let href {
            attributes.merge(["data-href": href])
        }
        return HTML.button(attributes) {
            icon(.copy)
            HTML.span(["class": "wc-inspector__copy-label"]) { HTML.text(label) }
        }
    }

    enum Icon {
        case copy, json, report, close, check, cross, alert, dash
    }

    static func icon(
        _ icon: Icon
    ) -> any HTMLNode {
        let path: String
        switch icon {
        case .copy: path = "M9 9h10v10H9zM5 15V5h10"
        case .json: path = "M8 4H7a2 2 0 0 0-2 2v4l-2 2 2 2v4a2 2 0 0 0 2 2h1M16 4h1a2 2 0 0 1 2 2v4l2 2-2 2v4a2 2 0 0 1-2 2h-1"
        case .report: path = "M4 20V11M10 20V5M16 20v-6M2 20h20"
        case .close: path = "M6 6l12 12M18 6L6 18"
        case .check: path = "M5 12.5l4.5 4.5L19 7.5"
        case .cross: path = "M7 7l10 10M17 7L7 17"
        case .alert: path = "M12 7v6M12 17h.01"
        case .dash: path = "M7 12h10"
        }
        return HTML.svg(["class": "wc-inspector__icon", "width": "16", "height": "16", "viewBox": "0 0 24 24", "aria-hidden": "true"]) {
            HTML.path(["d": path, "fill": "none", "stroke": "currentColor", "stroke-width": "2", "stroke-linecap": "round", "stroke-linejoin": "round"])
        }
    }
}
