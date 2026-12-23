import Constructors
import CSS
import HTML
import JS

/// A docs site's navigation as a tree, from its declaration
/// (`Site.NavigationTree`, any depth), as artifacts.lan lists its pages:
/// every part of the site, the way to the current page open, the rest
/// folded (`<details>`), the current page marked and, under it, the page's
/// own topics (`DocsScopedTOC` nests them: the scroll spy marks the one
/// being read). One navigation for the sidebar and the mobile drawer; it
/// replaces the parts switcher and the row of sibling chapters.
///
/// Inside `ContentsRail` (`list`), or on its own as a page's navigator
/// (`panel`: a hub's catalogue, with a filter field). Titles wrap, never
/// truncate: the end of a title is often what tells two apart.
public struct DocsSiteTree: Sendable {
    public static let block = "wc-docs-tree"
    public static let panelBlock = "wc-docs-tree-panel"

    /// A field above the tree that narrows it to what matches, in a
    /// `panel` or in `ContentsRail` (`field`, `empty`, `filterScript`).
    public struct Filter: Sendable {
        public let placeholder: String
        public let label: String
        public let empty: String

        public init(
            placeholder: String,
            label: String,
            empty: String
        ) {
            self.placeholder = placeholder
            self.label = label
            self.empty = empty
        }

        public static let dutch = Filter(placeholder: "Filter", label: "Filter de onderwerpen", empty: "Niets gevonden.")
        public static let english = Filter(placeholder: "Filter", label: "Filter the topics", empty: "Nothing found.")
    }

    /// Top-level pages set apart after a rule (references, release notes):
    /// the knowledge first, what you look things up in after.
    public struct Reference: Sendable {
        public let title: String?
        public let pages: [Site.Page]

        public init(
            title: String? = nil,
            pages: [Site.Page]
        ) {
            self.title = title
            self.pages = pages
        }
    }

    /// A word beside a page in the tree: new, or revised lately.
    public struct Mark: Sendable, Hashable {
        public enum Kind: String, Sendable, Hashable {
            case new
            case revised
        }

        public let kind: Kind
        public let label: String

        public init(
            _ kind: Kind,
            label: String
        ) {
            self.kind = kind
            self.label = label
        }

        public static let nieuw = Mark(.new, label: "Nieuw")
        public static let herzien = Mark(.revised, label: "Herzien")
        public static let new = Mark(.new, label: "New")
        public static let revised = Mark(.revised, label: "Revised")
    }

    public let context: Site.NavigationContext
    public let filter: Filter?
    /// The number of children beside each folded group.
    public let counts: Bool
    public let reference: Reference?
    /// Pages to mark, by href (the release notes' latest changes, say).
    public let marks: [String: Mark]

    public init(
        _ context: Site.NavigationContext,
        filter: Filter? = nil,
        counts: Bool = false,
        reference: Reference? = nil,
        marks: [String: Mark] = [:]
    ) {
        self.context = context
        self.filter = filter
        self.counts = counts
        self.reference = reference
        self.marks = marks
    }

    /// The tree as a list; `topics` (list items) under the current page.
    public func list(
        topics: HTMLFragment
    ) -> any HTMLNode {
        let block = Self.block
        let set = Set((reference?.pages ?? []).map(\.href))
        let items = context.tree.items
        let main = items.filter { !set.contains($0.href) }
        let apart = items.filter { set.contains($0.href) }
        return HTML.ul(["class": block, "role": "list"]) {
            for item in main {
                node(item, depth: 0, topics: topics)
            }
            if !apart.isEmpty {
                HTML.li(["class": "\(block)__divider", "role": "presentation"]) {
                    if let title = reference?.title {
                        HTML.span(["class": "\(block)__divider-title"]) { HTML.text(title) }
                    }
                }
                for item in apart {
                    node(item, depth: 0, topics: topics)
                }
            }
        }
    }

    /// The tree on its own, as a page's navigator: the filter field (when
    /// set), the tree, and what to say when nothing matches.
    public func panel(
        label: String
    ) -> any HTMLNode {
        HTML.el(.nav, ["class": Self.panelBlock, "aria-label": label, Self.scope: ""]) {
            field
            list(topics: [])
            empty
        }
    }

    /// What the filter narrows: the panel, or the rail around the tree.
    public static let scope = "data-docs-tree-scope"

    /// The filter field (nothing without a `filter`); above the tree, in
    /// an element marked with `scope`.
    public var field: HTMLFragment {
        guard let filter else { return [] }
        let block = Self.block
        return [
            HTML.el(.label, ["class": "\(block)__label", "for": "\(block)-filter"]) { HTML.text(filter.label) },
            HTML.input(["id": "\(block)-filter", "class": "\(block)__filter", "type": "search", "placeholder": filter.placeholder, "autocomplete": "off", "data-docs-tree-filter": ""]),
        ]
    }

