import CSS
import Constructors
import DSL
import Foundation
import HTML
import JS

/// Posts under each other, newest first as given, with filters above them:
/// a search field, a row of chips per facet, a count. What is chosen stays
/// in the address (`?soort=press`), so a filtered view can be linked to;
/// the address' other parameters are left alone.
///
/// `DocsCompendium`'s feed and a site's news are both this.
public struct PostFeed: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-feed"

    public enum Token: String, CaseIterable, Sendable {
        case ground
        case ink
        case muted
        case edge
        case accent
        case link
        case warning
        case radius
        case measure
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .ground: return .role(.color(.surface))
        case .ink: return .role(.color(.text))
        case .muted: return .role(.color(.text_muted))
        case .edge: return .role(.color(.border_subtle))
        case .accent: return .role(.color(.link))
        case .link: return .role(.color(.link))
        case .warning: return .role(.color(.warning))
        case .radius: return .role(.radius(.m))
        case .measure: return .literal("68ch")
        }
    }

    /// One thing to filter on. Posts carry its values in `facets[key]`.
    public struct Facet: Sendable, Hashable {
        public struct Option: Sendable, Hashable {
            public let value: String
            public let label: String

            public init(
                _ value: String,
                _ label: String
            ) {
                self.value = value
                self.label = label
            }
        }

        public enum Control: Sendable, Hashable {
            case chips
            /// Only ever set by a link here (`?record=method`): the row shows
            /// then, with this button to clear it.
            case address(clear: String)
        }

        /// The query parameter and the posts' `data-<key>`: a lowercase word.
        public let key: String
        public let label: String
        public let options: [Option]
        public let control: Control

        public init(
            _ key: String,
            label: String,
            options: [Option],
            control: Control = .chips
        ) {
            self.key = key
            self.label = label
            self.options = options
            self.control = control
        }
    }

    public struct Copy: Sendable, Hashable {
        /// `{n}`: how many posts.
        public let count: String
        /// `{n}` of `{total}`, while filtered.
        public let countOf: String
        /// The search field's words; nil: no search field.
        public let search: String?
        /// Between the last two names: "A and B".
        public let and: String

        public init(
            count: String,
            countOf: String,
            search: String? = nil,
            and: String
        ) {
            self.count = count
            self.countOf = countOf
            self.search = search
            self.and = and
        }
    }

    public let posts: [FeedPost]
    public let facets: [Facet]
    public let copy: Copy
    /// The list's id, which its filters point at.
    public let id: String
    /// The card titles' heading level, 2 to 4, for a page whose posts are its
    /// outline; nil: not headings.
    public let level: Int?

    public init(
        _ posts: [FeedPost],
        facets: [Facet] = [],
        copy: Copy,
        id: String = "feed",
        level: Int? = nil
    ) {
        self.posts = posts
        self.facets = facets
        self.copy = copy
        self.id = id
        self.level = level.map { min(4, max(2, $0)) }
    }

    public static func element(
        _ name: String
    ) -> String {
        block + "__" + name
    }

    // MARK: - Markup

    public var nodes: ReusableComponentNodes {
        .body(node(), stylesheets: [Self.css()], scripts: [Self.script])
    }

    /// The filters, the posts and the count.
    public func node() -> HTMLFragment {
        [filters(), list(), count()]
    }

    /// The posts alone: a home's newest few.
    public func list(
        limit: Int? = nil
    ) -> any HTMLNode {
        HTML.ol(["class": Self.block, "id": id]) {
            for post in posts.prefix(limit ?? posts.count) {
                self.post(post)
            }
        }
    }

    public func count() -> any HTMLNode {
        HTML.p(["class": Self.element("count"), "data-feed-count": id, "aria-live": "polite"]) {
            HTML.text(copy.count.replacingOccurrences(of: "{n}", with: "\(posts.count)"))
        }
    }

    public func filters() -> any HTMLNode {
        let e = Self.element
        return HTML.div(["class": e("filters"), "data-feed-filters": id, "data-count": copy.count, "data-count-of": copy.countOf]) {
            if let search = copy.search {
                HTML.el(.input, ["type": "search", "class": e("search"), "placeholder": search, "aria-label": search])
            }
            for facet in facets where !facet.options.isEmpty {
                row(facet)
            }
        }
    }

    private func row(
        _ facet: Facet
    ) -> any HTMLNode {
        let e = Self.element
        switch facet.control {
        case .chips:
            return HTML.div(["class": e("row"), "role": "group", "aria-label": facet.label, "data-facet-row": facet.key]) {
                HTML.span(["class": e("facet"), "aria-hidden": "true"]) { HTML.text(facet.label) }
                for option in facet.options {
                    HTML.el(.button, ["type": "button", "class": e("chip"), "data-facet": facet.key, "data-value": option.value, "aria-pressed": "false"]) {
                        HTML.text(option.label)
                    }
                }
            }
        case .address(let clear):
            return HTML.div(HTML.attrs(["class": e("row"), "data-facet-row": facet.key, "data-facet-address": ""], .bool("hidden", true))) {
                HTML.span(["class": e("facet")]) { HTML.text(facet.label) }
                HTML.span(["data-facet-chosen": ""]) {}
                HTML.el(.button, ["type": "button", "class": e("chip"), "data-facet-clear": facet.key]) { HTML.text(clear) }
                for option in facet.options {
                    HTML.span(HTML.attrs(["data-facet-name": option.value, "data-label": option.label], .bool("hidden", true))) {}
                }
            }
        }
    }

    private func post(
        _ post: FeedPost
    ) -> any HTMLNode {
        let e = Self.element
        let names = post.authors.map(\.name)
        let name = names.count > 1 ? names.dropLast().joined(separator: ", ") + " \(copy.and) " + names[names.count - 1] : names.first ?? ""
        var attributes: HTMLAttribute = ["class": e("post")]
        if let id = post.id {
            attributes.merge(["id": id])
        }
        for facet in facets {
            attributes.merge(["data-\(facet.key)": (post.facets[facet.key] ?? []).joined(separator: " ")])
        }
        return HTML.li(attributes) {
            HTML.span(["class": e("mark"), "aria-hidden": "true"]) { HTML.text(post.authors.first?.mark ?? "") }
            HTML.div(["class": e("main")]) {
                HTML.p(["class": e("head")]) {
                    HTML.strong(["class": e("name")]) { HTML.text(name) }
                    if let action = post.action {
                        HTML.span(["class": e("action")]) { HTML.text(action) }
                    }
                    HTML.el(.time, ["class": e("date"), "datetime": post.datetime]) {
                        if let id = post.id {
                            // the post's own address, to share it
                            HTML.a("#" + id, ["class": e("permalink")]) { HTML.text(post.date) }
                        } else {
                            HTML.text(post.date)
                        }
                    }
                    for tag in post.tags {
                        self.tag(tag)
                    }
                }
                if let words = post.words, !words.isEmpty {
                    HTML.p(["class": e("words")]) { HTML.text(words) }
                }
                if !post.media.isEmpty {
                    HTML.div(["class": post.media.count > 1 ? "\(e("media")) \(e("media"))--set" : e("media")]) {
                        for media in post.media {
                            self.media(media)
                        }
                    }
                }
                for card in post.cards {
                    self.card(card)
                }
                if !post.links.isEmpty {
                    HTML.ul(["class": e("links")]) {
                        for link in post.links {
                            HTML.li {
                                HTML.a(link.href, HTML.attrs(["class": e("link")], Self.target(link.external))) {
                                    HTML.text(link.label)
                                    if link.external { Self.arrow }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func card(
        _ card: FeedPost.Card
    ) -> any HTMLNode {
        let e = Self.element
        let heading: HTMLTag = level == 2 ? .h2 : level == 3 ? .h3 : level == 4 ? .h4 : .strong
        var content: HTMLFragment = []
        let mark = HTML.span(["class": e("play"), "aria-hidden": "true"]) { HTML.text("▶") }
        if let image = card.image {
            content.append(HTML.span(["class": e("card-media")]) {
                self.image(image, "card-image")
                if card.playable { mark }
            })
        }
        if let tag = card.tag {
            // inside the card's own link: a label, whatever its href
            content.append(self.tag(.init(tag.label, tone: tag.tone)))
        }
        content.append(HTML.el(heading, ["class": e("title")]) {
            if card.playable, card.image == nil { mark }
            HTML.text(card.title)
            if card.external, card.href != nil { Self.arrow }
        })
        if let detail = card.detail, !detail.isEmpty {
            content.append(HTML.span(["class": e("detail")]) { HTML.text(detail) })
        }
        if let href = card.href {
            return HTML.a(href, HTML.attrs(["class": e("card")], Self.target(card.external))) { content }
        }
        return HTML.div(["class": e("card")]) { content }
    }

    private func tag(
        _ tag: FeedPost.Tag
    ) -> any HTMLNode {
        let attributes: HTMLAttribute = ["class": "\(Self.element("tag")) \(Self.element("tag"))--\(tag.tone.rawValue)"]
        if let href = tag.href {
            return HTML.a(href, attributes) { HTML.text(tag.label) }
        }
        return HTML.span(attributes) { HTML.text(tag.label) }
    }

    private func image(
        _ image: FeedPost.Image,
        _ name: String
    ) -> any HTMLNode {
        var attributes: HTMLAttribute = ["class": Self.element(name), "src": image.src, "alt": image.alt, "loading": "lazy", "decoding": "async"]
        if let width = image.width, let height = image.height {
            attributes.merge(["width": "\(width)", "height": "\(height)"])
        }
        return HTML.el(.img, attributes)
    }

    private func media(
        _ media: FeedPost.Media
    ) -> any HTMLNode {
        switch media {
        case .image(let image):
            return self.image(image, "image")
        case .video(let video):
            var attributes: HTMLAttribute = ["class": Self.element("image"), "src": video.src, "poster": video.poster.src, "preload": "none", "aria-label": video.poster.alt]
            if let width = video.poster.width, let height = video.poster.height {
                attributes.merge(["width": "\(width)", "height": "\(height)"])
            }
            return HTML.el(.video, HTML.attrs(attributes, .bool("controls", true), .bool("playsinline", true))) {}
        }
    }

    private static func target(
        _ external: Bool
    ) -> HTMLAttribute {
        external ? ["target": "_blank", "rel": "noopener noreferrer"] : [:]
    }

    private static var arrow: any HTMLNode {
        HTML.span(["aria-hidden": "true"]) { HTML.text(" ↗") }
    }

    // MARK: - Styles

    /// Selectors carry the list's or the filters' class too, so a page's
    /// own link and heading rules don't reach in.
    public static func css() -> CSSStyleSheet {
        func e(_ name: String) -> String { ".\(block) .\(element(name))" }
        let filters = "." + element("filters")
        func f(_ name: String) -> String { "\(filters) .\(element(name))" }
        let pill = themeValue(.radius(.pill))
        let edge = "1px solid \(token(.edge))"
        let focus = "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 2px"

        return CSSStyleSheet(
            rules: [
                themedRule("." + block, "list-style: none; margin: 0; padding: 0"),
                // a post: the author's mark, then who and when, their words, what it is about
                themedRule(e("post"), "display: grid; grid-template-columns: 2.5rem minmax(0, 1fr); gap: 0 14px; margin: 0; padding: 18px 0; border-bottom: \(edge); scroll-margin-top: 96px"),
                themedRule(e("post") + "[hidden]", "display: none"),
                themedRule(e("mark"), "display: grid; place-items: center; width: 2.5rem; height: 2.5rem; border-radius: 50%; background: color-mix(in oklab, \(token(.accent)) 18%, \(token(.ground))); color: \(token(.ink)); font-size: .8rem; font-weight: 650; letter-spacing: .02em"),
                themedRule(e("main"), "min-width: 0"),
                themedRule(e("head"), "display: flex; flex-wrap: wrap; align-items: baseline; gap: 2px 8px; margin: 0; color: \(token(.muted)); font-size: .9rem; line-height: 1.4"),
                themedRule(e("name"), "color: \(token(.ink)); font-weight: 650"),
                themedRule(e("date"), "font-variant-numeric: tabular-nums"),
                themedRule(e("date") + "::before", "content: \"· \""),
                themedRule(e("words"), "margin: 6px 0 0; max-width: \(token(.measure)); color: \(token(.ink)); font-size: 1rem; line-height: 1.5"),
                themedRule(e("permalink"), "color: inherit; text-decoration: none"),
                themedRule(e("permalink") + ":hover", "text-decoration: underline; text-underline-offset: .18em"),
                themedRule(e("media"), "display: grid; gap: 6px; max-width: \(token(.measure)); margin-top: 10px"),
                themedRule(e("media--set"), "grid-template-columns: repeat(2, minmax(0, 1fr))"),
                themedRule(e("image"), "display: block; width: auto; max-width: 100%; height: auto; max-height: 34rem; border-radius: \(token(.radius))"),
                themedRule(e("media--set") + " ." + element("image"), "width: 100%; height: 100%; aspect-ratio: 1; object-fit: cover"),
                // three or five: the first across the row
                themedRule(e("media--set") + " ." + element("image") + ":first-child:nth-last-child(odd)", "grid-column: 1 / -1; aspect-ratio: 16 / 9"),

                themedRule(e("tag"), "display: inline-block; padding: 1px 8px; border: \(edge); border-radius: \(pill); color: \(token(.muted)); font-size: .72rem; font-weight: 600; letter-spacing: .04em; line-height: 1.5; text-decoration: none; text-transform: uppercase; white-space: nowrap"),
                themedRule(e("tag--accent"), "border-color: color-mix(in oklab, \(token(.accent)) 50%, transparent); color: \(token(.accent))"),
                themedRule(e("tag--warning"), "border-color: color-mix(in oklab, \(token(.warning)) 50%, transparent); color: \(token(.warning))"),

                themedRule(e("card"), "display: grid; justify-items: start; gap: 5px; max-width: \(token(.measure)); box-sizing: border-box; margin-top: 10px; padding: 12px 14px; border: \(edge); border-radius: \(token(.radius)); background: \(token(.ground)); color: \(token(.ink)); text-decoration: none"),
                themedRule("." + block + " a." + element("card") + ":hover", "border-color: \(token(.accent))"),
                themedRule("." + block + " a:focus-visible", focus),
                themedRule(e("card-media"), "display: block; position: relative; width: 100%; margin-bottom: 5px"),
                themedRule(e("card-image"), "display: block; width: 100%; height: auto; max-height: 26rem; object-fit: cover; border-radius: \(token(.radius))"),
                themedRule(e("play"), "display: inline-grid; place-items: center; width: 1.5rem; height: 1.5rem; margin-right: 8px; border-radius: 50%; background: \(token(.accent)); color: \(token(.ground)); font-size: .6rem; line-height: 1; vertical-align: .1em"),
                themedRule(e("card-media") + " ." + element("play"), "position: absolute; top: 50%; left: 50%; width: 3.5rem; height: 3.5rem; margin: 0; font-size: 1.2rem; transform: translate(-50%, -50%)"),
                themedRule(e("title"), "margin: 0; max-width: none; color: \(token(.ink)); font-family: inherit; font-size: 1rem; font-style: normal; font-weight: 600; letter-spacing: normal; line-height: 1.35"),
                themedRule(e("detail"), "color: \(token(.muted)); font-size: .9rem; line-height: 1.45"),
                themedRule(e("links"), "display: flex; flex-wrap: wrap; gap: 4px 16px; margin: 10px 0 0; padding: 0; list-style: none"),
                themedRule(e("link"), "color: \(token(.link)); font-size: .9rem; text-decoration: none"),
                themedRule(e("link") + ":hover", "text-decoration: underline; text-underline-offset: .18em"),

                themedRule(filters, "display: grid; gap: 10px; margin: 0 0 10px"),
                themedRule(f("search"), "width: 100%; box-sizing: border-box; padding: 10px 14px; border: \(edge); border-radius: \(token(.radius)); background: \(token(.ground)); color: \(token(.ink)); font: inherit"),
                themedRule(f("row"), "display: flex; flex-wrap: wrap; align-items: center; gap: 6px"),
                themedRule(f("row") + "[hidden]", "display: none"),
                themedRule(f("facet"), "min-width: 4.6rem; color: \(token(.muted)); font-size: .78rem; letter-spacing: .06em; text-transform: uppercase"),
                themedRule(f("chip"), "padding: 3px 11px; border: \(edge); border-radius: \(pill); background: transparent; color: \(token(.ink)); font: inherit; font-size: .86rem; cursor: pointer"),
                themedRule(f("chip") + "[aria-pressed=\"true\"]", "border-color: \(token(.accent)); color: \(token(.accent))"),
                themedRule(f("chip") + ":focus-visible", focus),
                themedRule("." + element("count"), "margin: 10px 0 0; color: \(token(.muted)); font-size: .86rem"),
            ],
            media: [
                CSS.media("(max-width: 640px)", [
                    themedRule(e("post"), "grid-template-columns: 2rem minmax(0, 1fr); gap: 0 10px"),
                    themedRule(e("mark"), "width: 2rem; height: 2rem; font-size: .7rem"),
                ]),
            ]
        )
    }

    // MARK: - Script

    /// The filters: the search's words, one value per facet, both narrowing.
    /// A facet's value comes from and goes to its own query parameter; one
    /// the feed doesn't know is ignored.
    public static var script: JSScript {
        JSSource(source).as_inline_script()
    }

    static let source = #"""
(() => {
"use strict";
for (const root of document.querySelectorAll("[data-feed-filters]")) {
  const id = root.dataset.feedFilters;
  const list = document.getElementById(id);
  if (!list) continue;
  const posts = [...list.children];
  const search = root.querySelector("input");
  const count = document.querySelector(`[data-feed-count="${id}"]`);
  const chips = [...root.querySelectorAll("[data-facet]")];
  const rows = [...root.querySelectorAll("[data-facet-row]")];
  const state = {};
  const query = new URLSearchParams(location.search);
  for (const row of rows) {
    const key = row.dataset.facetRow;
    const value = query.get(key) || "";
    const known = [...row.querySelectorAll("[data-value]")].some(chip => chip.dataset.value === value)
      || [...row.querySelectorAll("[data-facet-name]")].some(name => name.dataset.facetName === value);
    state[key] = known ? value : "";
  }

  const apply = () => {
    const words = (search ? search.value : "").trim().toLowerCase().split(/\s+/).filter(Boolean);
    let shown = 0;
    for (const post of posts) {
      const ok = Object.entries(state).every(([key, value]) => !value || (post.getAttribute("data-" + key) || "").split(" ").includes(value))
        && words.every(word => post.textContent.toLowerCase().includes(word));
      post.hidden = !ok;
      if (ok) shown += 1;
    }
    for (const chip of chips) {
      chip.setAttribute("aria-pressed", String(state[chip.dataset.facet] === chip.dataset.value));
    }
    for (const row of rows) {
      if (row.dataset.facetAddress === undefined) continue;
      const value = state[row.dataset.facetRow];
      row.hidden = !value;
      const name = [...row.querySelectorAll("[data-facet-name]")].find(each => each.dataset.facetName === value);
      row.querySelector("[data-facet-chosen]").textContent = name ? name.dataset.label : "";
    }
    if (count) count.textContent = (shown === posts.length ? root.dataset.count : root.dataset.countOf).replace("{n}", shown).replace("{total}", posts.length);
  };

  const choose = (key, value) => {
    state[key] = value;
    apply();
    const next = new URLSearchParams(location.search);
    if (value) next.set(key, value); else next.delete(key);
    const text = next.toString();
    history.replaceState(history.state, "", location.pathname + (text ? "?" + text : "") + location.hash);
  };

  root.addEventListener("click", event => {
    const chip = event.target.closest("[data-facet]");
    if (chip) {
      choose(chip.dataset.facet, state[chip.dataset.facet] === chip.dataset.value ? "" : chip.dataset.value);
      return;
    }
    const clear = event.target.closest("[data-facet-clear]");
    if (clear) choose(clear.dataset.facetClear, "");
  });
  if (search) search.addEventListener("input", apply);
  apply();
}
})();
"""#
}
