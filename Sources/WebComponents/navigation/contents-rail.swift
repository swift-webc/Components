import CSS
import Constructors
import DSL
import Foundation
import HTML
import JS

/// The contents of a long page beside it: a sticky list of its sections
/// that marks the one being read (`aria-current="location"`) and shows how
/// far along the reader is. On a narrow screen it folds into a bar at the
/// top ("Inhoud · 4 van 16", then the article) that opens the list;
/// choosing an entry closes it again.
///
/// The entries point at ids on the page (`#legal-terms-section-payment`);
/// the script follows those elements as the page scrolls.
public struct ContentsRail: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-contents"

    public enum Token: String, CaseIterable, Sendable {
        case ink
        case muted
        case current
        case current_ground = "current-ground"
        case marker
        case edge
        case ground
        case lift
        case radius
        case progress
        case progress_track = "progress-track"
        /// Where the rail sticks: below a sticky header, set it to the
        /// header's height.
        case top
        /// The rail's width beside the page.
        case width
        /// How much has been read, 0 to 1: the script sets it.
        case read
        /// The corners of the bar on a narrow screen, a card under the
        /// header.
        case bar_radius = "bar-radius"
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .ink: return .role(.color(.text))
        case .muted: return .role(.color(.text_muted))
        case .current: return .role(.color(.text))
        case .current_ground: return .literal("transparent")
        case .marker: return .role(.color(.accent_mark))
        case .edge: return .role(.color(.border_subtle))
        case .ground: return .role(.color(.surface_raised))
        case .lift: return .role(.shadow(.low))
        case .radius: return .role(.radius(.m))
        case .progress: return .role(.color(.accent_mark))
        case .progress_track: return .role(.color(.border_subtle))
        case .top: return .literal("16px")
        case .width: return .literal("17rem")
        case .read: return .literal("0")
        case .bar_radius: return .role(.radius(.l))
        }
    }

    public struct Entry: Sendable, Hashable {
        /// The id of the element it points at.
        public let target: String
        /// "Artikel 4", "4.": shown before the title, read in the bar.
        public let number: String?
        public let title: String

        public init(
            target: String,
            number: String? = nil,
            title: String
        ) {
            self.target = target
            self.number = number
            self.title = title
        }
    }

    public let label: String
    public let entries: [Entry]
    /// The bar's position text: `{n}` and `{total}` are filled in.
    public let position: String
    public let showsProgress: Bool
    /// A sticky header above the page (a selector): the rail sticks below
    /// it, and links land below it and the rail's bar, measured as it
    /// changes. Nil: the `top` token decides.
    public let below: String?
    /// The site's tree around the entries (docs): its pages, the way to
    /// this one open, the entries nested under it (`DocsSiteTree`). The
    /// script follows only the entries.
    public let tree: DocsSiteTree?

    public init(
        label: String = "Inhoud",
        entries: [Entry],
        position: String = "{n} van {total}",
        showsProgress: Bool = true,
        below: String? = nil,
        tree: DocsSiteTree? = nil
    ) {
        self.tree = tree
        self.below = below
        self.label = label
        self.entries = entries
        self.position = position
        self.showsProgress = showsProgress
    }

    public static func element(
        _ name: String
    ) -> String {
        block + "__" + name
    }

    public var nodes: ReusableComponentNodes {
        .body([node()], stylesheets: [Self.css()])
    }

    public func node() -> any HTMLNode {
        let e = Self.element
        var attributes: HTMLAttribute = ["class": Self.block, "aria-label": label, "data-contents": "", "data-position": position]
        if let below { attributes.merge(["data-below": below]) }
        if tree != nil { attributes.merge(["data-contents-tree": ""]) }
        if tree?.filter != nil { attributes.merge([DocsSiteTree.scope: ""]) }
        return HTML.el(.nav, attributes) {
            HTML.el(.details, ["class": e("fold"), "open": ""]) {
                HTML.el(.summary, ["class": e("bar")]) {
                    HTML.span(["class": e("heading")]) {
                        HTML.span(["class": e("label")]) { HTML.text(label) }
                        HTML.span(["class": e("where"), "data-contents-where": ""]) {
                            if !entries.isEmpty {
                                HTML.text(position.replacingOccurrences(of: "{n}", with: "1").replacingOccurrences(of: "{total}", with: "\(entries.count)"))
                            }
                        }
                    }
                    HTML.span(["class": e("now"), "data-contents-now": "", "aria-live": "polite"]) {
                        if let first = entries.first {
                            HTML.text((first.number.map { $0 + " · " } ?? "") + first.title)
                        }
                    }
                    HTML.span(["class": e("chevron"), "aria-hidden": "true"]) {}
                }
                HTML.p(["class": e("title")]) { HTML.text(label) }
                if let tree {
                    tree.field
                    tree.list(topics: items())
                    tree.empty
                } else {
                    HTML.ol(["class": e("list")]) { items() }
                }
            }
            if showsProgress {
                HTML.div(["class": e("progress"), "aria-hidden": "true"]) {
                    HTML.span(["class": e("progress-fill")]) {}
                }
            }
        }
    }

    /// The entries as list items: the plain list's, or the topics the tree
    /// nests under the current page.
    private func items() -> [any HTMLNode] {
        let e = Self.element
        return entries.enumerated().map { index, entry in
            HTML.li {
                HTML.a(
                    "#" + entry.target,
                    HTML.attrs(
                        ["class": e("link"), "data-contents-target": entry.target, "data-index": "\(index + 1)"],
                        index == 0 ? ["aria-current": "location"] : [:]
                    )
                ) {
                    if let number = entry.number {
                        HTML.span(["class": e("number")]) { HTML.text(number) }
                    }
                    HTML.span(["class": e("entry")]) { HTML.text(entry.title) }
                }
            }
        }
    }

    public static func css() -> CSSStyleSheet {
        func e(_ name: String) -> String { "." + element(name) }
        let root = "." + block
        let strong = themeValue(.weight(.strong))
        let fast = themeValue(.duration(.fast))

        return CSSStyleSheet(
            rules: [
                themedRule(root, "position: sticky; top: \(token(.top)); z-index: 5; display: grid; grid-template-rows: minmax(0, 1fr) auto; gap: 12px; width: \(token(.width)); max-height: calc(100vh - \(token(.top)) - 16px); color: \(token(.ink)); font-size: .92rem; line-height: 1.35"),
                themedRule(e("fold"), "display: block; min-height: 0; max-height: calc(100vh - \(token(.top)) - 40px); overflow-y: auto; overscroll-behavior: contain; scrollbar-width: none; padding-bottom: 4px"),
                // it scrolls by itself when long, without a second scrollbar beside the page's
                themedRule(e("fold") + "::-webkit-scrollbar", "display: none"),
                themedRule(e("bar"), "display: none"),
                themedRule(e("title"), "margin: 0 0 10px; color: \(token(.muted)); font-size: .74rem; font-weight: \(strong); letter-spacing: .08em; text-transform: uppercase"),
                themedRule(e("list") + ", " + root + " .wc-docs-tree__topics", "display: grid; gap: 1px; margin: 0; padding: 0; list-style: none; border-left: 2px solid \(token(.edge))"),
                themedRule(root + " .wc-docs-tree__topics", "margin: 4px 0 10px 10px"),
                themedRule(root + "[data-contents-tree] " + e("title"), "position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); white-space: nowrap"),
                themedRule(e("link"), "display: grid; grid-template-columns: auto minmax(0, 1fr); gap: 10px; margin-left: -2px; padding: 5px 10px 5px 12px; border-left: 2px solid transparent; border-radius: 0 \(token(.radius)) \(token(.radius)) 0; color: \(token(.muted)); text-decoration: none; transition: color \(fast) ease, background-color \(fast) ease, border-color \(fast) ease"),
                themedRule(e("link") + ":hover", "color: \(token(.ink))"),
                themedRule(e("link") + "[aria-current]", "border-left-color: \(token(.marker)); background: \(token(.current_ground)); color: \(token(.current))"),
                themedRule(e("link") + ":focus-visible", "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 1px"),
                themedRule(e("number"), "min-width: 1.2em; opacity: .55; font-variant-numeric: tabular-nums"),
                themedRule(e("link") + "[aria-current] " + e("number"), "opacity: .8"),
                themedRule(e("progress"), "height: 3px; border-radius: 3px; background: \(token(.progress_track)); overflow: hidden"),
                themedRule(e("progress-fill"), "display: block; height: 100%; width: 100%; background: \(token(.progress)); transform-origin: left; transform: scaleX(\(token(.read)))"),
                themedRule(e("chevron"), "width: 9px; height: 9px; margin-left: auto; border-right: 2px solid currentColor; border-bottom: 2px solid currentColor; transform: translateY(-2px) rotate(45deg); transition: transform \(fast) ease"),
            ],
            media: [
                // a bar at the top that opens the list
                CSS.media(
                    "(max-width: 959px)",
                    // a card under the header, like it
                    themedRule(root, "width: auto; max-height: none; grid-template-rows: auto auto; gap: 0; margin: 0; overflow: hidden; border-radius: \(token(.bar_radius)); background: \(token(.ground)); box-shadow: \(token(.lift))"),
                    themedRule(e("bar"), "display: grid; grid-template-columns: minmax(0, 1fr) auto; align-items: center; gap: 2px 12px; min-height: 52px; padding: 9px 18px; cursor: pointer; list-style: none"),
                    themedRule(e("bar") + "::-webkit-details-marker", "display: none"),
                    themedRule(e("heading"), "display: flex; gap: 6px; color: \(token(.muted)); font-size: .72rem; font-weight: \(strong); letter-spacing: .08em; text-transform: uppercase"),
                    themedRule(e("where"), "font-variant-numeric: tabular-nums"),
                    themedRule(e("where") + ":not(:empty)::before", "content: \"· \""),
                    // the whole title, over two lines at most
                    themedRule(e("now"), "grid-column: 1; overflow: hidden; display: -webkit-box; -webkit-box-orient: vertical; -webkit-line-clamp: 2; line-clamp: 2; font-weight: \(strong); line-height: 1.3"),
                    themedRule(e("chevron"), "grid-column: 2; grid-row: 1 / span 2; flex: none; margin-left: 0"),
                    themedRule(e("fold") + "[open] " + e("chevron"), "transform: translateY(2px) rotate(-135deg)"),
                    themedRule(e("fold"), "max-height: none; overflow: visible"),
                    themedRule(e("fold") + "[open] " + e("list") + ", " + e("fold") + "[open] > .wc-docs-tree", "max-height: min(60vh, 520px); overflow: auto; overscroll-behavior: contain; padding: 4px 12px 14px 16px; border-left: 0"),
                    themedRule(e("title"), "display: none"),
                    themedRule(e("progress"), "height: 2px; border-radius: 0")
                ),
                CSS.media(
                    "(prefers-reduced-motion: reduce)",
                    themedRule(e("link") + ", " + e("chevron"), "transition: none")
                ),
                CSS.media(
                    "print",
                    themedRule(root, "display: none")
                ),
            ]
        )
    }

    /// The rail's scripts: its own, and the tree's filter when it has one.
    public var scripts: [JSScript] {
        tree?.filter == nil ? [Self.script] : [Self.script, DocsSiteTree.filterScript]
    }

    public static var script: JSScript {
        JSSource(source).as_inline_script()
    }

    static let source = #"""
    (() => {
      const wide = matchMedia('(min-width: 960px)');
      document.querySelectorAll('[data-contents]').forEach((rail) => {
        const fold = rail.querySelector('details');
        const now = rail.querySelector('[data-contents-now]');
        const where = rail.querySelector('[data-contents-where]');
        const links = [...rail.querySelectorAll('[data-contents-target]')];
        const targets = links.map((link) => document.getElementById(link.dataset.contentsTarget));
        if (!links.length || targets.some((t) => !t)) return;
        const position = rail.dataset.position || '{n} van {total}';
        let current = -1;

        // open beside the page, folded into the bar on a narrow screen
        const layout = () => { fold.open = wide.matches; };
        layout();
        wide.addEventListener('change', layout);

        // below a sticky header: stick under it, and let links land under
        // it (and under the bar on a narrow screen)
        const header = rail.dataset.below ? document.querySelector(rail.dataset.below) : null;
        const place = () => {
          if (!header) return;
          const height = Math.ceil(header.getBoundingClientRect().height);
          const gap = wide.matches ? 16 : 8;
          rail.style.setProperty('--wc-contents-top', (height + gap) + 'px');
          const bar = wide.matches ? 0 : rail.querySelector('summary').offsetHeight + gap;
          document.documentElement.style.scrollPaddingTop = (height + bar + 16) + 'px';
        };
        if (header) {
          place();
          new ResizeObserver(place).observe(header);
          wide.addEventListener('change', place);
        }

        const offset = () => {
          const top = parseFloat(getComputedStyle(rail).top) || 0;
          return top + (wide.matches ? 0 : rail.querySelector('summary').offsetHeight) + 24;
        };

        const mark = (index) => {
          if (index === current) return;
          current = index;
          links.forEach((link, i) => {
            if (i === index) link.setAttribute('aria-current', 'location');
            else link.removeAttribute('aria-current');
          });
          const link = links[index];
          const number = link.querySelector('[class$="__number"]');
          const title = link.querySelector('[class$="__entry"]').textContent;
          now.textContent = (number ? number.textContent + ' · ' : '') + title;
          if (where) where.textContent = position.replace('{n}', index + 1).replace('{total}', links.length);
          // keep the marked entry in view inside the rail, never scroll the page
          const list = wide.matches ? fold : null;
          if (list && list.scrollHeight > list.clientHeight) {
            const top = link.offsetTop - list.offsetTop;
            if (top < list.scrollTop || top + link.offsetHeight > list.scrollTop + list.clientHeight) {
              list.scrollTop = top - list.clientHeight / 3;
            }
          }
        };

        let queued = false;
        const update = () => {
          queued = false;
          const line = offset();
          let index = 0;
          targets.forEach((t, i) => { if (t.getBoundingClientRect().top <= line) index = i; });
          // the last entry is current once the page can't scroll further
          if (innerHeight + scrollY >= document.documentElement.scrollHeight - 2) index = targets.length - 1;
          mark(index);
          const first = targets[0].getBoundingClientRect().top + scrollY;
          const last = targets[targets.length - 1];
          const end = last.getBoundingClientRect().bottom + scrollY - innerHeight;
          const read = end > first ? Math.min(1, Math.max(0, (scrollY - first + line) / (end - first + line))) : 1;
          rail.style.setProperty('--wc-contents-read', read.toFixed(3));
        };
        const queue = () => { if (!queued) { queued = true; requestAnimationFrame(update); } };
        addEventListener('scroll', queue, { passive: true });
        addEventListener('resize', queue);
        update();

        // choosing an entry in the bar folds it away again
        links.forEach((link) => link.addEventListener('click', () => {
          if (!wide.matches) fold.open = false;
        }));
      });
    })();
    """#
}
