import Constructors
import CSS
import Foundation
import HTML
import Primitives

/// The build inspector's look: a "Build" button on every page of a build
/// with `.inspection` (test, local) opening a panel: this page (audience,
/// listing, index, place in the menu, its findings in this build and in the
/// public build), the whole site tree with hidden pages as links, and every
/// finding. `/_build/` shows the same for the site as a whole. Opening is a
/// popover and `<details>`; the one script copies the report (whole, or this
/// page's part) as JSON. Its own styles, outside the site's theme. It sits in
/// the bottom-left corner beside whatever else docks there
/// (`--wc-dock-bottom-left`, which the notifier sets while it shows).
public extension Site.Inspection {
    static var standard: Self {
        .init(
            panel: { report, page in
                [BuildInspector.panel(report, current: page)]
            },
            page: { report in
                BuildInspector.page(report)
            },
            stylesheet: BuildInspector.stylesheet,
            script: BuildInspector.script
        )
    }
}

enum BuildInspector {
    typealias Report = Site.BuildReport

    static let panelID = "wc-inspector-panel"

    // MARK: - Panel and page

    static func panel(
        _ report: Report,
        current page: Site.Page
    ) -> any HTMLNode {
        let entry = report.page(page.href)
        let blocking = (report.publicFindings ?? []).filter { $0.severity == .error }.count

        return HTML.div([Site.Inspection.marker: "", "class": "wc-inspector"]) {
            HTML.button(
                [
                    "type": "button",
                    "class": blocking > 0 ? "wc-inspector__button wc-inspector__button--blocking" : "wc-inspector__button",
                    "popovertarget": panelID,
                    "aria-label": "Build-inspector openen",
                ]
            ) {
                HTML.text("Build · \(report.environment)")
                if blocking > 0 {
                    HTML.span(["class": "wc-inspector__count"]) { HTML.text(String(blocking)) }
                }
            }
            HTML.div(["id": panelID, "class": "wc-inspector__panel", "popover": "auto", "aria-label": "Build-inspector"]) {
                embedded(report)
                head(report, closable: true)
                HTML.details(["class": "wc-inspector__section", "open": ""]) {
                    HTML.summary { HTML.text("Deze pagina") }
                    if let entry {
                        pageFacts(entry)
                        HTML.p(["class": "wc-inspector__actions"]) {
                            copyButton("Deze pagina kopiëren", scope: "page", href: page.href)
                        }
                        findingsList("Deze build", report.findings(for: page.href), empty: "Geen bevindingen.")
                        if report.publicFindings != nil {
                            findingsList("Publieke build", report.publicFindings(for: page.href), empty: "Geen bevindingen.")
                        }
                    }
                }
                HTML.details(["class": "wc-inspector__section"]) {
                    HTML.summary { HTML.text("Site (\(report.pages.count) pagina's)") }
                    siteTree(report, current: page.href)
                }
                HTML.details(["class": "wc-inspector__section"]) {
                    HTML.summary { HTML.text("Bevindingen \(summary(report.publicFindings ?? report.findings))") }
                    allFindings(report)
                }
            }
        }
    }

