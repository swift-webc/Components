import CSS
import HTML
import JS

/// The parts a plan, a bug list or a spec is written with: `IssueList` and
/// `MatterList` (both on `Tracker`), the differences (`WordingDiff`,
/// `ValueDiff`, `OrderDiff`, `PatchDiff`), `UXFlowFigure`,
/// `ScenarioFigure` and `PageTreeComparison`. They draw on the theme's
/// `--wc-` roles alone, in a docs chapter or on a page of their own. A page that uses them adds `Planning.stylesheet()` once,
/// `Tracker.script()` when it has a list, and `ScenarioFigure.script()`
/// when it has scenarios.
public enum Planning {
    public static func stylesheet() -> CSSStyleSheet {
        CSSStyleSheet(
            rules: PlanningStyle.resets
                + IssueList.rules
                + MatterList.rules
                + PlanDiff.rules
                + UXFlowFigure.rules
                + PageTreeComparison.rules
                + PatchDiff.rules
                + ScenarioFigure.rules,
            media: [
                CSS.media(
                    "(max-width: 640px)",
                    IssueList.media + MatterList.media + PlanDiff.media + ScenarioFigure.media
                ),
            ]
        )
    }
}

enum PlanningStyle {
    /// A rule from its declarations as written (`margin: 0; padding: 0`).
    /// Under `:root`, so the parts keep their own look inside a chapter
    /// body, whose plain elements (`li`, `p`, `th`) are styled too.
    static func rule(
        _ selector: String,
        _ body: String
    ) -> CSSRule {
        let selectors = parts(selector, at: ",").map { ":root " + $0.trimmingCharacters(in: .whitespaces) }
        return CSS.rule(selectors.joined(separator: ", "), declarations(body))
    }

    /// `name: value` pairs separated by `;`.
    static func declarations(
        _ body: String
    ) -> [CSSDeclaration] {
        parts(body, at: ";").compactMap { part in
            guard let colon = part.firstIndex(of: ":") else { return nil }
            let name = part[..<colon].trimmingCharacters(in: .whitespaces)
            let value = part[part.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            return name.isEmpty || value.isEmpty ? nil : CSS.decl(name, "\(value)")
        }
    }

    /// `text` split at a separator outside brackets and quotes, so
    /// `:is(ul, ol)` and `url("a;b")` stay whole.
    static func parts(
        _ text: String,
        at separator: Character
    ) -> [String] {
        var parts: [String] = []
        var current = ""
        var depth = 0
        var quoted = false
        for character in text {
            switch character {
            case "\"": quoted.toggle()
            case "(" where !quoted: depth += 1
            case ")" where !quoted: depth -= 1
            default: break
            }
            if character == separator, depth == 0, !quoted {
                parts.append(current)
                current = ""
            } else {
                current.append(character)
            }
        }
        parts.append(current)
        return parts
    }

    /// What a chapter body gives plain elements, undone inside the parts;
    /// first in the sheet, so each part's own rules win.
    static var resets: [CSSRule] {
        // `:where`: an element rule here weighs less than any part's own
        let parts = ":where(.wc-tracker, .wc-diff, .wc-ux-flow, .wc-page-tree, .wc-scenario)"
        return [
            rule("\(parts) :is(p, ul, ol)", "max-width: none; font-size: inherit; line-height: inherit"),
            rule("\(parts) :is(ul, ol)", "margin: 0; padding: 0"),
            rule("\(parts) li", "margin: 0; padding: 0"),
            rule("\(parts) table", "font-size: inherit; line-height: inherit"),
        ]
    }
}
