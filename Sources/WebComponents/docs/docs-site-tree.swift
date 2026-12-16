import Constructors
import CSS
import HTML

/// A docs site's navigation as a tree, from its declaration
/// (`Site.NavigationTree`, any depth), as artifacts.lan lists its pages:
/// every part of the site, the way to the current page open, the rest
/// folded (`<details>`), the current page marked and, under it, the page's
/// own topics (`DocsScopedTOC` nests them: the scroll spy marks the one
/// being read). One navigation for the sidebar and the mobile drawer; it
/// replaces the parts switcher and the row of sibling chapters.
public struct DocsSiteTree: Sendable {
    public static let block = "wc-docs-tree"

    public let context: Site.NavigationContext

    public init(
        _ context: Site.NavigationContext
    ) {
        self.context = context
    }

    /// The tree as a list; `topics` (list items) under the current page.
    public func list(
        topics: HTMLFragment
    ) -> any HTMLNode {
        let items = context.tree.items
        return HTML.ul(["class": Self.block, "role": "list"]) {
            for item in items {
                node(item, depth: 0, topics: topics)
            }
        }
    }

    private func node(
        _ item: Site.NavigationTree.Item,
        depth: Int,
        topics: HTMLFragment
    ) -> any HTMLNode {
        let block = Self.block
        let current = context.isCurrent(item)
        let open = current || context.isInTrail(item)
        var link: HTMLAttribute = ["class": "\(block)__link", "href": item.href]
        if current {
            link.merge(["aria-current": "page"])
        } else if open {
            link.merge(["data-docs-tree-trail": ""])
        }
        if case .external = item.target {
            link.merge(["rel": "noopener", "target": "_blank"])
        }
        let anchor = HTML.a(link) { HTML.text(item.label) }

        let below: HTMLFragment = item.children.map { node($0, depth: depth + 1, topics: topics) }
        let ownTopics: HTMLFragment = current && !topics.isEmpty
            ? [HTML.ul(["class": "\(block)__topics", "role": "list"]) { topics }]
            : []

        return HTML.li(["class": "\(block)__item", "data-depth": String(depth)]) {
            if below.isEmpty {
                anchor
                ownTopics
            } else {
                HTML.el(.details, open ? ["class": "\(block)__group", "open": ""] : ["class": "\(block)__group"]) {
                    HTML.el(.summary, ["class": "\(block)__summary"]) { anchor }
                    ownTopics
                    HTML.ul(["class": "\(block)__children", "role": "list"]) { below }
                }
            }
        }
    }

    /// The tree's own parts inside `ContentsRail`: its pages, the folds
    /// and the indent. The entries under the current page are the rail's
    /// links (its look, its script).
    public static func stylesheet() -> CSSStyleSheet {
        let rail = "." + ContentsRail.block
        let b = rail + " ." + block
        let ink = "var(--wc-color-text, var(--text-color))"
        let soft = "var(--wc-color-text-muted, var(--muted-text-color))"
        let line = "var(--wc-color-border-subtle, var(--border-color))"
        let tint = "var(--wc-color-brand-soft, color-mix(in oklab, var(--link-color) 10%, transparent))"
        let ease = "var(--wc-duration-fast, 120ms) var(--wc-easing, ease)"

        return CSSStyleSheet(
            rules: [
                themedRule(b + ", " + b + " ul:not(.wc-docs-tree__topics)", "margin: 0; padding: 0; list-style: none"),
                themedRule("\(b)__children", "margin: 2px 0 6px 13px; padding-left: 10px; border-left: 1px solid \(line)"),
                themedRule("\(b)__item + \(b)__item", "margin-top: 1px"),
                themedRule("\(b)__link", "display: block; padding: 6px 10px; border-radius: var(--wc-radius-m, 8px); color: \(soft); font-size: var(--wc-size-s, .92rem); font-weight: 500; line-height: 1.35; text-decoration: none; transition: background \(ease), color \(ease)"),
                themedRule("\(b)__link:hover", "color: \(ink); background: color-mix(in oklab, \(ink) 5%, transparent)"),
                themedRule("\(b)__link[data-docs-tree-trail]", "color: \(ink); font-weight: var(--wc-weight-strong, 600)"),
                themedRule("\(b)__link[aria-current=page]", "color: \(ink); font-weight: var(--wc-weight-strong, 600); background: \(tint)"),
                themedRule("\(b)__item[data-depth=\"0\"] > \(b)__link, \(b)__item[data-depth=\"0\"] > \(b)__group > \(b)__summary > \(b)__link", "color: \(ink); font-weight: var(--wc-weight-strong, 600)"),
                themedRule("\(b)__summary", "display: flex; align-items: center; gap: 2px; list-style: none; cursor: pointer"),
                themedRule("\(b)__summary::-webkit-details-marker", "display: none"),
                themedRule("\(b)__summary::before", "content: \"\"; flex: none; width: 6px; height: 6px; margin: 0 4px 0 2px; border-right: 1.5px solid \(soft); border-bottom: 1.5px solid \(soft); transform: rotate(-45deg); transition: transform \(ease)"),
                themedRule("\(b)__group[open] > \(b)__summary::before", "transform: rotate(45deg)"),
                themedRule("\(b)__summary \(b)__link", "flex: 1; min-width: 0"),
            ],
            media: [PreviewRoles.reducedMotion("\(b)__summary::before", "\(b)__link")]
        )
    }
}
