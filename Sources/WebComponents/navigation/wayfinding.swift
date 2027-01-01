import Constructors
import CSS
import HTML

/// Where you are and where you can go next, in one row, from the site's
/// tree (`Site.NavigationContext`): the trail up to the current page's
/// group (its section, or the page itself when it has pages), then a switch
/// with the group's overview and its pages, the current one filled. The
/// switch replaces the last crumb, so no name shows twice, and breadcrumbs
/// never sit beside a separate row of pills. For main sites and docs alike.
///
/// - Few pages (`inlineLimit`) whose names fit beside the trail show as
///   pills; more, longer names, or a narrower row, as one pill with ▾ that
///   opens the list. The row never scrolls sideways to reach a page.
/// - A top-level page without pages shows nothing: the header marks it.
/// - From four steps the middle of the trail folds into "…".
/// - Narrow (the row's own width, `@container`): "‹ parent" and the switch.
/// - `treeAside`: a sidebar tree lists the siblings wherever it shows (docs,
///   from 1201px); there the switch steps back to the plain current name.
public struct Wayfinding: Sendable {
    public struct Copy: Sendable {
        public var label: String
        public var overview: String
        public var pages: String

        public init(
            label: String,
            overview: String,
            pages: String
        ) {
            self.label = label
            self.overview = overview
            self.pages = pages
        }

        public static let dutch = Copy(label: "Je bent hier", overview: "Overzicht", pages: "Pagina's in dit onderdeel")
        public static let english = Copy(label: "You are here", overview: "Overview", pages: "Pages in this part")
    }

    public static let block = "wc-way"

    public let context: Site.NavigationContext
    public let copy: Copy
    public let inlineLimit: Int
    public let treeAside: Bool

    public init(
        _ context: Site.NavigationContext,
        copy: Copy = .dutch,
        inlineLimit: Int = 5,
        treeAside: Bool = false
    ) {
        self.context = context
        self.copy = copy
        self.inlineLimit = inlineLimit
        self.treeAside = treeAside
    }

    typealias Item = Site.NavigationTree.Item

    /// The item whose pages form the switch: the current page when it has
    /// pages, else its parent; nil for a top-level page without pages.
    var group: Item? {
        guard let here = context.trail.last else { return nil }
        if !here.children.isEmpty { return here }
        return context.trail.count >= 2 ? context.trail[context.trail.count - 2] : nil
    }

    /// The home, then the trail down to the group (itself included), the
    /// middle folded from four steps.
    var crumbs: [Item?] {
        guard let group, let index = context.trail.firstIndex(of: group) else { return [] }
        let steps: [Item] = (context.tree.home.map { [$0] } ?? []) + context.trail[...index]
        guard steps.count > 4 else { return steps.map { Optional($0) } }
        return [steps[0], nil] + steps.suffix(2).map { Optional($0) }
    }

    /// The row widths (px) below which pills give way to the menu; every row
    /// does at the narrow form's 560.
    static let fits = [560, 680, 800, 920, 1040, 1140]

    /// The narrowest of `fits` at which the whole trail and these pills show
    /// in full; nil when not even the widest row holds them.
    func fit(
        _ labels: [String]
    ) -> Int? {
        let size = 14.4
        let trail = crumbs.reduce(0.0) { width, crumb in
            // a step stops at 16em; the "›" and the gaps around it
            width + min(LabelWidth.estimate(crumb?.label ?? "…", fontSize: size), 16 * size) + 20
        }
        let pills = labels.reduce(6.0) { $0 + LabelWidth.estimate($1, fontSize: size) + 26 }
        return Self.fits.first { Double($0) >= trail + pills }
    }

    public var nodes: ReusableComponentNodes {
        .body([element], stylesheets: [Self.stylesheet()])
    }

