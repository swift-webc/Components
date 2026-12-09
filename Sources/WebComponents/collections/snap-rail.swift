import CSS
import Constructors
import DSL
import HTML
import JS

/// A row of cards that scrolls sideways and always comes to rest on a card:
/// the review strip's behaviour (`review-scroll-hints.js` on
/// hondenmeesters.nl), made generic.
///
/// - **Snaps** to each card's start; the arrows page to the first card
///   that isn't fully in view (and back), and the last step lands flush on
///   the end, so a card never stops half cut.
/// - **Arrows** show only where there is more to scroll; a hidden arrow is
///   disabled, so it leaves the tab order. On touch screens there are none:
///   the row is swiped.
/// - **Positions are measured** from the cards, so cards of any width work;
///   cards hidden by a filter (`FilterChips`) drop out of the row.
/// - **Edges fade** where the row continues.
/// - **A hint**, once per visit, on touch or narrow screens: when the row
///   first comes into view and can scroll, the cards nudge sideways and a
///   short line says so. Not with reduced motion (the line still shows).
/// - The arrow keys page the focused row.
///
/// Colours, radius, shadow and timing come from the theme; the card width,
/// gap and inset are its own tokens.
public struct SnapRail: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-rail"

    public enum Token: String, CaseIterable, Sendable {
        /// A card's width.
        case item
        case gap
        /// Space before the first card and after the last (and the snap inset).
        case inset
        /// How far the edges fade.
        case fade
        case arrow_ground = "arrow-ground"
        case arrow_ink = "arrow-ink"
        case arrow_edge = "arrow-edge"
        case arrow_lift = "arrow-lift"
        case hint
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .item: return .literal("min(340px, 84%)")
        case .gap: return .role(.space(.m))
        case .inset: return .literal("0px")
        case .fade: return .literal("40px")
        case .arrow_ground: return .role(.color(.surface_raised))
        case .arrow_ink: return .role(.color(.text))
        case .arrow_edge: return .role(.color(.border_subtle))
        case .arrow_lift: return .role(.shadow(.medium))
        case .hint: return .role(.color(.text_muted))
        }
    }

    public struct Copy: Sendable, Hashable {
        public var previous: String
        public var next: String
        /// The hint's line: "Veeg voor meer".
        public var hint: String

        public init(
            previous: String,
            next: String,
            hint: String
        ) {
            self.previous = previous
            self.next = next
            self.hint = hint
        }

        public static let dutch = Copy(previous: "Vorige", next: "Volgende", hint: "Veeg voor meer")
        public static let english = Copy(previous: "Previous", next: "Next", hint: "Swipe for more")
    }

    /// The row's name for assistive technology: "Beoordelingen".
    public let label: String
    /// The hint shows once per visit per key (sessionStorage); nil: no hint.
    public let hintKey: String?
    public let copy: Copy
    public let items: @Sendable () -> HTMLFragment

    public init(
        label: String,
        hintKey: String? = "wc-rail-hint",
        copy: Copy = .dutch,
        items: @escaping @Sendable () -> HTMLFragment
    ) {
        self.label = label
        self.hintKey = hintKey
        self.copy = copy
        self.items = items
    }

    /// `wc-rail__track`.
    public static func element(
        _ name: String
    ) -> String {
        block + "__" + name
    }

    public var nodes: ReusableComponentNodes {
        .body([node()], stylesheets: [Self.css()], scripts: [Self.script])
    }

    public func node() -> any HTMLNode {
        let e = Self.element
        var attributes: HTMLAttribute = ["class": Self.block, "role": "region", "aria-label": label, "data-rail": ""]
        if let hintKey {
            attributes.merge(["data-hint-key": hintKey])
        }
        let cards = items()
        return HTML.el(.section, attributes) {
            HTML.div(["class": e("track"), "tabindex": "0"]) {
                for card in cards {
                    HTML.div(["class": e("item")]) { card }
                }
            }
            HTML.button(HTML.attrs(["type": "button", "class": "\(e("arrow")) \(e("arrow"))--prev", "aria-label": copy.previous], .bool("disabled", true))) {
                HTML.raw(Self.chevron(left: true))
            }
            HTML.button(HTML.attrs(["type": "button", "class": "\(e("arrow")) \(e("arrow"))--next", "aria-label": copy.next], .bool("disabled", true))) {
                HTML.raw(Self.chevron(left: false))
            }
            if hintKey != nil {
                HTML.p(["class": e("hint"), "aria-hidden": "true"]) {
                    HTML.text(copy.hint)
                    HTML.raw(Self.chevron(left: false))
                }
            }
        }
    }

    static func chevron(
        left: Bool
    ) -> String {
        let d = left ? "M15 6l-6 6 6 6" : "M9 6l6 6-6 6"
        return #"<svg width="18" height="18" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="\#(d)" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/></svg>"#
    }

    public static func css() -> CSSStyleSheet {
        func e(_ name: String) -> String { "." + element(name) }
        let root = "." + block
        let normal = themeValue(.duration(.normal))
        let fast = themeValue(.duration(.fast))
        let ease = themeValue(.easing)
        let fade = token(.fade)
        // a mask only reads alpha: the gradient's colour is no theme colour
        let maskEnd = "linear-gradient(to right, black calc(100% - \(fade)), transparent)"
        let maskStart = "linear-gradient(to left, black calc(100% - \(fade)), transparent)"
        let maskBoth = "linear-gradient(to right, transparent, black \(fade), black calc(100% - \(fade)), transparent)"

        return CSSStyleSheet(
            rules: [
                themedRule(root, "position: relative; min-width: 0"),
                themedRule(e("track"), "display: grid; grid-auto-flow: column; grid-auto-columns: \(token(.item)); gap: \(token(.gap)); overflow-x: auto; overscroll-behavior-x: contain; scroll-snap-type: x mandatory; scroll-padding-inline: \(token(.inset)); padding: 6px \(token(.inset)) 22px; scrollbar-width: none; scroll-behavior: smooth"),
                themedRule(e("track") + "::-webkit-scrollbar", "display: none"),
                themedRule(e("track") + ":focus-visible", "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 2px; border-radius: \(themeValue(.radius(.m)))"),
                themedRule(e("item"), "display: grid; min-width: 0; scroll-snap-align: start"),
                // a card hidden by a filter takes its slot along
                themedRule(e("item") + ":has(> [hidden])", "display: none"),
                themedRule(root + "[data-more-end]:not([data-more-start]) " + e("track"), "-webkit-mask-image: \(maskEnd); mask-image: \(maskEnd)"),
                themedRule(root + "[data-more-start]:not([data-more-end]) " + e("track"), "-webkit-mask-image: \(maskStart); mask-image: \(maskStart)"),
                themedRule(root + "[data-more-start][data-more-end] " + e("track"), "-webkit-mask-image: \(maskBoth); mask-image: \(maskBoth)"),
                themedRule(e("arrow"), "position: absolute; top: calc(50% - 8px); z-index: 1; display: inline-grid; place-items: center; width: 44px; height: 44px; padding: 0; translate: 0 -50%; border: 1px solid \(token(.arrow_edge)); border-radius: 50%; background: \(token(.arrow_ground)); color: \(token(.arrow_ink)); box-shadow: \(token(.arrow_lift)); cursor: pointer; transition: opacity \(fast) ease, visibility 0s linear \(fast)"),
                themedRule(e("arrow") + "--prev", "left: 4px"),
                themedRule(e("arrow") + "--next", "right: 4px"),
                themedRule(e("arrow") + ":disabled", "opacity: 0; visibility: hidden; pointer-events: none"),
                themedRule(e("arrow") + ":not(:disabled)", "transition-delay: 0s"),
                themedRule(e("arrow") + ":focus-visible", "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 2px"),
                themedRule(e("hint"), "display: none; align-items: center; gap: 4px; margin: -10px 0 0; color: \(token(.hint)); font-size: .85rem; opacity: 0; transition: opacity \(normal) ease"),
                themedRule(root + "[data-hint] " + e("hint"), "opacity: 1"),
                themedRule(root + "[data-hint] " + e("item"), "animation: wc-rail-nudge 1.1s \(ease) 1"),
            ],
            media: [
                CSS.media(
                    "(hover: none), (max-width: 767px)",
                    themedRule(e("arrow"), "display: none"),
                    themedRule(e("hint"), "display: flex")
                ),
                CSS.media(
                    "(prefers-reduced-motion: reduce)",
                    themedRule(e("track"), "scroll-behavior: auto"),
                    themedRule(root + "[data-hint] " + e("item"), "animation: none")
                ),
            ],
            keyframes: [
                CSS.keyframes("wc-rail-nudge") {
                    CSS.from { CSS.decl("translate", "0 0") }
                    CSS.step("35%") { CSS.decl("translate", "-28px 0") }
                    CSS.to { CSS.decl("translate", "0 0") }
                },
            ]
        )
    }

    public static var script: JSScript {
        JSSource(source).as_inline_script()
    }

    static let source = #"""
