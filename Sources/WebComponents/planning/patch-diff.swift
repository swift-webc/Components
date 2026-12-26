import CSS
import Foundation
import HTML

/// A change to a file as it was proposed: the file's name over unified-diff
/// lines (`-`, `+` or a space first). For code and copy in place; two
/// wordings word by word are a `WordingDiff`.
public struct PatchDiff: Sendable {
    let file: String
    let lines: String

    public init(
        file: String,
        lines: String
    ) {
        self.file = file
        self.lines = lines
    }

    public var node: any HTMLNode {
        HTML.el(.figure, ["class": "wc-diff wc-patch"]) {
            HTML.p(["class": "wc-patch__file"]) { HTML.text(file) }
            HTML.pre {
                for line in lines.split(separator: "\n", omittingEmptySubsequences: false) {
                    let kind = line.first == "+" ? "add" : line.first == "-" ? "del" : "same"
                    HTML.span(["class": "wc-patch__line wc-patch__line--\(kind)"]) {
                        HTML.span(["class": "wc-patch__mark"]) { HTML.text(kind == "same" ? " " : String(line.prefix(1))) }
                        HTML.text(String(line.dropFirst()))
                    }
                }
            }
        }
    }

    static var rules: [CSSRule] {
        let r = PlanningStyle.rule
        return [
            r(".wc-patch", "border: 1px solid var(--wc-color-border-subtle); border-radius: 10px; background: var(--wc-color-surface-raised); overflow: hidden"),
            r(".wc-patch__file", "margin: 0; padding: 7px 14px; border-bottom: 1px solid var(--wc-color-border-subtle); background: var(--wc-color-surface-soft); color: var(--wc-color-text-muted); font: 12px/1.4 var(--wc-font-mono, ui-monospace, monospace)"),
            r(".wc-patch pre", "margin: 0; padding: 8px 0; border: 0; background: none; overflow-x: auto; font: 12.5px/1.6 var(--wc-font-mono, ui-monospace, monospace)"),
            r(".wc-patch__line", "display: block; width: max-content; min-width: 100%; box-sizing: border-box; padding: 0 14px; white-space: pre"),
            r(".wc-patch__line--add", "background: color-mix(in oklab, var(--wc-diff-add) 14%, transparent)"),
            r(".wc-patch__line--del", "background: color-mix(in oklab, var(--wc-diff-del) 13%, transparent)"),
            r(".wc-patch__mark", "display: inline-block; width: 1.6ch; color: var(--wc-color-text-muted)"),
            r(".wc-patch__line--add .wc-patch__mark", "color: var(--wc-diff-add)"),
            r(".wc-patch__line--del .wc-patch__mark", "color: var(--wc-diff-del)"),
        ]
    }
}