    public var element: any HTMLNode {
        guard let group, let here = context.trail.last else { return HTML.blank() }
        let b = Self.block
        let options: [(label: String, item: Item)] = [(copy.overview, group)] + group.children.map { ($0.label, $0) }
        let fit = options.count <= inlineLimit ? fit(options.map(\.label)) : nil
        let mode = fit == nil ? "menu" : "pills"
        let currentLabel = here == group ? copy.overview : here.label

        var root: HTMLAttribute = ["class": b, "aria-label": copy.label, "data-way": mode]
        if let fit { root.merge(["data-way-fit": "\(fit)"]) }
        if treeAside { root.merge(["data-way-tree": ""]) }

        func option(_ label: String, _ item: Item) -> any HTMLNode {
            var attrs: HTMLAttribute = ["href": item.href]
            if context.isCurrent(item) { attrs.merge(["aria-current": "page"]) }
            return HTML.a(attrs) { HTML.text(label) }
        }

        return HTML.nav(root) {
            HTML.el(.ol, ["class": "\(b)__trail", "role": "list"]) {
                for crumb in crumbs {
                    if let crumb {
                        HTML.li(["class": "\(b)__step"]) { HTML.a(crumb.href, [:]) { HTML.text(crumb.label) } }
                    } else {
                        HTML.li(["class": "\(b)__step \(b)__step--fold", "aria-hidden": "true"]) { HTML.text("…") }
                    }
                }
                HTML.li(["class": "\(b)__here"]) {
                    HTML.span(["class": "\(b)__current", "aria-current": "page"]) { HTML.text(currentLabel) }
                    if mode == "pills" {
                        HTML.div(["class": "\(b)__pills"]) {
                            for (label, item) in options { option(label, item) }
                        }
                    }
                    HTML.el(.details, ["class": "\(b)__menu"]) {
                        HTML.el(.summary, ["aria-label": copy.pages]) {
                            HTML.span(["class": "\(b)__label"]) { HTML.text(currentLabel) }
                        }
                        HTML.ul(["role": "list"]) {
                            for (label, item) in options { HTML.li { option(label, item) } }
                        }
                    }
                }
            }
        }
    }

