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

    public static func stylesheet() -> CSSStyleSheet {
        // scoped to the sidebar in tree mode: the flat list's rules (`.wc-docs-toc a`, …) must not reach it
        let toc = ".wc-docs-toc--tree"
        let b = toc + " ." + block
        let ink = "var(--wc-color-text, var(--text-color))"
        let soft = "var(--wc-color-text-muted, var(--muted-text-color))"
        let line = "var(--wc-color-border-subtle, var(--border-color))"
        let mark = "var(--wc-color-accent-mark, var(--link-color))"
        let tint = "var(--wc-color-brand-soft, color-mix(in oklab, var(--link-color) 10%, transparent))"
        let ease = "var(--wc-duration-fast, 120ms) var(--wc-easing, ease)"

        return CSSStyleSheet(
            rules: [
                // the sidebar: no frame of its own, scrolls without a bar
                themedRule(toc, "padding: 18px 14px 28px 0; border-right: 0; background: transparent"),
                // as `ContentsRail`: the sidebar doesn't scroll, its list does; the progress keeps the row under it
                themedRule(".wc-docs-category-page nav#toc" + toc, "display: grid; grid-template-rows: minmax(0, 1fr) auto; gap: 12px; height: auto; max-height: calc(100dvh - var(--wc-docs-sticky-offset) - 16px); top: calc(var(--wc-docs-sticky-offset) + 8px); overflow: hidden; padding: 8px 14px 16px 0"),
                themedRule(".wc-docs-category-page nav#toc" + toc + "::after", "margin-top: 0"),
                themedRule(toc + " > #toc-list", "min-height: 0; overflow-y: auto; overscroll-behavior: contain; scrollbar-width: none"),
                themedRule(toc + " > #toc-list::-webkit-scrollbar", "display: none"),
                themedRule(toc + " .wc-docs-toc__title", "position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); white-space: nowrap"),
                themedRule(toc + " ul, " + toc + " li", "margin: 0; padding: 0; list-style: none"),

                themedRule("\(b)__children", "margin: 2px 0 6px 13px; padding-left: 10px; border-left: 1px solid \(line)"),
                themedRule("\(b)__item + \(b)__item", "margin-top: 1px"),
                themedRule(toc + " a.\(block)__link", "display: block; padding: 6px 10px; border-radius: var(--wc-radius-m, 8px); background: transparent; color: \(soft); font-size: var(--wc-size-s, .92rem); font-weight: 500; line-height: 1.35; text-decoration: none; transition: background \(ease), color \(ease)"),
                themedRule(toc + " a.\(block)__link:hover", "color: \(ink); background: color-mix(in oklab, \(ink) 5%, transparent)"),
                themedRule(toc + " a.\(block)__link[data-docs-tree-trail]", "color: \(ink); font-weight: var(--wc-weight-strong, 600)"),
                themedRule(toc + " a.\(block)__link[aria-current=page]", "color: \(ink); font-weight: var(--wc-weight-strong, 600); background: \(tint)"),
                themedRule("\(b)__item[data-depth=\"0\"] > a.\(block)__link, \(b)__item[data-depth=\"0\"] > \(b)__group > \(b)__summary > a.\(block)__link", "color: \(ink); font-weight: var(--wc-weight-strong, 600)"),
                themedRule("\(b)__summary", "display: flex; align-items: center; gap: 2px; list-style: none; cursor: pointer"),
                themedRule("\(b)__summary::-webkit-details-marker", "display: none"),
                themedRule("\(b)__summary::before", "content: \"\"; flex: none; width: 6px; height: 6px; margin: 0 4px 0 2px; border-right: 1.5px solid \(soft); border-bottom: 1.5px solid \(soft); transform: rotate(-45deg); transition: transform \(ease)"),
                themedRule("\(b)__group[open] > \(b)__summary::before", "transform: rotate(45deg)"),
                themedRule("\(b)__summary a.\(block)__link", "flex: 1; min-width: 0"),

                // the page's topics under it: numbered, quieter, the one being read marked by the scroll spy
                themedRule("\(b)__topics", "counter-reset: docs-topic; margin: 4px 0 10px 10px; padding-left: 0; border-left: 2px solid \(line)"),
                themedRule("\(b)__topics li", "counter-increment: docs-topic"),
                themedRule("\(b)__topics a", "display: flex; gap: 10px; margin-left: -2px; padding: 5px 10px; border-left: 2px solid transparent; border-radius: 0; background: transparent; color: \(soft); font-size: .86rem; font-weight: 400; line-height: 1.35; text-decoration: none"),
                themedRule("\(b)__topics a::before", "content: counter(docs-topic); min-width: 1em; opacity: .55; font-variant-numeric: tabular-nums"),
                themedRule("\(b)__topics a[href$=\"#references\"]::before", "content: \"\""),
                themedRule("\(b)__topics a:hover", "color: \(ink); background: transparent"),
                themedRule("\(b)__topics a.selected-item, \(b)__topics a[aria-current]", "color: \(ink); font-weight: 500; background: transparent; border-left-color: \(mark)"),
                themedRule("\(b)__topics ul", "margin-left: 14px"),
            ],
            media: [PreviewRoles.reducedMotion("\(b)__summary::before", toc + " a.\(block)__link")]
        )
    }
}
