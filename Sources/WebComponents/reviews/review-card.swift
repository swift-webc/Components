import CSS
import Constructors
import DSL
import Foundation
import HTML
import JS

/// One review as a card: the stars, the reviewer's words, what it was about
/// (tags), who and when, and the source's mark.
///
/// - `.compact`: for a row (`SnapRail`): the text cut at a few lines.
/// - `.standard`: for a grid: more lines before the cut.
/// - `.featured`: a story: a pull quote large (a line from the review,
///   verbatim), the whole text under it, and a route onwards ("Ook
///   uitvallen aan de lijn? Meer over reactiviteit").
///
/// A card never changes size. "Lees meer" appears only where the text is cut
/// (measured, so it holds at every width) and opens the reader: one modal
/// `<dialog>` per page (a sheet on narrow screens) with the whole review,
/// walking the visible cards of the same set (previous, next, arrow keys,
/// swipe). Closing leaves the page where it was, with the row brought to the
/// last review read and focus on it. Filterable by `FilterChips` through
/// `filterValues`.
///
/// A `translation` (Google's, say) waits in the card as an inert
/// `<template>`; the reader offers it beside the original as a language
/// switch (Nederlands | English). The choice holds for the visit; a visitor
/// whose browser asks for no Dutch starts in the translation. Every text
/// carries its `lang`, so a screen reader speaks it in the right voice.
///
/// The owner's `reply` follows the author: two lines on the card (the reader
/// has it whole), so "Lees meer" also appears where the reply is cut.
public struct ReviewCard: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-review"
    /// The reader's `<dialog>`, one per page, made by the script.
    public static let reader = "wc-review-reader"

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

    /// The review in another language, shown in the reader on request.
    public struct Translation: Sendable, Hashable {
        public let text: String
        /// BCP 47: "en".
        public let language: String
        /// The switch's label, in that language: "English".
        public let label: String
        /// Under the text: "Automatically translated by Google".
        public let note: String?

        public init(
            text: String,
            language: String,
            label: String,
            note: String? = nil
        ) {
            self.text = text
            self.language = language
            self.label = label
            self.note = note
        }
    }

    /// The owner's answer under the review.
    public struct Reply: Sendable, Hashable {
        public let text: String
        /// Who answered: "Hondenmeesters".
        public let by: String
        /// Shown as given: "15 december 2026".
        public let date: String?
        /// ISO date for `<time datetime>`.
        public let datetime: String?

        public init(
            text: String,
            by: String,
            date: String? = nil,
            datetime: String? = nil
        ) {
            self.text = text
            self.by = by
            self.date = date
            self.datetime = datetime
        }
    }

    public struct Copy: Sendable, Hashable {
        /// The page's language (BCP 47), the text's unless the card says.
        public var language: String
        /// That language by its own name, for the switch: "Nederlands".
        public var languageName: String
        /// The switch's name: "Taal".
        public var languageSwitch: String
        public var more: String
        /// Before the replier: "Reactie van".
        public var reply: String
        /// The reader's name before the author: "Beoordeling van".
        public var reader: String
        public var close: String
        public var previous: String
        public var next: String
        /// "3 van 12", "4 van 5 sterren".
        public var outOf: String
        public var stars: String

        public init(
            language: String,
            languageName: String,
            languageSwitch: String,
            more: String,
            reply: String,
            reader: String,
            close: String,
            previous: String,
            next: String,
            outOf: String,
            stars: String
        ) {
            self.language = language
            self.languageName = languageName
            self.languageSwitch = languageSwitch
            self.more = more
            self.reply = reply
            self.reader = reader
            self.close = close
            self.previous = previous
            self.next = next
            self.outOf = outOf
            self.stars = stars
        }

        public static let dutch = Copy(language: "nl", languageName: "Nederlands", languageSwitch: "Taal", more: "Lees meer", reply: "Reactie van", reader: "Beoordeling van", close: "Sluiten", previous: "Vorige", next: "Volgende", outOf: "van", stars: "sterren")
        public static let english = Copy(language: "en", languageName: "English", languageSwitch: "Language", more: "Read more", reply: "Response from", reader: "Review by", close: "Close", previous: "Previous", next: "Next", outOf: "of", stars: "stars")
    }

    public let text: String
    /// The text's language (BCP 47); nil: `copy.language`.
    public let language: String?
    public let translation: Translation?
    public let reply: Reply?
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
        language: String? = nil,
        translation: Translation? = nil,
        reply: Reply? = nil,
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
        self.language = language
        self.translation = translation.flatMap { $0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : $0 }
        self.reply = reply.flatMap { $0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : $0 }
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
        Self.paragraphs(text)
    }

    static func paragraphs(
        _ text: String
    ) -> [String] {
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
            HTML.el(.blockquote, cut ? ["class": e("quote"), "lang": language ?? copy.language, "data-review-cut": ""] : ["class": e("quote"), "lang": language ?? copy.language]) {
                for paragraph in paragraphs {
                    HTML.p { HTML.text(paragraph) }
                }
            }
            if cut, let translation {
                HTML.el(.template, translationAttributes(translation)) {
                    for paragraph in Self.paragraphs(translation.text) {
                        HTML.p { HTML.text(paragraph) }
                    }
                }
            }
            if cut {
                HTML.button(HTML.attrs(["type": "button", "class": e("more"), "aria-haspopup": "dialog", "data-reader": copy.reader, "data-language-switch": copy.languageSwitch, "data-close": copy.close, "data-previous": copy.previous, "data-next": copy.next, "data-out-of": copy.outOf], .bool("hidden", true))) {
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
            if let reply {
                HTML.div(["class": e("reply"), "lang": copy.language]) {
                    HTML.p(["class": e("reply-by")]) {
                        HTML.text("\(copy.reply) \(reply.by)")
                        if let date = reply.date {
                            HTML.text(" · ")
                            if let datetime = reply.datetime {
                                HTML.el(.time, ["datetime": datetime]) { HTML.text(date) }
                            } else {
                                HTML.text(date)
                            }
                        }
                    }
                    HTML.div(["class": e("reply-text")]) {
                        for paragraph in Self.paragraphs(reply.text) {
                            HTML.p { HTML.text(paragraph) }
                        }
                    }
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
        let reader = "." + Self.reader
        func r(_ name: String) -> String { reader + "__" + name }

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
                // in the reader: the whole text, no frame of its own
                themedRule(root + "--reader", "height: auto; padding: 0; border: 0; box-shadow: none; background: none"),
                themedRule(root + "--reader " + e("quote"), "max-height: none; overflow: visible; font-size: 1.05rem; line-height: 1.65; -webkit-mask-image: none; mask-image: none"),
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
                // the owner's answer: under the author, set off by a rule
                themedRule(e("reply"), "display: grid; gap: 4px; margin: 0; padding: 2px 0 2px 12px; border-left: 2px solid \(token(.accent)); font-size: .9rem; line-height: 1.5"),
                themedRule(e("reply-by"), "margin: 0; color: \(token(.muted)); font-size: .82rem; font-weight: \(strong)"),
                themedRule(e("reply-text") + " p", "margin: 0 0 .5em"),
                themedRule(e("reply-text") + " p:last-child", "margin-bottom: 0"),
                themedRule("\(root)--compact \(e("reply-text")), \(root)--standard \(e("reply-text"))", "max-height: calc(2 * 1.5em); overflow: hidden"),
                themedRule(e("reply-text") + "[data-overflow]", "-webkit-mask-image: linear-gradient(to bottom, black 40%, transparent); mask-image: linear-gradient(to bottom, black 40%, transparent)"),
                themedRule(root + "--reader " + e("reply-text"), "max-height: none; overflow: visible; -webkit-mask-image: none; mask-image: none"),
                themedRule(root + "--reader " + e("reply"), "margin-top: 6px"),
                themedRule(e("route"), "margin: 0; padding-top: 14px; border-top: 1px solid \(token(.edge)); color: \(token(.muted)); font-size: .95rem"),
                themedRule(e("route-link"), "color: \(token(.accent)); font-weight: \(strong); text-decoration: none; transition: color \(fast) ease"),
                themedRule(e("route-link") + ":hover", "text-decoration: underline; text-underline-offset: 3px"),
                themedRule(e("route-link") + ":focus-visible", "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 2px; border-radius: 4px"),
                // the reader: the only thing that scrolls while it is open
                themedRule("html:has(\(reader)[open])", "overflow: hidden; scrollbar-gutter: stable"),
                themedRule(reader, "box-sizing: border-box; width: min(40rem, calc(100vw - 32px)); max-width: none; max-height: min(86dvh, 820px); margin: auto; padding: 0; border: 0; border-radius: \(token(.radius)); background: \(token(.ground)); color: \(token(.ink)); box-shadow: \(themeValue(.shadow(.high))); overflow: hidden; overscroll-behavior: contain"),
                themedRule(reader + "[open]", "display: grid; grid-template-rows: auto minmax(0, 1fr) auto; animation: wc-review-reader-in \(themeValue(.duration(.normal))) ease-out"),
                themedRule(reader + "::backdrop", "background: rgb(0 0 0 / .45)"),
                themedRule(r("bar"), "display: flex; align-items: center; justify-content: space-between; gap: 12px; padding: 10px 10px 10px \(token(.padding)); border-bottom: 1px solid \(token(.edge))"),
                themedRule(r("title"), "flex: 1 1 auto; min-width: 0; margin: 0; overflow: hidden; font-size: .9rem; font-weight: \(strong); color: \(token(.muted)); white-space: nowrap; text-overflow: ellipsis"),
                themedRule(r("body"), "overflow-y: auto; overscroll-behavior: contain; padding: \(token(.padding)); outline: 0"),
                themedRule(r("nav"), "display: flex; align-items: center; justify-content: space-between; gap: 12px; padding: 10px; padding-bottom: max(10px, env(safe-area-inset-bottom)); border-top: 1px solid \(token(.edge))"),
                themedRule(r("count"), "color: \(token(.muted)); font-size: .9rem; font-variant-numeric: tabular-nums"),
                themedRule(r("button"), "display: inline-flex; align-items: center; gap: 6px; min-height: 44px; min-width: 44px; justify-content: center; padding: 0 14px; border: 1px solid \(token(.edge)); border-radius: \(themeValue(.radius(.pill))); background: \(token(.ground)); color: \(token(.ink)); font: inherit; font-size: .92rem; font-weight: \(strong); cursor: pointer"),
                themedRule(r("button") + ":disabled", "opacity: .4; cursor: default"),
                themedRule(r("button") + ":focus-visible", "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 2px"),
                themedRule(r("languages"), "display: inline-flex; flex: 0 0 auto; margin-left: auto; padding: 3px; border-radius: \(themeValue(.radius(.pill))); background: \(token(.tag_ground))"),
                themedRule(r("languages") + "[hidden]", "display: none"),
                themedRule(r("language"), "min-height: 36px; padding: 0 12px; border: 0; border-radius: \(themeValue(.radius(.pill))); background: none; color: \(token(.muted)); font: inherit; font-size: .85rem; font-weight: \(strong); cursor: pointer"),
                themedRule(r("language") + "[aria-pressed=\"true\"]", "background: \(token(.ground)); color: \(token(.ink)); box-shadow: \(themeValue(.shadow(.low)))"),
                themedRule(r("language") + ":focus-visible", "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 2px"),
                themedRule(r("note"), "margin: 4px 0 0; color: \(token(.muted)); font-size: .82rem; font-style: italic"),
                themedRule(r("close"), "padding: 0; border-color: transparent; font-size: 1.3rem; line-height: 1"),
                themedRule(r("nav") + "[hidden]", "display: none"),
            ],
            media: [
                // narrow: a sheet from the bottom, the buttons under the thumb
                CSS.media(
                    "(max-width: 600px)",
                    themedRule(reader, "width: 100%; max-height: 92dvh; margin: auto 0 0; border-radius: \(token(.radius)) \(token(.radius)) 0 0"),
                    themedRule(reader + "[open]", "animation-name: wc-review-reader-up")
                ),
                CSS.media("(prefers-reduced-motion: reduce)", themedRule(reader + "[open]", "animation: none")),
            ],
            keyframes: [
                CSS.keyframes("wc-review-reader-in") {
                    CSS.from { CSS.decl("opacity", "0"); CSS.decl("transform", "translateY(8px)") }
                    CSS.to { CSS.decl("opacity", "1"); CSS.decl("transform", "none") }
                },
                CSS.keyframes("wc-review-reader-up") {
                    CSS.from { CSS.decl("transform", "translateY(100%)") }
                    CSS.to { CSS.decl("transform", "none") }
                },
            ]
        )
    }

    /// The translation's `<template>`: its language, the switch's two labels
    /// and the note.
    func translationAttributes(
        _ translation: Translation
    ) -> HTMLAttribute {
        let own = language ?? copy.language
        var attributes: HTMLAttribute = [
            "class": Self.element("translation"),
            "lang": translation.language,
            "data-label": translation.label,
            "data-original-label": own == copy.language ? copy.languageName : own.uppercased(),
        ]
        if let note = translation.note {
            attributes.merge(["data-note": note])
        }
        return attributes
    }

    public static var script: JSScript {
        JSSource(source).as_inline_script()
    }

    /// "Lees meer" where the text is cut (measured on load, on resize and
    /// when a filter shows a card) and the reader it opens.
    ///
    /// The reader is one modal `<dialog>`, made on first use from the
    /// button's copy. It shows a copy of the card, whole; the set it walks is
    /// the visible cut cards under the nearest ancestor holding more than one
    /// (not past a `section`).
    /// Closing brings the row to the last card read (nearest, so the page
    /// does not move) and puts focus on it.
    static let source = #"""
(() => {
  if (window.__wcReviewCut) { window.__wcReviewCut(); return; }
  // "Lees meer" where the text or the reply is cut
  const over = (element) => !!element && element.scrollHeight > element.clientHeight + 2;
  const measure = () => {
    document.querySelectorAll('[data-review-cut]').forEach((quote) => {
      const card = quote.closest('.wc-review');
      const more = card && card.querySelector('.wc-review__more');
      if (!more) return;
      if (quote.getClientRects().length === 0) return;
      const text = over(quote);
      quote.toggleAttribute('data-overflow', text);
      const reply = card.querySelector('.wc-review__reply-text');
      const answer = over(reply);
      if (reply) reply.toggleAttribute('data-overflow', answer);
      more.hidden = !(text || answer);
    });
  };
  window.__wcReviewCut = measure;

  let reader = null;
  let set = [];
  let at = 0;
  const visible = (card) => !card.closest('[hidden]');
  const setOf = (card) => {
    let scope = card.parentElement;
    // up to the first holder of more than one card, not past a section
    while (scope && scope.querySelectorAll('.wc-review').length < 2 && !scope.matches('section, main, body')) scope = scope.parentElement;
    return Array.from((scope || document.body).querySelectorAll('.wc-review')).filter((other) => other.querySelector('[data-review-cut]') && visible(other));
  };
  const button = (name, text, label) => {
    const b = document.createElement('button');
    b.setAttribute('type', 'button');
    b.className = 'wc-review-reader__button wc-review-reader__' + name;
    b.textContent = text;
    if (label) b.setAttribute('aria-label', label);
    return b;
  };
  const make = (copy) => {
    const dialog = document.createElement('dialog');
    dialog.className = 'wc-review-reader';
    const bar = document.createElement('div');
    bar.className = 'wc-review-reader__bar';
    const title = document.createElement('p');
    title.className = 'wc-review-reader__title';
    const close = button('close', '×', copy.close);
    const languages = document.createElement('div');
    languages.className = 'wc-review-reader__languages';
    languages.setAttribute('role', 'group');
    languages.setAttribute('aria-label', copy.languageSwitch);
    languages.hidden = true;
    ['original', 'translated'].forEach((which) => {
      const b = document.createElement('button');
      b.setAttribute('type', 'button');
      b.className = 'wc-review-reader__language wc-review-reader__language--' + which;
      b.addEventListener('click', () => {
        if (!version) return;
        store(b.getAttribute('lang'));
        version.use(which === 'translated');
      });
      languages.appendChild(b);
    });
    bar.append(title, languages, close);
    const body = document.createElement('div');
    body.className = 'wc-review-reader__body';
    body.setAttribute('tabindex', '-1');
    const nav = document.createElement('div');
    nav.className = 'wc-review-reader__nav';
    const count = document.createElement('span');
    count.className = 'wc-review-reader__count';
    count.setAttribute('aria-live', 'polite');
    const previous = button('previous', '← ' + copy.previous);
    const next = button('next', copy.next + ' →');
    nav.append(previous, count, next);
    dialog.append(bar, body, nav);
    close.addEventListener('click', () => dialog.close());
    previous.addEventListener('click', () => show(at - 1));
    next.addEventListener('click', () => show(at + 1));
    // a click on the backdrop lands on the dialog itself
    dialog.addEventListener('click', (e) => { if (e.target === dialog) dialog.close(); });
    dialog.addEventListener('keydown', (e) => {
      if (e.key === 'ArrowLeft') { e.preventDefault(); show(at - 1); }
      if (e.key === 'ArrowRight') { e.preventDefault(); show(at + 1); }
    });
    let start = null;
    body.addEventListener('touchstart', (e) => { const t = e.touches && e.touches[0]; start = t ? { x: t.clientX, y: t.clientY } : null; }, { passive: true });
    body.addEventListener('touchend', (e) => {
      const t = e.changedTouches && e.changedTouches[0];
      if (!start || !t) return;
      const dx = t.clientX - start.x, dy = t.clientY - start.y;
      start = null;
      if (Math.abs(dx) > 60 && Math.abs(dx) > 2 * Math.abs(dy)) show(at + (dx < 0 ? 1 : -1));
    });
    dialog.addEventListener('close', () => {
      const card = set[at];
      if (!card) return;
      card.scrollIntoView({ block: 'nearest', inline: 'nearest' });
      const more = card.querySelector('.wc-review__more');
      if (more && !more.hidden) { more.focus({ preventScroll: true }); return; }
      if (!card.hasAttribute('tabindex')) card.setAttribute('tabindex', '-1');
      card.focus({ preventScroll: true });
    });
    dialog.copy = copy;
    document.body.appendChild(dialog);
    return dialog;
  };
  // the reading language: chosen once, kept for the visit
  const LANGUAGE = 'wc-review-language';
  const stored = () => { try { return sessionStorage.getItem(LANGUAGE); } catch (_) { return null; } };
  const store = (lang) => { try { sessionStorage.setItem(LANGUAGE, lang); } catch (_) {} };
  const base = (lang) => String(lang || '').toLowerCase().split('-')[0];
  const speaks = (lang) => {
    const asked = navigator.languages && navigator.languages.length ? Array.from(navigator.languages) : [navigator.language || ''];
    return asked.some((l) => base(l) === base(lang));
  };
  let version = null;
  // the card's translation beside its text, and the switch between them
  const versions = (card, whole) => {
    const switcher = reader.querySelector('.wc-review-reader__languages');
    const template = card.querySelector('.wc-review__translation');
    whole.querySelectorAll('.wc-review__translation').forEach((t) => t.remove());
    const quote = whole.querySelector('.wc-review__quote');
    version = null;
    switcher.hidden = !template || !quote;
    if (switcher.hidden) return;
    const own = quote.getAttribute('lang') || '';
    const other = template.getAttribute('lang') || '';
    const translated = document.createElement('blockquote');
    translated.className = quote.className;
    translated.setAttribute('lang', other);
    Array.from((template.content || template).childNodes).forEach((node) => translated.appendChild(node.cloneNode(true)));
    let note = null;
    if (template.dataset.note) {
      note = document.createElement('p');
      note.className = 'wc-review-reader__note';
      note.setAttribute('lang', other);
      note.textContent = template.dataset.note;
    }
    const [original, translation] = switcher.querySelectorAll('.wc-review-reader__language');
    original.textContent = template.dataset.originalLabel || own;
    original.setAttribute('lang', own);
    translation.textContent = template.dataset.label || other;
    translation.setAttribute('lang', other);
    const swap = (out, into) => { if (out.parentNode) { out.parentNode.insertBefore(into, out); out.remove(); } };
    version = {
      use(on) {
        swap(on ? quote : translated, on ? translated : quote);
        if (note) { if (on) translated.parentNode.insertBefore(note, translated.nextElementSibling); else note.remove(); }
        original.setAttribute('aria-pressed', String(!on));
        translation.setAttribute('aria-pressed', String(on));
      },
    };
    const wanted = stored();
    version.use(wanted ? base(wanted) === base(other) && base(wanted) !== base(own) : !speaks(own));
  };
  const show = (index) => {
    if (index < 0 || index >= set.length) return;
    at = index;
    const card = set[at];
    const copy = reader.copy;
    const whole = card.cloneNode(true);
    whole.classList.add('wc-review--reader');
    whole.removeAttribute('data-filter-values');
    whole.removeAttribute('hidden');
    whole.removeAttribute('tabindex');
    whole.querySelectorAll('.wc-review__more').forEach((more) => more.remove());
    whole.querySelectorAll('[data-review-cut]').forEach((quote) => { quote.removeAttribute('data-review-cut'); quote.removeAttribute('data-overflow'); });
    whole.querySelectorAll('.wc-review__reply-text').forEach((reply) => reply.removeAttribute('data-overflow'));
    versions(card, whole);
    const body = reader.querySelector('.wc-review-reader__body');
    body.replaceChildren(whole);
    body.scrollTop = 0;
    const author = card.querySelector('.wc-review__author');
    const name = (copy.reader + ' ' + (author ? author.textContent : '')).trim();
    reader.querySelector('.wc-review-reader__title').textContent = name;
    reader.setAttribute('aria-label', name);
    reader.querySelector('.wc-review-reader__nav').hidden = set.length < 2;
    reader.querySelector('.wc-review-reader__count').textContent = (at + 1) + ' ' + copy.outOf + ' ' + set.length;
    reader.querySelector('.wc-review-reader__previous').disabled = at === 0;
    reader.querySelector('.wc-review-reader__next').disabled = at === set.length - 1;
  };
  document.addEventListener('click', (e) => {
    const more = e.target instanceof Element ? e.target.closest('.wc-review__more') : null;
    if (!more) return;
    const card = more.closest('.wc-review');
    if (!reader) {
      const d = more.dataset;
      reader = make({ reader: d.reader || '', languageSwitch: d.languageSwitch || '', close: d.close || '×', previous: d.previous || '←', next: d.next || '→', outOf: d.outOf || '/' });
    }
    set = setOf(card);
    if (!set.includes(card)) set = [card];
    show(set.indexOf(card));
    if (!reader.open) reader.showModal();
    reader.querySelector('.wc-review-reader__body').focus({ preventScroll: true });
  });
  let timer = 0;
  addEventListener('resize', () => { clearTimeout(timer); timer = setTimeout(measure, 120); });
  document.addEventListener('wc-filter', () => requestAnimationFrame(measure));
  if (document.fonts && document.fonts.ready) document.fonts.ready.then(measure);
  measure();
})();
"""#
}