    public static func stylesheet() -> CSSStyleSheet {
        let b = "." + block
        let ink = CSSTheme.value(.color(.text), legacy: "--text-color").description
        let soft = CSSTheme.value(.color(.text_muted), legacy: "--muted-text-color").description
        let card = CSSTheme.value(.color(.surface_raised), legacy: "--surface-color").description
        let line = CSSTheme.value(.color(.border_subtle), legacy: "--border-color").description
        let pill = CSSTheme.value(.radius(.pill)).description
        let radius = CSSTheme.value(.radius(.l)).description
        let low = CSSTheme.value(.shadow(.low)).description
        let high = CSSTheme.value(.shadow(.high)).description
        let ease = CSSTheme.value(.duration(.fast)).description + " " + CSSTheme.value(.easing).description

        return CSSStyleSheet(
            rules: [
                themedRule(b, "container: way / inline-size; box-sizing: border-box; width: 100%; align-self: stretch; max-width: var(--wc-layout-width, 1180px); margin: 0 auto; padding: 14px var(--wc-layout-gutter, 20px) 0; font-size: .9rem"),
                themedRule("\(b)__trail", "display: flex; align-items: center; gap: 6px; min-width: 0; margin: 0; padding: 0; list-style: none; white-space: nowrap"),
                themedRule("\(b)__trail > li", "display: flex; align-items: center; gap: 6px; min-width: 0"),
                themedRule("\(b)__trail > li + li::before", "content: \"›\"; color: \(soft); opacity: .7"),
                themedRule("\(b)__trail > li\(b)__step", "flex: 0 1 auto; max-width: 16em"),
                themedRule("\(b)__step a", "display: block; overflow: hidden; text-overflow: ellipsis; color: \(soft); text-decoration: none"),
                themedRule("\(b)__step a:hover", "color: \(ink); text-decoration: underline; text-underline-offset: 3px"),
                themedRule("\(b)__step--fold", "color: \(soft)"),
                themedRule("\(b)__trail > li\(b)__here", "flex: 0 4 auto; min-width: 0; max-width: 100%"),

                // the switch: pills when few, otherwise the ▾ menu; the plain name only beside a tree
                themedRule("\(b)__current", "display: none; color: \(ink); font-weight: var(--wc-weight-strong, 600); overflow: hidden; text-overflow: ellipsis"),
                themedRule("\(b)__pills", "display: inline-flex; gap: 2px; padding: 3px; border-radius: \(pill); background: color-mix(in oklab, \(ink) 5%, transparent); overflow-x: auto; scrollbar-width: none"),
                themedRule("\(b)__pills a", "padding: 5px 12px; border-radius: \(pill); color: \(soft); font-weight: 500; text-decoration: none; transition: background \(ease), color \(ease)"),
                themedRule("\(b)__pills a:hover", "color: \(ink)"),
                themedRule("\(b)__pills a[aria-current]", "background: \(card); color: \(ink); box-shadow: \(low)"),
                themedRule("\(b)[data-way=\"pills\"] \(b)__menu", "display: none"),

                themedRule("\(b)__menu", "position: relative; min-width: 0; max-width: 100%"),
                themedRule("\(b)__label", "min-width: 0; overflow: hidden; text-overflow: ellipsis"),
                themedRule("\(b)__menu summary", "display: inline-flex; align-items: center; gap: 8px; padding: 5px 12px; border-radius: \(pill); box-shadow: inset 0 0 0 1px \(line); color: \(ink); font-weight: var(--wc-weight-strong, 600); list-style: none; cursor: pointer; max-width: 100%; box-sizing: border-box"),
                themedRule("\(b)__menu summary::-webkit-details-marker", "display: none"),
                themedRule("\(b)__menu summary::after", "content: \"\"; flex: none; width: 6px; height: 6px; margin-top: -3px; border-right: 1.5px solid currentColor; border-bottom: 1.5px solid currentColor; transform: rotate(45deg)"),
                themedRule("\(b)__menu[open] summary::after", "margin-top: 3px; transform: rotate(-135deg)"),
                themedRule("\(b)__menu ul", "position: absolute; left: 0; top: calc(100% + 8px); z-index: 50; width: max-content; min-width: 220px; max-width: 420px; box-sizing: border-box; max-height: min(60vh, 420px); overflow: auto; scrollbar-width: none; margin: 0; padding: 6px; list-style: none; border-radius: \(radius); background: \(card); box-shadow: \(high)"),
                themedRule("\(b)__menu ul a", "display: block; padding: 8px 12px; border-radius: var(--wc-radius-m, 8px); color: \(ink); text-decoration: none; white-space: normal; line-height: 1.35"),
                themedRule("\(b)__menu ul a:hover", "background: color-mix(in oklab, \(ink) 6%, transparent)"),
                themedRule("\(b)__menu ul a[aria-current]", "font-weight: var(--wc-weight-strong, 600); background: var(--wc-color-brand-soft, color-mix(in oklab, \(ink) 8%, transparent))"),
            ],
            media: fits.dropFirst().map { width in
                // these pills need a wider row than this: the menu, the trail whole
                CSSMedia(query: "@container way (max-width: \(width - 1)px)", rules: [
                    themedRule("\(b)[data-way-fit=\"\(width)\"] \(b)__pills", "display: none"),
                    themedRule("\(b)[data-way-fit=\"\(width)\"] \(b)__menu", "display: block"),
                ])
            } + [
                // narrow, by the row's own width: "‹ parent" and the switch as a menu
                CSSMedia(query: "@container way (max-width: 560px)", rules: [
                    themedRule("\(b)__trail > li\(b)__step", "display: none"),
                    themedRule("\(b)__trail > li\(b)__step:nth-last-child(2)", "display: flex; flex: 0 1 auto; max-width: 45%"),
                    themedRule("\(b)__trail > li\(b)__step:nth-last-child(2) a::before", "content: \"‹ \""),
                    themedRule("\(b)__trail > li + li::before", "content: none"),
                    themedRule("\(b)__trail", "gap: 12px"),
                    themedRule("\(b)__pills", "display: none"),
                    themedRule("\(b)[data-way=\"pills\"] \(b)__menu", "display: block"),
                    // the list as wide as the row, not hanging off its edge
                    themedRule("\(b)__trail", "position: relative"),
                    themedRule("\(b)__menu", "position: static"),
                    themedRule("\(b)__menu ul", "right: 0; width: auto; max-width: none"),
                ]),
                // beside the tree (docs, where the sidebar shows): the plain name
                CSSMedia(query: "(min-width: 1201px)", rules: [
                    themedRule("\(b)[data-way-tree] \(b)__pills, \(b)[data-way-tree] \(b)__menu", "display: none"),
                    themedRule("\(b)[data-way-tree] \(b)__current", "display: block"),
                ]),
                CSSMedia(query: "print", rules: [themedRule(b, "display: none")]),
            ]
        )
    }
}