    /// What the filter says when nothing matches; after the tree.
    public var empty: HTMLFragment {
        guard let filter else { return [] }
        return [HTML.p(HTML.attrs(["class": "\(Self.block)__empty", "data-docs-tree-empty": ""], .bool("hidden", true))) { HTML.text(filter.empty) }]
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
        // beside the link, not in it: the filter matches the title alone
        let mark: HTMLFragment = marks[item.href].map { mark in
            [HTML.span(["class": "\(block)__mark \(block)__mark--\(mark.kind.rawValue)"]) { HTML.text(mark.label) }]
        } ?? []

        let below: HTMLFragment = item.children.map { node($0, depth: depth + 1, topics: topics) }
        let ownTopics: HTMLFragment = current && !topics.isEmpty
            ? [HTML.ul(["class": "\(block)__topics", "role": "list"]) { topics }]
            : []

        return HTML.li(["class": "\(block)__item", "data-depth": String(depth)]) {
            if below.isEmpty {
                if mark.isEmpty {
                    anchor
                } else {
                    HTML.span(["class": "\(block)__row"]) {
                        anchor
                        mark
                    }
                }
                ownTopics
            } else {
                HTML.el(.details, open ? ["class": "\(block)__group", "open": ""] : ["class": "\(block)__group"]) {
                    HTML.el(.summary, ["class": "\(block)__summary"]) {
                        anchor
                        mark
                        if counts {
                            HTML.span(["class": "\(block)__count", "aria-hidden": "true"]) { HTML.text(String(item.children.count)) }
                        }
                    }
                    ownTopics
                    HTML.ul(["class": "\(block)__children", "role": "list"]) { below }
                }
            }
        }
    }

    /// The tree's own parts, inside `ContentsRail` or a `panel`: its
    /// pages, the folds and the indent, the filter, the counts and the
    /// reference rule. The entries under the current page are the rail's
    /// links (its look, its script).
    public static func stylesheet() -> CSSStyleSheet {
        let rail = "." + ContentsRail.block
        let panel = "." + panelBlock
        let b = ":is(\(rail), \(panel)) ." + block
        let own = b
        // a part inside another: named alone, the container is said once
        let part = "." + block
        let ink = "var(--wc-color-text, var(--text-color))"
        let soft = "var(--wc-color-text-muted, var(--muted-text-color))"
        let line = "var(--wc-color-border-subtle, var(--border-color))"
        let tint = "var(--wc-color-brand-soft, color-mix(in oklab, var(--link-color) 10%, transparent))"
        let raised = "var(--wc-color-surface-raised, var(--surface-color))"
        let ease = "var(--wc-duration-fast, 120ms) var(--wc-easing, ease)"

        return CSSStyleSheet(
            rules: [
                themedRule(b + ", " + b + " ul:not(.wc-docs-tree__topics)", "margin: 0; padding: 0; list-style: none"),
                // as specific as the reset above, and after it: the indent holds
                themedRule("\(b) ul\(part)__children", "margin: 2px 0 6px 13px; padding-left: 10px; border-left: 1px solid \(line)"),
                themedRule("\(b)__item + \(part)__item", "margin-top: 1px"),
                // titles wrap (long Dutch compounds break), never truncate
                themedRule("\(b)__link", "display: block; padding: 6px 10px; border-radius: var(--wc-radius-m, 8px); color: \(soft); font-size: var(--wc-size-s, .92rem); font-weight: 500; line-height: 1.35; overflow-wrap: anywhere; hyphens: auto; text-decoration: none; transition: background \(ease), color \(ease)"),
                themedRule("\(b)__link:hover", "color: \(ink); background: color-mix(in oklab, \(ink) 5%, transparent)"),
                themedRule("\(b)__link[data-docs-tree-trail]", "color: \(ink); font-weight: var(--wc-weight-strong, 600)"),
                themedRule("\(b)__link[aria-current=page]", "color: \(ink); font-weight: var(--wc-weight-strong, 600); background: \(tint)"),
                themedRule("\(b)__item[data-depth=\"0\"] > \(part)__link, \(b)__item[data-depth=\"0\"] > \(part)__row > \(part)__link, \(b)__item[data-depth=\"0\"] > \(part)__group > \(part)__summary > \(part)__link", "color: \(ink); font-weight: var(--wc-weight-strong, 600)"),
                // the chevron and the count sit on the title's first line
                themedRule("\(b)__summary", "display: flex; align-items: flex-start; gap: 2px; list-style: none; cursor: pointer"),
                themedRule("\(b)__summary::-webkit-details-marker", "display: none"),
                themedRule("\(b)__summary::before", "content: \"\"; flex: none; width: 6px; height: 6px; margin: calc(6px + .675em - 4px) 4px 0 2px; border-right: 1.5px solid \(soft); border-bottom: 1.5px solid \(soft); transform: rotate(-45deg); transition: transform \(ease)"),
                themedRule("\(b)__group[open] > \(part)__summary::before", "transform: rotate(45deg)"),
                themedRule("\(b)__summary \(part)__link", "flex: 1; min-width: 0"),
                themedRule("\(b)__count", "flex: none; padding: 6px 8px 0 4px; color: \(soft); font-size: var(--wc-size-xs, .8rem); font-variant-numeric: tabular-nums; line-height: 1.6"),
                // a mark on the title's first line, beside the link
                themedRule("\(b)__row", "display: flex; align-items: flex-start; gap: 2px"),
                themedRule("\(b)__row > \(part)__link", "flex: 1; min-width: 0"),
                themedRule("\(b)__mark", "flex: none; margin: 7px 6px 0 2px; padding: 1px 6px; border-radius: 999px; font-size: var(--wc-size-xs, .75rem); font-weight: var(--wc-weight-strong, 600); line-height: 1.4"),
                themedRule("\(b)__mark--new", "background: var(--wc-color-brand, var(--link-color)); color: var(--wc-color-brand-contrast, #fff)"),
                themedRule("\(b)__mark--revised", "background: \(tint); color: \(ink)"),
                themedRule("\(b)__divider", "margin: 12px 0 4px; padding-top: 12px; border-top: 1px solid \(line)"),
                themedRule("\(b)__divider-title", "display: block; padding: 0 10px 2px; color: \(soft); font-size: var(--wc-label-size, .72rem); font-weight: var(--wc-label-weight, 600); letter-spacing: var(--wc-label-tracking, .06em); text-transform: var(--wc-label-case, uppercase)"),
                themedRule(b + " [hidden]", "display: none"),

                // the panel: the tree as a page's navigator
                // room for the focus ring inside any scrolling sidebar (an overflow box clips outlines)
                themedRule(panel, "display: grid; gap: 8px; min-width: 0; padding: 4px"),
                // the filter, in the panel or the rail: its own width, never wider
                themedRule("\(own)__label", "position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); white-space: nowrap"),
                themedRule("\(own)__filter", "display: block; box-sizing: border-box; width: 100%; min-width: 0; min-height: 38px; padding: 7px 12px; border: 1px solid \(line); border-radius: var(--wc-radius-m, 8px); background: \(raised); color: \(ink); font: inherit; font-size: var(--wc-size-s, .92rem)"),
                themedRule("\(rail) .\(block)__filter", "margin: 0 0 10px"),
                // the ring inside the field: a scrolling rail clips what is drawn outside
                themedRule("\(own)__filter:focus-visible", "outline: var(--wc-focus-width, 2px) solid var(--wc-color-focus, var(--link-color)); outline-offset: -2px"),
                themedRule("\(own)__empty", "margin: 0; padding: 6px 10px; color: \(soft); font-size: var(--wc-size-s, .92rem)"),
                themedRule("\(own)__empty[hidden]", "display: none"),
            ],
            media: [PreviewRoles.reducedMotion("\(b)__summary::before", "\(b)__link")]
        )
    }

