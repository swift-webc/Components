import CSS
import Constructors
import DSL
import Foundation
import HTML
import JS

/// One review as a card: the stars, the reviewer's words, what it was about
/// (tags), who and when, and the source's mark.
///
/// - `.compact`: for a row (`SnapRail`): the text cut at a few lines, "Lees
///   meer" opens it in place.
/// - `.standard`: for a grid: more lines before the cut.
/// - `.featured`: a story: a pull quote large (a line from the review,
///   verbatim), the whole text under it, and a route onwards ("Ook
///   uitvallen aan de lijn? Meer over reactiviteit").
///
/// "Lees meer" appears only where the text is cut (measured, so it holds at
/// every width). Filterable by `FilterChips` through `filterValues`.
public struct ReviewCard: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-review"

    public enum Token: String, CaseIterable, Sendable {
        case ground
        case ink
        case muted
        case edge
        case lift
        case radius
        case padding
        case star
        case star_empty = "star-empty"
        case tag_ground = "tag-ground"
        case tag_ink = "tag-ink"
        case accent
        case avatar_ground = "avatar-ground"
        case avatar_ink = "avatar-ink"
        /// Lines before the cut, compact and standard.
        case lines
        case lines_standard = "lines-standard"
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .ground: return .role(.color(.surface_raised))
        case .ink: return .role(.color(.text))
        case .muted: return .role(.color(.text_muted))
        case .edge: return .role(.color(.border_subtle))
        case .lift: return .role(.shadow(.low))
        case .radius: return .role(.radius(.l))
        case .padding: return .literal("clamp(18px, 2.4vw, 26px)")
        // the reviews' gold, as RatingPill draws it
        case .star: return .literal("#fbbc05")
        case .star_empty: return .role(.color(.border))
        case .tag_ground: return .role(.color(.surface_soft))
        case .tag_ink: return .role(.color(.text))
        case .accent: return .role(.color(.brand))
        case .avatar_ground: return .role(.color(.brand_soft))
        case .avatar_ink: return .role(.color(.brand))
        case .lines: return .literal("5")
        case .lines_standard: return .literal("8")
        }
    }

    public enum Variant: String, Sendable, CaseIterable {
        case compact
        case standard
        case featured
    }

    public struct Route: Sendable, Hashable {
        /// Before the link: "Ook uitvallen aan de lijn?".
        public let lead: String?
        public let label: String
        public let href: String

        public init(
            lead: String? = nil,
            label: String,
            href: String
        ) {
            self.lead = lead
            self.label = label
            self.href = href
        }
    }

    public struct Copy: Sendable, Hashable {
        public var more: String
        public var less: String
        public var outOf: String
        public var stars: String

        public init(
            more: String,
            less: String,
            outOf: String,
            stars: String
        ) {
            self.more = more
            self.less = less
            self.outOf = outOf
            self.stars = stars
        }

        public static let dutch = Copy(more: "Lees meer", less: "Minder", outOf: "van", stars: "sterren")
        public static let english = Copy(more: "Read more", less: "Less", outOf: "out of", stars: "stars")
    }

    public let text: String
    public let author: String
    /// Shown as given: "17 november 2026".
    public let date: String?
    /// ISO date for `<time datetime>`.
    public let datetime: String?
    public let rating: Int?
    public let source: RatingPill.Source?
    /// What the review is about: "Reactiviteit".
    public let tags: [String]
    /// For `FilterChips`: the values this card matches; `[]` matches no
    /// chip but "Alle"; nil: not filterable (always shown).
    public let filterValues: [String]?
    /// Featured: a line from the review, shown large.
    public let pull: String?
    public let route: Route?
    public let variant: Variant
    public let copy: Copy

    public init(
        text: String,
        author: String,
        date: String? = nil,
        datetime: String? = nil,
        rating: Int? = nil,
        source: RatingPill.Source? = .google,
        tags: [String] = [],
        filterValues: [String]? = nil,
        pull: String? = nil,
        route: Route? = nil,
        variant: Variant = .standard,
        copy: Copy = .dutch
    ) {
        self.text = text
        self.author = author
        self.date = date
        self.datetime = datetime
        self.rating = rating.map { min(5, max(0, $0)) }
        self.source = source
        self.tags = tags
        self.filterValues = filterValues
        self.pull = pull
        self.route = route
        self.variant = variant
        self.copy = copy
    }

    public static func element(
        _ name: String
    ) -> String {
        block + "__" + name
    }

    /// The text's paragraphs.
    var paragraphs: [String] {
        text.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// "S" from "Sophie Hafkamp", "AB" from "A.B.".
    @_spi(Testing) public var initials: String {
        let words = author.split(whereSeparator: { $0 == " " || $0 == "." || $0 == "&" }).filter { !$0.isEmpty }
        let letters = words.prefix(2).compactMap(\.first).map { String($0).uppercased() }
        return letters.isEmpty ? "?" : letters.joined()
    }

    public var nodes: ReusableComponentNodes {
        .body([node()], stylesheets: [Self.css()], scripts: [Self.script])
    }

    public func node() -> any HTMLNode {
        let e = Self.element
        var attributes = HTMLAttribute.class([Self.block, "\(Self.block)--\(variant.rawValue)"])
        if let filterValues {
            attributes.merge(FilterChips.item(filterValues))
        }
        let cut = variant != .featured
        return HTML.el(.article, attributes) {
            if let rating {
                HTML.p(["class": e("stars"), "role": "img", "aria-label": "\(rating) \(copy.outOf) 5 \(copy.stars)"]) {
                    for index in 0..<5 {
                        HTML.span(["class": index < rating ? e("star") : "\(e("star")) \(e("star"))--empty", "aria-hidden": "true"]) { HTML.text("★") }
                    }
                }
            }
            if variant == .featured, let pull {
                HTML.p(["class": e("pull")]) { HTML.text("“\(pull)”") }
            }
            HTML.el(.blockquote, cut ? ["class": e("quote"), "data-review-cut": ""] : ["class": e("quote")]) {
                for paragraph in paragraphs {
                    HTML.p { HTML.text(paragraph) }
                }
            }
            if cut {
                HTML.button(HTML.attrs(["type": "button", "class": e("more"), "aria-expanded": "false", "data-more": copy.more, "data-less": copy.less], .bool("hidden", true))) {
                    HTML.text(copy.more)
                }
            }
            if !tags.isEmpty {
                HTML.ul(["class": e("tags")]) {
                    for tag in tags {
                        HTML.li { HTML.text(tag) }
                    }
                }
            }
            HTML.el(.footer, ["class": e("by")]) {
                HTML.span(["class": e("avatar"), "aria-hidden": "true"]) { HTML.text(initials) }
                HTML.span(["class": e("who")]) {
                    HTML.el(.cite, ["class": e("author")]) { HTML.text(author) }
                    if date != nil || source != nil {
                        HTML.span(["class": e("meta")]) {
                            if let date {
                                if let datetime {
                                    HTML.el(.time, ["datetime": datetime]) { HTML.text(date) }
                                } else {
                                    HTML.text(date)
                                }
                            }
                            if let source {
                                HTML.text(date == nil ? source.name : " · \(source.name)")
                            }
                        }
                    }
                }
                if source == .google {
                    RatingPill.googleMark(e("mark"))
                }
            }
            if let route {
                HTML.p(["class": e("route")]) {
                    if let lead = route.lead {
                        HTML.span { HTML.text(lead + " ") }
                    }
                    HTML.a(route.href, ["class": e("route-link")]) {
                        HTML.text(route.label)
                        HTML.span(["aria-hidden": "true"]) { HTML.text(" →") }
                    }
                }
            }
        }
    }

    public static func css() -> CSSStyleSheet {
        func e(_ name: String) -> String { "." + element(name) }
        let root = "." + block
        let strong = themeValue(.weight(.strong))
        let heading = themeValue(.font(.heading))
        let fast = themeValue(.duration(.fast))

        return CSSStyleSheet(
            rules: [
                themedRule(root, "display: flex; flex-direction: column; gap: 14px; min-width: 0; height: 100%; margin: 0; padding: \(token(.padding)); border: 1px solid \(token(.edge)); border-radius: \(token(.radius)); background: \(token(.ground)); color: \(token(.ink)); box-shadow: \(token(.lift))"),
                themedRule(e("stars"), "display: flex; gap: 2px; margin: 0; font-size: 1rem; line-height: 1"),
                themedRule(e("star"), "color: \(token(.star))"),
                themedRule(e("star") + "--empty", "color: \(token(.star_empty))"),
                themedRule(e("pull"), "margin: 0; font-family: \(heading); font-weight: \(themeValue(.weight(.heading))); font-style: \(themeValue(.headingStyle)); font-size: \(themeValue(.size(.xl))); line-height: \(themeValue(.lineHeightOf(.xl))); letter-spacing: \(themeValue(.tracking(.xl))); text-wrap: balance"),
                themedRule(e("quote"), "position: relative; margin: 0; font-size: .98rem; line-height: 1.55; overflow: hidden"),
                themedRule(e("quote") + " p", "margin: 0 0 .7em"),
                themedRule(e("quote") + " p:last-child", "margin-bottom: 0"),
                themedRule(root + "--compact " + e("quote"), "max-height: calc(\(token(.lines)) * 1.55em)"),
                themedRule(root + "--standard " + e("quote"), "max-height: calc(\(token(.lines_standard)) * 1.55em)"),
                themedRule(root + "--featured " + e("quote"), "color: \(token(.muted))"),
                // cut: the last lines fade (a mask reads only alpha)
                themedRule(e("quote") + "[data-overflow]", "-webkit-mask-image: linear-gradient(to bottom, black calc(100% - 3em), transparent); mask-image: linear-gradient(to bottom, black calc(100% - 3em), transparent)"),
                themedRule(root + "[data-open] " + e("quote"), "max-height: none; -webkit-mask-image: none; mask-image: none"),
                themedRule(e("more"), "align-self: flex-start; margin: -6px 0 0; padding: 4px 0; border: 0; background: none; color: \(token(.accent)); font: inherit; font-size: .92rem; font-weight: \(strong); cursor: pointer; text-decoration: underline; text-underline-offset: 3px; text-decoration-thickness: 1px"),
                themedRule(e("more") + ":focus-visible", "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 2px; border-radius: 4px"),
                themedRule(e("tags"), "display: flex; flex-wrap: wrap; gap: 6px; margin: 0; padding: 0; list-style: none"),
                themedRule(e("tags") + " li", "padding: 4px 10px; border-radius: \(themeValue(.radius(.pill))); background: \(token(.tag_ground)); color: \(token(.tag_ink)); font-size: .8rem; font-weight: \(strong); line-height: 1.2"),
                themedRule(e("by"), "display: flex; align-items: center; gap: 12px; margin-top: auto; padding-top: 4px"),
                themedRule(e("avatar"), "flex: 0 0 auto; display: inline-grid; place-items: center; width: 38px; height: 38px; border-radius: 50%; background: \(token(.avatar_ground)); color: \(token(.avatar_ink)); font-size: .85rem; font-weight: \(strong)"),
                themedRule(e("who"), "display: grid; flex: 1 1 auto; min-width: 0; line-height: 1.3"),
                themedRule(e("author"), "overflow: hidden; font-style: normal; font-weight: \(strong); white-space: nowrap; text-overflow: ellipsis"),
                themedRule(e("meta"), "color: \(token(.muted)); font-size: .85rem"),
                themedRule(e("mark"), "flex: 0 0 auto; width: 18px; height: 18px"),
                themedRule(e("route"), "margin: 0; padding-top: 14px; border-top: 1px solid \(token(.edge)); color: \(token(.muted)); font-size: .95rem"),
                themedRule(e("route-link"), "color: \(token(.accent)); font-weight: \(strong); text-decoration: none; transition: color \(fast) ease"),
                themedRule(e("route-link") + ":hover", "text-decoration: underline; text-underline-offset: 3px"),
                themedRule(e("route-link") + ":focus-visible", "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 2px; border-radius: 4px"),
            ]
        )
    }

    public static var script: JSScript {
        JSSource(source).as_inline_script()
    }

    /// "Lees meer" where the text is cut: measured on load, on resize and
    /// when a filter shows a card.
    static let source = #"""
(() => {
  if (window.__wcReviewCut) { window.__wcReviewCut(); return; }
  const measure = () => {
    document.querySelectorAll('[data-review-cut]').forEach((quote) => {
      const card = quote.closest('.wc-review');
      const more = card && card.querySelector('.wc-review__more');
      if (!more || card.hasAttribute('data-open')) return;
      if (quote.getClientRects().length === 0) return;
      const cut = quote.scrollHeight > quote.clientHeight + 2;
      quote.toggleAttribute('data-overflow', cut);
      more.hidden = !cut;
    });
  };
  window.__wcReviewCut = measure;
  document.addEventListener('click', (e) => {
    const more = e.target instanceof Element ? e.target.closest('.wc-review__more') : null;
    if (!more) return;
    const card = more.closest('.wc-review');
    const open = !card.hasAttribute('data-open');
    card.toggleAttribute('data-open', open);
    more.setAttribute('aria-expanded', String(open));
    more.textContent = open ? more.dataset.less : more.dataset.more;
    if (!open) measure();
  });
  let timer = 0;
  addEventListener('resize', () => { clearTimeout(timer); timer = setTimeout(measure, 120); });
  document.addEventListener('wc-filter', () => requestAnimationFrame(measure));
  if (document.fonts && document.fonts.ready) document.fonts.ready.then(measure);
  measure();
})();
"""#
}
