import CSS
import Constructors
import DSL
import Foundation
import HTML
import JS

/// One recommended product as a card on the theme: the photo, brand and
/// name, why we recommend it, how sure we are (recommendation and
/// experience), where to get it, and the details folded under "Meer".
/// A referral link carries its disclosure beside it.
///
/// Filterable by `FilterChips` (`filterValues`). A list can add its own
/// note ("Voor een pup: …"): `listNotes` by the chip's value, shown only
/// while that value is chosen (the script hears `wc-filter`).
public struct ProductCard: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-product"

    public enum Token: String, CaseIterable, Sendable {
        case ground
        case ink
        case muted
        case edge
        case lift
        case radius
        case padding
        case photo_ground = "photo-ground"
        case badge_ground = "badge-ground"
        case badge_ink = "badge-ink"
        case link
        case button
        case button_ink = "button-ink"
        case note_ground = "note-ground"
        case note_edge = "note-edge"
        /// Every photo in the same frame: its shape and how a photo fills it.
        case photo_ratio = "photo-ratio"
        case photo_fit = "photo-fit"
        case photo_inset = "photo-inset"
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
        case .padding: return .literal("clamp(16px, 2vw, 22px)")
        case .photo_ground: return .role(.color(.surface_soft))
        case .badge_ground: return .role(.color(.brand_soft))
        case .badge_ink: return .role(.color(.brand))
        case .link: return .role(.color(.link))
        case .button: return .role(.color(.action))
        case .button_ink: return .role(.color(.action_contrast))
        case .note_ground: return .role(.color(.brand_soft))
        case .note_edge: return .role(.color(.brand))
        case .photo_ratio: return .literal("4 / 3")
        case .photo_fit: return .literal("contain")
        case .photo_inset: return .literal("14px")
        }
    }

    public struct ListNote: Sendable, Hashable {
        /// The chip value it belongs to ("puppy").
        public let list: String
        /// "Voor een pup"
        public let label: String
        public let text: String

        public init(
            list: String,
            label: String,
            text: String
        ) {
            self.list = list
            self.label = label
            self.text = text
        }
    }

    public struct Copy: Sendable, Hashable {
        public var more: String
        public var suitable: String
        public var unsuitable: String
        public var notes: String
        public var elsewhere: String

        public init(
            more: String,
            suitable: String,
            unsuitable: String,
            notes: String,
            elsewhere: String
        ) {
            self.more = more
            self.suitable = suitable
            self.unsuitable = unsuitable
            self.notes = notes
            self.elsewhere = elsewhere
        }

        public static let dutch = Copy(more: "Meer over dit product", suitable: "Geschikt voor", unsuitable: "Minder geschikt voor", notes: "Goed om te weten", elsewhere: "Ook te vinden bij")
    }

    public let product: RecommendedProduct
    public let listNotes: [ListNote]
    public let filterValues: [String]?
    public let copy: Copy
    public let level: Int
    /// Shown instead of the product's own photo: the same photo served
    /// from elsewhere.
    public let photo: RecommendedProduct.Image?
    /// The product's own page: the name links to it.
    public let href: String?
    /// Where the shop button goes instead of the shop itself: our own link
    /// that forwards to it (`/naar/<product>`), so the shop's address can
    /// change without the link changing.
    public let shopHref: String?

    public init(
        _ product: RecommendedProduct,
        photo: RecommendedProduct.Image? = nil,
        href: String? = nil,
        shopHref: String? = nil,
        listNotes: [ListNote] = [],
        filterValues: [String]? = nil,
        copy: Copy = .dutch,
        level: Int = 3
    ) {
        self.product = product
        self.photo = photo
        self.href = href
        self.shopHref = shopHref
        self.listNotes = listNotes
        self.filterValues = filterValues
        self.copy = copy
        self.level = min(4, max(2, level))
    }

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
        var attributes: HTMLAttribute = ["class": Self.block, "id": "product-" + product.id]
        if let filterValues {
            attributes.merge(FilterChips.item(filterValues))
        }
        let primaryIndex = product.links.firstIndex { $0.kind.isPrimary } ?? (product.links.isEmpty ? nil : 0)
        let primary = primaryIndex.map { product.links[$0] }
        let others = product.links.enumerated().filter { $0.offset != primaryIndex }.map(\.element)
        let heading: HTMLTag = level == 2 ? .h2 : level == 3 ? .h3 : .h4
        let facts = product.specification.rows

        return HTML.el(.article, attributes) {
            if let image = photo ?? product.image {
                HTML.div(["class": e("photo")]) {
                    HTML.img(src: image.url.absoluteString, alt: image.alt, Self.imageAttributes(image))
                }
            }
            HTML.div(["class": e("body")]) {
                HTML.p(["class": e("badges")]) {
                    HTML.span(["class": "\(e("badge")) \(e("badge"))--\(product.recommendation.rawValue)"]) { HTML.text(product.recommendation.label) }
                    HTML.span(["class": e("experience")]) { HTML.text(product.experience.label) }
                }
                if let brand = product.brand {
                    HTML.p(["class": e("brand")]) { HTML.text(brand) }
                }
                HTML.el(heading, ["class": e("name")]) {
                    if let href {
                        HTML.a(href, ["class": e("page")]) { HTML.text(product.name) }
                    } else {
                        HTML.text(product.name)
                    }
                }
                HTML.p(["class": e("summary")]) { HTML.text(product.summary) }
                for note in listNotes {
                    HTML.p(HTML.attrs(["class": e("list-note"), "data-list-note": note.list], .bool("hidden", true))) {
                        HTML.strong { HTML.text(note.label + ": ") }
                        HTML.text(note.text)
                    }
                }
                if let primary {
                    HTML.div(["class": e("action")]) {
                        HTML.a(shopHref ?? primary.url.absoluteString, ["class": e("button"), "target": "_blank", "rel": primary.referral == nil ? "noopener" : "noopener sponsored"]) {
                            HTML.text(primary.label)
                            HTML.span(["aria-hidden": "true"]) { HTML.text(" ↗") }
                        }
                        if let referral = primary.referral {
                            HTML.p(["class": e("disclosure")]) { HTML.text(referral.disclosure) }
                        }
                    }
                }
                if !facts.isEmpty || !product.suitableFor.isEmpty || !product.unsuitableFor.isEmpty || !product.notes.isEmpty || !others.isEmpty {
                    HTML.el(.details, ["class": e("more")]) {
                        HTML.el(.summary, ["class": e("more-toggle")]) { HTML.text(copy.more) }
                        HTML.div(["class": e("more-body")]) {
                            if !facts.isEmpty {
                                HTML.el(.dl, ["class": e("facts")]) {
                                    for fact in facts {
                                        HTML.div {
                                            HTML.el(.dt) { HTML.text(fact.label) }
                                            HTML.el(.dd) { HTML.text(fact.value) }
                                        }
                                    }
                                }
                            }
                            list(copy.suitable, product.suitableFor)
                            list(copy.unsuitable, product.unsuitableFor)
                            list(copy.notes, product.notes)
                            if !others.isEmpty {
                                HTML.p(["class": e("others")]) {
                                    HTML.span(["class": e("label")]) { HTML.text(copy.elsewhere) }
                                    for link in others {
                                        HTML.a(link.url.absoluteString, ["target": "_blank", "rel": link.referral == nil ? "noopener" : "noopener sponsored"]) { HTML.text(link.label) }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    static func imageAttributes(
        _ image: RecommendedProduct.Image
    ) -> HTMLAttribute {
        var attributes: HTMLAttribute = ["class": element("image"), "loading": "lazy", "decoding": "async"]
        if let width = image.width, let height = image.height {
            attributes.merge(["width": "\(width)", "height": "\(height)"])
        }
        return attributes
    }

    func list(
        _ title: String,
        _ items: [String]
    ) -> any HTMLNode {
        guard !items.isEmpty else { return HTML.blank() }
        let e = Self.element
        return HTML.div(["class": e("list")]) {
            HTML.p(["class": e("label")]) { HTML.text(title) }
            HTML.ul {
                for item in items {
                    HTML.li { HTML.text(item) }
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
                themedRule(root, "display: flex; flex-direction: column; min-width: 0; margin: 0; overflow: hidden; border: 1px solid \(token(.edge)); border-radius: \(token(.radius)); background: \(token(.ground)); color: \(token(.ink)); box-shadow: \(token(.lift))"),
                themedRule(root + "[hidden]", "display: none"),
                // one frame for every photo, whatever its own size: the frame sets the shape
                themedRule(e("photo"), "position: relative; flex: 0 0 auto; aspect-ratio: \(token(.photo_ratio)); overflow: hidden; background: \(token(.photo_ground))"),
                themedRule(e("image"), "position: absolute; inset: \(token(.photo_inset)); width: calc(100% - 2 * \(token(.photo_inset))); height: calc(100% - 2 * \(token(.photo_inset))); object-fit: \(token(.photo_fit)); object-position: center"),
                themedRule(e("body"), "display: flex; flex-direction: column; gap: 8px; flex: 1; padding: \(token(.padding))"),
                themedRule(e("badges"), "display: flex; flex-wrap: wrap; align-items: center; gap: 6px 10px; margin: 0; font-size: .8rem"),
                themedRule(e("badge"), "padding: 3px 10px; border-radius: \(themeValue(.radius(.pill))); background: \(token(.badge_ground)); color: \(token(.badge_ink)); font-weight: \(strong)"),
                themedRule(e("experience"), "color: \(token(.muted))"),
                themedRule(e("brand"), "margin: 0; color: \(token(.muted)); font-size: .85rem"),
                themedRule(e("name"), "margin: 0; font-size: 1.1rem; font-weight: \(strong); line-height: 1.3; text-wrap: balance"),
                themedRule(e("page"), "color: inherit; text-decoration: none"),
                themedRule(e("page") + ":hover", "text-decoration: underline; text-underline-offset: 3px"),
                themedRule(e("page") + ":focus-visible", "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 2px"),
                themedRule(e("summary"), "margin: 0; color: \(token(.muted)); font-size: .95rem; display: -webkit-box; -webkit-line-clamp: 3; -webkit-box-orient: vertical; overflow: hidden"),
                themedRule(e("list-note"), "margin: 2px 0 0; padding: 10px 12px; border-left: 3px solid \(token(.note_edge)); border-radius: 0 \(themeValue(.radius(.s))) \(themeValue(.radius(.s))) 0; background: \(token(.note_ground)); font-size: .92rem"),
                themedRule(e("list-note") + "[hidden]", "display: none"),
                themedRule(e("action"), "display: grid; gap: 6px; margin-top: auto; padding-top: 6px"),
                themedRule(e("button"), "display: inline-flex; align-items: center; justify-content: center; min-height: 44px; padding: 10px 18px; border-radius: \(themeValue(.radius(.pill))); background: \(token(.button)); color: \(token(.button_ink)); font-weight: \(strong); text-decoration: none; transition: filter \(fast) ease"),
                themedRule(e("button") + ":hover", "filter: brightness(1.08)"),
                themedRule(e("disclosure"), "margin: 0; color: \(token(.muted)); font-size: .78rem; line-height: 1.35"),
                themedRule(e("more"), "border-top: 1px solid \(token(.edge)); padding-top: 8px"),
                themedRule(e("more-toggle"), "cursor: pointer; color: \(token(.link)); font-size: .92rem; font-weight: \(strong)"),
                themedRule(e("more-body"), "display: grid; gap: 12px; padding-top: 10px; font-size: .92rem"),
                themedRule(e("facts"), "display: grid; gap: 6px; margin: 0"),
                themedRule(e("facts") + " div", "display: grid; grid-template-columns: minmax(7em, auto) 1fr; gap: 10px"),
                themedRule(e("facts") + " dt", "color: \(token(.muted))"),
                themedRule(e("facts") + " dd", "margin: 0"),
                themedRule(e("label"), "margin: 0 0 4px; color: \(token(.muted)); font-size: .78rem; font-weight: \(strong); letter-spacing: .06em; text-transform: uppercase"),
                themedRule(e("list") + " ul", "margin: 0; padding-left: 1.1rem"),
                themedRule(e("others"), "display: flex; flex-wrap: wrap; gap: 4px 12px; margin: 0"),
                themedRule(e("others") + " " + e("label"), "flex-basis: 100%"),
                themedRule(e("others") + " a, " + e("more") + " a", "color: \(token(.link)); font-weight: \(strong); text-underline-offset: 3px"),
                themedRule(e("button") + ":focus-visible, " + e("more-toggle") + ":focus-visible, " + e("others") + " a:focus-visible", "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 2px"),
            ]
        )
    }

    public static var script: JSScript {
        JSSource(source).as_inline_script()
    }

    /// A list's notes show while that list is chosen.
    static let source = #"""
    (() => {
      const show = (value) => {
        document.querySelectorAll('[data-list-note]').forEach((note) => {
          note.hidden = !value || note.dataset.listNote !== value;
        });
      };
      document.addEventListener('wc-filter', (event) => show(event.detail && event.detail.value));
    })();
    """#
}