    /// The filter (panel or rail): a page shows when its title (or its group's)
    /// contains the text; a group with a match opens, and closes again
    /// (as it was) when the field is cleared.
    public static var filterScript: JSScript {
        JSSource(filterSource).as_inline_script()
    }

    static let filterSource = #"""
    (() => {
      document.querySelectorAll('[data-docs-tree-filter]').forEach((field) => {
        const panel = field.closest('[data-docs-tree-scope]');
        if (!panel) return;
        const empty = panel.querySelector('[data-docs-tree-empty]');
        const groups = [...panel.querySelectorAll('details.wc-docs-tree__group')];
        groups.forEach((group) => { group.dataset.docsTreeOpen = group.open ? '1' : ''; });
        const own = (item) => {
          const link = item.querySelector(':scope > a, :scope > .wc-docs-tree__row > a, :scope > details > summary > a');
          return link ? link.textContent.toLowerCase() : '';
        };
        const apply = () => {
          const q = field.value.trim().toLowerCase();
          let shown = 0;
          const visit = (item, parentHit) => {
            const hit = parentHit || !q || own(item).includes(q);
            const children = [...item.querySelectorAll(':scope > details > ul > li.wc-docs-tree__item')];
            let childHit = false;
            for (const child of children) childHit = visit(child, hit) || childHit;
            const visible = hit || childHit;
            item.hidden = !visible;
            const group = item.querySelector(':scope > details');
            if (group) group.open = q ? childHit || (hit && !parentHit && children.length > 0) : group.dataset.docsTreeOpen === '1';
            if (visible) shown += 1;
            return visible;
          };
          panel.querySelectorAll('.wc-docs-tree > li.wc-docs-tree__item').forEach((item) => visit(item, false));
          panel.querySelectorAll('.wc-docs-tree__divider').forEach((divider) => { divider.hidden = Boolean(q); });
          if (empty) empty.hidden = shown > 0;
        };
        field.addEventListener('input', apply);
        field.addEventListener('keydown', (event) => {
          if (event.key === 'Escape' && field.value) { field.value = ''; apply(); }
        });
      });
    })();
    """#
}
