import Constructors
import CSS
import Difference
import Foundation
import HTML
import Primitives

/// A site's live page tree against the tree planned for it, compared with
/// Difference's `TreeDiffer` on each page's address: pages the plan adds,
/// removes or renames (a page that moves is a removal and an addition: its
/// address is its identity). The live side is the site's public pages from
/// its route table; the planned side is that tree with the plan's changes,
/// so a plan only says what it changes.
public struct PageTreeComparison: Sendable {
    public struct Page: Sendable, Equatable {
        public var href: String
        public var title: String
        public var note: String?
    }

    /// One change the plan makes to the live tree.
    public enum Change: Sendable {
        case add(href: String, title: String, note: String)
        case remove(href: String, note: String)
        case rename(href: String, title: String, note: String)
    }

    public let site: String
    public let live: [Page]
    public let changes: [Change]

    public init(
        site: String,
        pages: [Site.Page],
        changes: [Change]
    ) {
        self.site = site
        self.live = pages.filter { $0.audience == .everyone }.map { Page(href: $0.href, title: $0.title) }
        self.changes = changes
    }

    public var planned: [Page] {
        var pages = live
        for change in changes {
            switch change {
            case .add(let href, let title, let note):
                pages.append(Page(href: href, title: title, note: note))
            case .remove(let href, _):
                pages.removeAll { $0.href == href }
            case .rename(let href, let title, let note):
                if let index = pages.firstIndex(where: { $0.href == href }) {
                    pages[index].title = title
                    pages[index].note = note
                }
            }
        }
        return pages
    }

    /// Pages nested by address: each under the nearest page above it.
    static func tree(
        _ pages: [Page]
    ) -> Tree<Page> {
        let hrefs = Set(pages.map(\.href))
        func parent(_ href: String) -> String? {
            guard href != "/" else { return nil }
            var parts = href.split(separator: "/", omittingEmptySubsequences: true).map(String.init)
            while !parts.isEmpty {
                parts.removeLast()
                let candidate = parts.isEmpty ? "/" : "/" + parts.joined(separator: "/") + "/"
                if hrefs.contains(candidate) { return candidate }
            }
            return nil
        }
        var children: [String?: [Page]] = [:]
        for page in pages {
            children[parent(page.href), default: []].append(page)
        }
        func node(_ page: Page) -> Tree<Page>.Node {
            Tree<Page>.Node(page, children: (children[page.href] ?? []).sorted { $0.href < $1.href }.map(node))
        }
        return Tree(roots: (children[nil] ?? []).sorted { $0.href < $1.href }.map(node))
    }

    public var difference: TreeDifference<Page>? {
        try? TreeDiffer.make(
            before: Self.tree(live),
            after: Self.tree(planned),
            source: .planned,
            identity: \.href,
            label: \.title,
            equivalent: { $0.title == $1.title }
        )
    }

    // MARK: - drawing

    public var counts: [TreeChangeKind: Int] {
        var counts: [TreeChangeKind: Int] = [:]
        func walk(_ nodes: [Tree<TreeDifference<Page>.Entry>.Node]) {
            for node in nodes {
                counts[node.value.change, default: 0] += 1
                walk(node.children)
            }
        }
        walk(difference?.tree.roots ?? [])
        return counts
    }

    /// The planned tree as a nested list, every page marked with what
    /// the plan does to it; unchanged pages muted.
    var html: String {
        guard let difference else { return "<p>The trees could not be compared.</p>" }
        func escape(_ text: String) -> String { UXFlowFigure.escape(text) }
        func item(_ node: Tree<TreeDifference<Page>.Entry>.Node) -> String {
            let entry = node.value
            let page = entry.after ?? entry.before
            let change = entry.change == .unchanged ? "" : "<span class=\"wc-page-tree__mark\">\(entry.change.rawValue.replacingOccurrences(of: "_", with: " "))</span>"
            let renamed = entry.change == .modified || entry.change == .moved_modified ? " <span class=\"wc-page-tree__was\">was “\(escape(entry.before?.title ?? ""))”</span>" : ""
            let note = page?.note.map { "<span class=\"wc-page-tree__note\">\(escape($0))</span>" } ?? ""
            let kids = node.children.isEmpty ? "" : "<ul>" + node.children.map(item).joined() + "</ul>"
            return "<li class=\"wc-page-tree__\(entry.change.rawValue)\"><span class=\"wc-page-tree__row\">\(change)<span class=\"wc-page-tree__title\">\(escape(entry.label))</span>\(renamed)<code>\(escape(page?.href ?? entry.id))</code></span>\(note)\(kids)</li>"
        }
        return "<div class=\"wc-page-tree\"><ul>" + difference.tree.roots.map(item).joined() + "</ul></div>"
    }

    public var node: any HTMLNode { HTML.raw(html) }

    static var rules: [CSSRule] {
        [
            PlanningStyle.rule(".wc-page-tree ul", "margin: 0; padding: 0 0 0 18px; list-style: none; border-left: 1px solid var(--wc-color-border-subtle)"),
            PlanningStyle.rule(".wc-page-tree > ul", "padding-left: 0; border-left: 0"),
            PlanningStyle.rule(".wc-page-tree li", "margin: 0; padding: 3px 0"),
            PlanningStyle.rule(".wc-page-tree__row", "display: flex; flex-wrap: wrap; align-items: baseline; gap: 8px"),
            PlanningStyle.rule(".wc-page-tree__title", "font-weight: 600"),
            PlanningStyle.rule(".wc-page-tree code", "color: var(--wc-color-text-muted); font-size: 12.5px"),
            PlanningStyle.rule(".wc-page-tree__unchanged > .wc-page-tree__row", "opacity: .6"),
            PlanningStyle.rule(".wc-page-tree__unchanged > .wc-page-tree__row .wc-page-tree__title", "font-weight: 500"),
            PlanningStyle.rule(".wc-page-tree__mark", "padding: 1px 7px; border-radius: 999px; font-size: 11px; font-weight: 650; letter-spacing: .04em; text-transform: uppercase; color: var(--wc-color-surface-raised); background: var(--wc-color-text-muted)"),
            PlanningStyle.rule(".wc-page-tree__added > .wc-page-tree__row .wc-page-tree__mark", "background: #2d8a4e"),
            PlanningStyle.rule(".wc-page-tree__removed > .wc-page-tree__row .wc-page-tree__mark", "background: #c0392b"),
            PlanningStyle.rule(".wc-page-tree__removed > .wc-page-tree__row .wc-page-tree__title", "text-decoration: line-through"),
            PlanningStyle.rule(".wc-page-tree__modified > .wc-page-tree__row .wc-page-tree__mark, .wc-page-tree__moved > .wc-page-tree__row .wc-page-tree__mark, .wc-page-tree__moved_modified > .wc-page-tree__row .wc-page-tree__mark", "background: #c98a06"),
            PlanningStyle.rule(".wc-page-tree__was", "color: var(--wc-color-text-muted); font-size: 13px"),
            PlanningStyle.rule(".wc-page-tree__note", "display: block; margin: 2px 0 0; color: color-mix(in oklab, var(--wc-color-text-muted) 77%, var(--wc-color-text)); font-size: 13.5px"),
        ]
    }
}