    static func page(
        _ report: Report
    ) -> HTMLDocument {
        HTMLDocument(
            attributes: .init(html: ["lang": "nl"]),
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
                    HTML.h1 { HTML.text("Build \(report.environment) · \(report.host)") }
                    embedded(report)
                    head(report, closable: false)
                    HTML.section(["class": "wc-inspector__section"]) {
                        HTML.h2 { HTML.text("Bevindingen \(summary(report.publicFindings ?? report.findings))") }
                        allFindings(report)
                    }
                    HTML.section(["class": "wc-inspector__section"]) {
                        HTML.h2 { HTML.text("Site (\(report.pages.count) pagina's)") }
                        siteTree(report, current: nil)
                    }
                },
            ]
        )
    }

    // MARK: - Parts

    static let reportID = "wc-inspector-report"

    /// The report as a JSON data block, so a copy needs no request (a
    /// clipboard write must happen in the click itself). `<` is escaped so
    /// nothing in it can close the element.
    static func embedded(
        _ report: Report
    ) -> any HTMLNode {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let json = (try? encoder.encode(report)).map { String(decoding: $0, as: UTF8.self) } ?? "{}"
        return HTML.el(.script, ["type": "application/json", "id": reportID]) {
            [HTML.raw(json.replacingOccurrences(of: "<", with: "\\u003c"))]
        }
    }

    static func copyButton(
        _ label: String,
        scope: String,
        href: String? = nil
    ) -> any HTMLNode {
        var attributes: HTMLAttribute = ["type": "button", "class": "wc-inspector__copy", "data-inspector-copy": scope]
        if let href {
            attributes.merge(["data-href": href])
        }
        return HTML.button(attributes) { HTML.text(label) }
    }

    static func head(
        _ report: Report,
        closable: Bool
    ) -> any HTMLNode {
        HTML.div(["class": "wc-inspector__head"]) {
            HTML.p(["class": "wc-inspector__title"]) {
                HTML.strong { HTML.text(report.host) }
                HTML.text(" · \(report.environment)-build")
            }
            HTML.p(["class": "wc-inspector__links"]) {
                HTML.a(Site.Inspection.pageHref) { HTML.text("Rapport") }
                HTML.a(Site.Inspection.reportHref) { HTML.text("JSON") }
                copyButton("JSON kopiëren", scope: "report")
            }
            if closable {
                HTML.button(
                    [
                        "type": "button",
                        "class": "wc-inspector__close",
                        "popovertarget": panelID,
                        "popovertargetaction": "hide",
                        "aria-label": "Inspector sluiten",
                    ]
                ) {
                    HTML.text("×")
                }
            }
        }
    }

    static func pageFacts(
        _ page: Report.Page
    ) -> any HTMLNode {
        HTML.dl(["class": "wc-inspector__facts"]) {
            fact("Pagina", "\(page.title) (\(page.href))")
            fact("Voor", page.audience == .internal ? "intern (test en lokaal)" : "iedereen")
            fact("Lijsten", page.listing == .listed ? "gelijst (sitemap, llms.txt)" : "niet gelijst (bereikbaar, noindex)")
            fact("Index", page.noindex ? "noindex" : "indexeerbaar")
            fact("Markdown", page.markdown ? "ja" : "nee")
            fact("Menu", navigation(page.navigation))
            if let summary = page.summary {
                fact("Samenvatting", summary)
            }
        }
    }

    static func fact(
        _ label: String,
        _ value: String
    ) -> any HTMLNode {
        HTML.div(["class": "wc-inspector__fact"]) {
            HTML.dt { HTML.text(label) }
            HTML.dd { HTML.text(value) }
        }
    }

    static func navigation(
        _ status: Report.Page.Navigation
    ) -> String {
        switch status {
        case .home: return "home"
        case .menu(let trail): return trail.joined(separator: " › ")
        case .excluded(let reason): return "uitgesloten: \(reason)"
        case .unlisted: return "niet gelijst, dus niet in het menu"
        case .internal: return "intern, dus niet in het menu"
        }
    }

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
        if !page.inBuild { out.append(("absent", "niet in deze build")) }
        if page.audience == .internal { out.append(("internal", "intern")) }
        if page.listing == .unlisted { out.append(("unlisted", "niet gelijst")) }
        if case .excluded = page.navigation { out.append(("excluded", "niet in menu")) }
        return out
    }

    static func allFindings(
        _ report: Report
    ) -> any HTMLNode {
        HTML.div(["class": "wc-inspector__findings"]) {
            if let publicFindings = report.publicFindings {
                findingsList("Publieke build (wat live gaat)", publicFindings, empty: "Geen bevindingen.")
            }
            findingsList("Deze build", report.findings, empty: "Geen bevindingen.")
        }
    }

    static func findingsList(
        _ title: String,
        _ findings: [Site.Diagnostic],
        empty: String
    ) -> any HTMLNode {
        HTML.div(["class": "wc-inspector__group"]) {
            HTML.p(["class": "wc-inspector__group-title"]) {
                HTML.text("\(title) \(summary(findings))")
            }
            if findings.isEmpty {
                HTML.p(["class": "wc-inspector__empty"]) { HTML.text(empty) }
            } else {
                HTML.ul(["class": "wc-inspector__list", "role": "list"]) {
                    for finding in findings {
                        HTML.li(["class": "wc-inspector__finding wc-inspector__finding--\(finding.severity.rawValue)"]) {
                            HTML.code { HTML.text(finding.rule.rawValue) }
                            if let page = finding.page {
                                HTML.text(" ")
                                HTML.a(page) { HTML.text(page) }
                            }
                            HTML.text(": " + finding.message)
                        }
                    }
                }
            }
        }
    }

    /// "(2 fouten, 5 waarschuwingen)", or "(geen)".
    static func summary(
        _ findings: [Site.Diagnostic]
    ) -> String {
        let errors = findings.filter { $0.severity == .error }.count
        let warnings = findings.filter { $0.severity == .warning }.count
        let notices = findings.filter { $0.severity == .notice }.count
        var parts: [String] = []
        if errors > 0 { parts.append("\(errors) \(errors == 1 ? "fout" : "fouten")") }
        if warnings > 0 { parts.append("\(warnings) \(warnings == 1 ? "waarschuwing" : "waarschuwingen")") }
        if notices > 0 { parts.append("\(notices) \(notices == 1 ? "melding" : "meldingen")") }
        return "(" + (parts.isEmpty ? "geen" : parts.joined(separator: ", ")) + ")"
    }

    // MARK: - Styles

    static var stylesheet: CSSStyleSheet {
        CSSStyleSheet(
            rules: [
                CSS.rule(
                    ".wc-inspector",
                    CSS.decl("font", "13px/1.45 -apple-system, BlinkMacSystemFont, \"Segoe UI\", sans-serif"),
                    CSS.decl("color", "#1f2328")
                ),
                CSS.rule(
                    ".wc-inspector__button",
                    CSS.decl("position", "fixed"),
                    // beside whatever docks in the corner (the notifier's toggle)
                    CSS.decl("left", "calc(max(1rem, env(safe-area-inset-left)) + var(--wc-dock-bottom-left, 0px))"),
                    CSS.decl("bottom", "max(1rem, env(safe-area-inset-bottom))"),
                    CSS.decl("z-index", "2147483000"),
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "6px"),
                    CSS.decl("padding", "6px 12px"),
                    CSS.decl("border", "1px solid #1f2328"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("background", "#1f2328"),
                    CSS.decl("color", "#ffffff"),
                    CSS.decl("font", "600 12px/1.2 -apple-system, BlinkMacSystemFont, \"Segoe UI\", sans-serif"),
                    CSS.decl("cursor", "pointer"),
                    CSS.decl("box-shadow", "0 4px 16px rgba(0, 0, 0, 0.2)")
                ),
                CSS.rule(
                    ".wc-inspector__button--blocking",
                    CSS.decl("background", "#b42318"),
                    CSS.decl("border-color", "#b42318")
                ),
                CSS.rule(
                    ".wc-inspector__count",
                    CSS.decl("padding", "0 6px"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("background", "#ffffff"),
                    CSS.decl("color", "#b42318")
                ),
                CSS.rule(
                    ".wc-inspector__panel",
                    CSS.decl("position", "fixed"),
                    CSS.decl("inset", "auto auto calc(max(1rem, env(safe-area-inset-bottom)) + 40px) calc(max(1rem, env(safe-area-inset-left)) + var(--wc-dock-bottom-left, 0px))"),
                    CSS.decl("width", "min(460px, calc(100vw - 24px))"),
                    CSS.decl("max-height", "min(78vh, 720px)"),
                    CSS.decl("margin", "0"),
                    CSS.decl("padding", "0"),
                    CSS.decl("overflow", "auto"),
                    CSS.decl("border", "1px solid #d0d7de"),
                    CSS.decl("border-radius", "12px"),
                    CSS.decl("background", "#ffffff"),
                    CSS.decl("color", "#1f2328"),
                    CSS.decl("box-shadow", "0 16px 48px rgba(0, 0, 0, 0.22)")
                ),
                CSS.rule(
                    ".wc-inspector--page",
                    CSS.decl("max-width", "960px"),
                    CSS.decl("margin", "0 auto"),
                    CSS.decl("padding", "24px 16px 64px")
                ),
                CSS.rule(
                    ".wc-inspector__head",
                    CSS.decl("position", "sticky"),
                    CSS.decl("top", "0"),
                    CSS.decl("display", "flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "12px"),
                    CSS.decl("padding", "10px 14px"),
                    CSS.decl("border-bottom", "1px solid #d0d7de"),
                    CSS.decl("background", "#f6f8fa")
                ),
                CSS.rule(
                    ".wc-inspector--page .wc-inspector__head",
                    CSS.decl("position", "static"),
                    CSS.decl("border", "1px solid #d0d7de"),
                    CSS.decl("border-radius", "8px")
                ),
                CSS.rule(
                    ".wc-inspector__title, .wc-inspector__links",
                    CSS.decl("margin", "0")
                ),
                CSS.rule(
                    ".wc-inspector__links",
                    CSS.decl("display", "flex"),
                    CSS.decl("gap", "10px"),
                    CSS.decl("margin-left", "auto")
                ),
                CSS.rule(
                    ".wc-inspector a",
                    CSS.decl("color", "#0969da")
                ),
                CSS.rule(
                    ".wc-inspector__copy",
                    CSS.decl("padding", "2px 8px"),
                    CSS.decl("border", "1px solid #d0d7de"),
                    CSS.decl("border-radius", "6px"),
                    CSS.decl("background", "#ffffff"),
                    CSS.decl("color", "#1f2328"),
                    CSS.decl("font", "inherit"),
                    CSS.decl("cursor", "pointer")
                ),
                CSS.rule(
                    ".wc-inspector__copy:hover",
                    CSS.decl("background", "#f3f4f6")
                ),
                CSS.rule(
                    ".wc-inspector__actions",
                    CSS.decl("margin", "6px 0")
                ),
                CSS.rule(
                    ".wc-inspector__close",
                    CSS.decl("width", "28px"),
                    CSS.decl("height", "28px"),
                    CSS.decl("border", "0"),
                    CSS.decl("border-radius", "6px"),
                    CSS.decl("background", "transparent"),
                    CSS.decl("font-size", "18px"),
                    CSS.decl("cursor", "pointer")
                ),
                CSS.rule(
                    ".wc-inspector__section",
                    CSS.decl("padding", "8px 14px"),
                    CSS.decl("border-bottom", "1px solid #eaeef2")
                ),
                CSS.rule(
                    ".wc-inspector__section > summary",
                    CSS.decl("font-weight", "600"),
                    CSS.decl("cursor", "pointer"),
                    CSS.decl("padding", "4px 0")
                ),
                CSS.rule(
                    ".wc-inspector__facts",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "2px"),
                    CSS.decl("margin", "6px 0")
                ),
                CSS.rule(
                    ".wc-inspector__fact",
                    CSS.decl("display", "grid"),
                    CSS.decl("grid-template-columns", "110px 1fr"),
                    CSS.decl("gap", "8px")
                ),
                CSS.rule(
                    ".wc-inspector__fact dt",
                    CSS.decl("color", "#59636e")
                ),
                CSS.rule(
                    ".wc-inspector__fact dd",
                    CSS.decl("margin", "0"),
                    CSS.decl("overflow-wrap", "anywhere")
                ),
                CSS.rule(
                    ".wc-inspector__tree, .wc-inspector__list",
                    CSS.decl("margin", "4px 0"),
                    CSS.decl("padding-left", "14px"),
                    CSS.decl("list-style", "none")
                ),
                CSS.rule(
                    ".wc-inspector__node",
                    CSS.decl("display", "flex"),
                    CSS.decl("flex-wrap", "wrap"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "4px"),
                    CSS.decl("padding", "1px 0")
                ),
                CSS.rule(
                    ".wc-inspector__node a[aria-current=\"page\"]",
                    CSS.decl("font-weight", "700"),
                    CSS.decl("color", "#1f2328")
                ),
                CSS.rule(
                    ".wc-inspector__absent",
                    CSS.decl("color", "#8c959f")
                ),
                CSS.rule(
                    ".wc-inspector__badge",
                    CSS.decl("padding", "0 6px"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("font-size", "11px"),
                    CSS.decl("background", "#eaeef2"),
                    CSS.decl("color", "#59636e")
                ),
                CSS.rule(".wc-inspector__badge--internal", CSS.decl("background", "#fff1e5"), CSS.decl("color", "#953800")),
                CSS.rule(".wc-inspector__badge--unlisted", CSS.decl("background", "#ddf4ff"), CSS.decl("color", "#0550ae")),
                CSS.rule(".wc-inspector__badge--excluded", CSS.decl("background", "#fbefff"), CSS.decl("color", "#6639ba")),
                CSS.rule(
                    ".wc-inspector__group-title",
                    CSS.decl("margin", "8px 0 2px"),
                    CSS.decl("font-weight", "600")
                ),
                CSS.rule(
                    ".wc-inspector__empty",
                    CSS.decl("margin", "0"),
                    CSS.decl("color", "#59636e")
                ),
                CSS.rule(
                    ".wc-inspector__finding",
                    CSS.decl("padding", "3px 0 3px 8px"),
                    CSS.decl("border-left", "3px solid #d0d7de"),
                    CSS.decl("margin", "3px 0"),
                    CSS.decl("overflow-wrap", "anywhere")
                ),
                CSS.rule(".wc-inspector__finding--error", CSS.decl("border-left-color", "#cf222e")),
                CSS.rule(".wc-inspector__finding--warning", CSS.decl("border-left-color", "#bf8700")),
                CSS.rule(".wc-inspector__finding--notice", CSS.decl("border-left-color", "#8c959f")),
                CSS.rule(
                    ".wc-inspector code",
                    CSS.decl("font", "12px ui-monospace, SFMono-Regular, Menlo, monospace")
                ),
            ]
        )
    }

    // MARK: - Script

    /// Copies the embedded report, or this page's part of it (the page and
    /// its findings in both builds), as pretty JSON. The Clipboard API in a
    /// secure context, a hidden textarea otherwise (a `.lan` host over
    /// plain http).
    static let script = """
    (function () {
        "use strict";

        function report() {
            var node = document.getElementById("\(reportID)");
            return node ? JSON.parse(node.textContent) : null;
        }

        function part(data, button) {
            if (button.getAttribute("data-inspector-copy") !== "page") return data;
            var href = button.getAttribute("data-href");
            function only(list) {
                return (list || []).filter(function (finding) { return finding.page === href; });
            }
            return {
                host: data.host,
                environment: data.environment,
                page: (data.pages || []).filter(function (page) { return page.href === href; })[0] || null,
                findings: only(data.findings),
                publicFindings: data.publicFindings ? only(data.publicFindings) : null
            };
        }

        function copy(text) {
            if (navigator.clipboard && window.isSecureContext) {
                return navigator.clipboard.writeText(text);
            }
            var area = document.createElement("textarea");
            area.value = text;
            area.setAttribute("readonly", "");
            area.style.position = "fixed";
            area.style.opacity = "0";
            document.body.appendChild(area);
            area.select();
            var done = false;
            try { done = document.execCommand("copy"); } catch (error) { done = false; }
            area.remove();
            return done ? Promise.resolve() : Promise.reject(new Error("copy failed"));
        }

        document.addEventListener("click", function (event) {
            var button = event.target instanceof Element ? event.target.closest("[data-inspector-copy]") : null;
            if (!button) return;
            var data = report();
            if (!data) return;
            var label = button.getAttribute("data-label") || button.textContent;
            button.setAttribute("data-label", label);
            copy(JSON.stringify(part(data, button), null, 2) + "\\n").then(
                function () { button.textContent = "Gekopieerd"; },
                function () { button.textContent = "Kopiëren mislukt"; }
            ).then(function () {
                setTimeout(function () { button.textContent = label; }, 1600);
            });
        });
    }());
    """
}
