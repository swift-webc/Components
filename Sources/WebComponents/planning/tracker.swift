import Foundation
import HTML
import JS

/// The box that issues (`IssueList`) and matters (`MatterList`) share:
/// a header with an icon, the count and a toolbar, then one row per
/// item, each a `<details>` that opens into its body. The rows carry
/// what the toolbar sorts and filters on as data attributes; the
/// script (`Tracker.script(_:)`) is the same for both.
public enum Tracker {
    struct Row {
        let id: String
        /// The row's state class, e.g. `wc-tracker__item--open`, `wc-matter--proposed`.
        let modifier: String
        let icon: String
        /// Trusted inline HTML.
        let title: String
        /// Pills after the title; a modifier colours one (`wc-tracker__label--logic`).
        var labels: [(text: String, modifier: String?)] = []
        /// The line under the title, each part trusted HTML in its own
        /// element (`<span>`, `<time>`), separated by dots.
        var meta: [String] = []
        /// A pill at the row's right (severity, a matter's state).
        var trailing: String? = nil
        /// What the toolbar reads, in order: `data-severity`, `data-tags`, …
        var data: [(String, String)] = []
        let body: any HTMLNode
    }

    static func list(
        modifier: String,
        kind: String,
        reportable: Bool = false,
        icon: String,
        count: Int,
        title: String,
        toolbar: String?,
        empty: String = "Nothing matches these filters.",
        rows: [Row]
    ) -> any HTMLNode {
        // `data-kind` (issue, matter) says which actions the rows offer once
        // the script has the list's state from its service (`Service`);
        // `data-report`: new bugs can be reported here
        HTML.div(HTML.attrs(["class": "wc-tracker \(modifier)", "data-kind": kind], .bool("data-report", reportable))) {
            HTML.div(["class": "wc-tracker__bar"]) {
                HTML.p(["class": "wc-tracker__count"]) {
                    HTML.raw(icon)
                    HTML.el(.b, ["data-tracker-shown": ""]) { HTML.text("\(count)") }
                    HTML.text(" \(title)")
                }
                // the toolbar and the button show with the script; without
                // it every row still opens on its own
                if let toolbar {
                    HTML.raw(toolbar)
                }
                HTML.el(.button, HTML.attrs(["class": "wc-tracker__toggle", "type": "button", "data-tracker-toggle": ""], .bool("hidden", true))) {
                    HTML.text("Expand all")
                }
            }
            HTML.el(.ul, ["class": "wc-tracker__rows"]) {
                HTML.li(HTML.attrs(["class": "wc-tracker__empty"], .bool("hidden", true))) {
                    HTML.text(empty)
                }
                for row in rows {
                    Self.row(row)
                }
            }
        }
    }

    static func row(
        _ row: Row
    ) -> any HTMLNode {
        var attributes = HTMLAttribute()
        attributes.set("data-row", "")
        for (key, value) in row.data {
            attributes.set(key, value)
        }
        return HTML.li(attributes) {
            HTML.el(.details, ["class": "wc-tracker__item \(row.modifier)", "id": row.id]) {
                HTML.el(.summary) {
                    HTML.raw(row.icon)
                    HTML.span(["class": "wc-tracker__main"]) {
                        HTML.span(["class": "wc-tracker__line"]) {
                            HTML.span(["class": "wc-tracker__title"]) { HTML.raw(row.title) }
                            for label in row.labels {
                                HTML.span(["class": label.modifier.map { "wc-tracker__label \($0)" } ?? "wc-tracker__label"]) { HTML.text(label.text) }
                            }
                        }
                        if !row.meta.isEmpty {
                            HTML.span(["class": "wc-tracker__meta"]) {
                                for part in row.meta {
                                    HTML.raw(part)
                                }
                            }
                        }
                    }
                    if let trailing = row.trailing {
                        HTML.raw(trailing)
                    }
                }
                row.body
                // what people did with it since (seen working, decided),
                // and the buttons to add to it: filled by the script
                HTML.div(HTML.attrs(["class": "wc-tracker__live", "data-item": row.id], .bool("hidden", true))) {}
            }
        }
    }

    // MARK: - what people did since

    /// Where a list keeps what people did with its items since the page was
    /// written (a fix seen, a question decided, a bug reported): a service
    /// answering `GET <path>?page=<address>` and taking `POST <path>`.
    /// Without it (nil, or no answer) the page stays as written.
    public struct Service: Sendable {
        public let path: String
        /// The `localStorage` key a visitor's name is kept under.
        public let nameKey: String

        public init(
            path: String,
            nameKey: String
        ) {
            self.path = path
            self.nameKey = nameKey
        }
    }

    /// Where the page collects its lists' events, newest first; hidden
    /// until there is one.
    public static var log: any HTMLNode {
        HTML.div(HTML.attrs(["class": "wc-tracker-log", "data-tracker-log": ""], .bool("hidden", true))) {
            HTML.el(.ol) {}
        }
    }

    /// The lists' behaviour, once per page.
    public static func script(
        _ service: Service? = nil
    ) -> JSScript {
        JSSource(
            IssueList.script
                .replacingOccurrences(of: "__SERVICE__", with: literal(service?.path ?? ""))
                .replacingOccurrences(of: "__NAME_KEY__", with: literal(service?.nameKey ?? ""))
        )
        .as_inline_script()
    }

    /// A JavaScript string literal, safe inside `<script>`.
    static func literal(
        _ text: String
    ) -> String {
        let escaped = text
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "<", with: "\\u003c")
        return "\"\(escaped)\""
    }
}