(() => {
  const still = matchMedia('(prefers-reduced-motion: reduce)');
  const small = matchMedia('(hover: none), (max-width: 767px)');
  document.querySelectorAll('[data-rail]').forEach((rail) => {
    if (rail.__wcRail) return;
    rail.__wcRail = true;
    const track = rail.querySelector('.wc-rail__track');
    const prev = rail.querySelector('.wc-rail__arrow--prev');
    const next = rail.querySelector('.wc-rail__arrow--next');
    if (!track) return;

    const max = () => Math.max(0, track.scrollWidth - track.clientWidth);
    const inset = () => parseFloat(getComputedStyle(track).scrollPaddingInlineStart) || 0;
    // each shown card's start and end, in scrollLeft terms (the card at the inset)
    const cards = () => {
      const base = track.getBoundingClientRect().left - track.scrollLeft + inset();
      return [...track.children]
        .filter((item) => item.getClientRects().length > 0)
        .map((item) => {
          const r = item.getBoundingClientRect();
          return { start: r.left - base, end: r.right - base };
        });
    };
    const state = () => {
      const m = max();
      const x = track.scrollLeft;
      const more = { start: m > 0 && x > 2, end: m > 0 && x < m - 2 };
      if (prev) prev.disabled = !more.start;
      if (next) next.disabled = !more.end;
      rail.toggleAttribute('data-more-start', more.start);
      rail.toggleAttribute('data-more-end', more.end);
    };
    // forward: the first card not fully in view comes to the start; back: a view's width back, on a card
    const go = (direction) => {
      const m = max();
      const x = track.scrollLeft;
      const view = track.clientWidth - 2 * inset();
      const all = cards();
      let target;
      if (direction > 0) {
        const cut = all.find((c) => c.end > x + view + 1);
        target = cut ? cut.start : m;
        if (target <= x + 1) target = (all.find((c) => c.start > x + 1) || { start: m }).start;
      } else {
        const back = all.filter((c) => c.start < x - 1 && c.start >= x - view - 1);
        target = back.length ? back[0].start : (all.filter((c) => c.start < x - 1).pop() || { start: 0 }).start;
      }
      track.scrollTo({ left: Math.max(0, Math.min(m, target)) });
    };

    if (prev) prev.addEventListener('click', () => go(-1));
    if (next) next.addEventListener('click', () => go(1));
    track.addEventListener('keydown', (e) => {
      if (e.target !== track) return;
      if (e.key === 'ArrowRight') { e.preventDefault(); go(1); }
      if (e.key === 'ArrowLeft') { e.preventDefault(); go(-1); }
    });
    let ticking = false;
    track.addEventListener('scroll', () => {
      if (ticking) return;
      ticking = true;
      requestAnimationFrame(() => { ticking = false; state(); });
    }, { passive: true });
    addEventListener('resize', state);
    new MutationObserver(state).observe(track, { subtree: true, childList: true, attributes: true, attributeFilter: ['hidden'] });
    state();

    // the hint: once per visit, on touch or narrow screens, when the row first shows and can scroll
    const key = rail.dataset.hintKey;
    if (!key || !('IntersectionObserver' in window)) return;
    const watch = new IntersectionObserver((entries) => {
      if (!entries.some((entry) => entry.isIntersecting)) return;
      watch.disconnect();
      let seen = false;
      try { seen = sessionStorage.getItem(key) === '1'; sessionStorage.setItem(key, '1'); } catch (_) {}
      if (seen || !small.matches || max() <= 0 || track.scrollLeft > 2) return;
      rail.setAttribute('data-hint', '');
      const done = () => rail.removeAttribute('data-hint');
      track.addEventListener('pointerdown', done, { once: true });
      track.addEventListener('scroll', () => { if (track.scrollLeft > 8) done(); }, { passive: true });
      setTimeout(done, still.matches ? 5000 : 3500);
    }, { threshold: 0.6 });
    watch.observe(rail);
  });
})();
"""#
}
