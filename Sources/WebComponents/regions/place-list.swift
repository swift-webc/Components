import CSS
import Constructors
import DSL
import HTML
import JS

/// Places as chips, in groups ("Alkmaar en omgeving", "Verder in
/// Noord-Holland"). A chip links where the place's page is, when there is
/// one; pointing at or focusing a chip lights up the same place on a
/// `RegionMap` (and the other way round), by name.
public struct PlaceList: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-places"

    public enum Token: String, CaseIterable, Sendable {
        case ground
        case ink
        case muted
        case edge
        case core_ground = "core-ground"
        case core_ink = "core-ink"
        case active_ground = "active-ground"
        case active_edge = "active-edge"
        case radius
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .ground: return .role(.color(.surface_raised))
        case .ink: return .role(.color(.text))
        case .muted: return .role(.color(.text_muted))
        case .edge: return .role(.color(.border_subtle))
        case .core_ground: return .role(.color(.brand))
        case .core_ink: return .role(.color(.brand_contrast))
        case .active_ground: return .role(.color(.brand_soft))
        case .active_edge: return .role(.color(.brand))
        case .radius: return .role(.radius(.pill))
        }
    }

    public struct Place: Sendable, Hashable {
        public let name: String
        public let href: String?
        /// The place the region centres on: drawn filled.
        public let core: Bool

        public init(
            _ name: String,
            href: String? = nil,
            core: Bool = false
        ) {
            self.name = name
            self.href = href
            self.core = core
        }
    }

    public struct Group: Sendable, Hashable {
        public let title: String
        public let note: String?
        public let places: [Place]

        public init(
            title: String,
            note: String? = nil,
            places: [Place]
        ) {
            self.title = title
            self.note = note
            self.places = places
        }
    }

    public let groups: [Group]
    /// The groups' heading level: 2 to 4.
    public let level: Int

    public init(
        groups: [Group],
        level: Int = 3
    ) {
        self.groups = groups
        self.level = min(4, max(2, level))
    }

    public static func element(
        _ name: String
    ) -> String {
        block + "__" + name
    }

    public var nodes: ReusableComponentNodes {
        .body([node()], stylesheets: [Self.css()], scripts: [Self.linkScript])
    }

    public func node() -> any HTMLNode {
        let e = Self.element
        let heading: HTMLTag = level == 2 ? .h2 : level == 3 ? .h3 : .h4
        return HTML.div(["class": Self.block]) {
            for group in groups {
                HTML.el(.section, ["class": e("group")]) {
                    HTML.el(heading, ["class": e("title")]) { HTML.text(group.title) }
                    if let note = group.note {
                        HTML.p(["class": e("note")]) { HTML.text(note) }
                    }
                    HTML.ul(["class": e("list")]) {
                        for place in group.places {
                            HTML.li {
                                let classes = place.core ? "\(e("place")) \(e("place"))--core" : e("place")
                                if let href = place.href {
                                    HTML.a(href, ["class": classes, "data-place": place.name]) { HTML.text(place.name) }
                                } else {
                                    HTML.span(["class": classes, "data-place": place.name]) { HTML.text(place.name) }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    public static func css() -> CSSStyleSheet {
        func e(_ name: String) -> String { "." + element(name) }
        let fast = themeValue(.duration(.fast))

        return CSSStyleSheet(
            rules: [
                themedRule("." + block, "display: grid; gap: 22px"),
                themedRule(e("group"), "display: grid; gap: 8px"),
                themedRule(e("title"), "margin: 0; font-size: 1.05rem; font-weight: \(themeValue(.weight(.strong))); line-height: 1.3"),
                themedRule(e("note"), "margin: 0; color: \(token(.muted)); font-size: .95rem"),
                themedRule(e("list"), "display: flex; flex-wrap: wrap; gap: 6px; margin: 4px 0 0; padding: 0; list-style: none"),
                themedRule(e("place"), "display: inline-flex; align-items: center; min-height: 34px; padding: 6px 12px; border: 1px solid \(token(.edge)); border-radius: \(token(.radius)); background: \(token(.ground)); color: \(token(.ink)); font-size: .9rem; line-height: 1.2; text-decoration: none; transition: background \(fast) ease, border-color \(fast) ease"),
                themedRule(e("place") + "--core", "border-color: \(token(.core_ground)); background: \(token(.core_ground)); color: \(token(.core_ink)); font-weight: \(themeValue(.weight(.strong)))"),
                themedRule(e("place") + "[data-active]:not(\(e("place"))--core)", "border-color: \(token(.active_edge)); background: \(token(.active_ground))"),
                themedRule("a" + e("place") + ":focus-visible", "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 2px"),
            ]
        )
    }

    /// Lights up every `[data-place]` with the name pointed at or focused:
    /// the map's dots and the lists' chips together. Shared by `RegionMap`
    /// and `PlaceList`; runs once.
    public static var linkScript: JSScript {
        JSSource(linkSource).as_inline_script()
    }

    static let linkSource = #"""
(() => {
  if (window.__wcPlaceLink) return;
  window.__wcPlaceLink = true;
  let active = null;
  const set = (name) => {
    if (name === active) return;
    active = name;
    document.querySelectorAll('[data-place]').forEach((el) => el.toggleAttribute('data-active', name !== null && el.dataset.place === name));
  };
  const find = (e) => (e.target instanceof Element ? e.target.closest('[data-place]') : null);
  document.addEventListener('pointerover', (e) => { const el = find(e); set(el ? el.dataset.place : null); });
  document.addEventListener('focusin', (e) => { const el = find(e); if (el) set(el.dataset.place); });
  document.addEventListener('focusout', () => set(null));
})();
"""#
}
