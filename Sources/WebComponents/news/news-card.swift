import CSS
import Constructors
import DSL
import HTML

/// One news item: its kind as a label ("In de media"), the date, the title,
/// a line of text, and where to read or watch it. `.featured` is the lead
/// item: larger, its first link a button. Filterable by `FilterChips`.
public struct NewsCard: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-news"

    public enum Token: String, CaseIterable, Sendable {
        case ground
        case ink
        case muted
        case edge
        case lift
        case radius
        case padding
        case kind_ground = "kind-ground"
        case kind_ink = "kind-ink"
        case link
        case button
        case button_ink = "button-ink"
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
        case .padding: return .literal("clamp(18px, 2.4vw, 28px)")
        case .kind_ground: return .role(.color(.brand_soft))
        case .kind_ink: return .role(.color(.brand))
        case .link: return .role(.color(.brand))
        case .button: return .role(.color(.action))
        case .button_ink: return .role(.color(.action_contrast))
        }
    }

    public enum Variant: String, Sendable, CaseIterable {
        case standard
        case featured
    }

    public struct Link: Sendable, Hashable {
        public let label: String
        public let href: String
        /// Leaves the site: a new tab, marked ↗.
        public let external: Bool

        public init(
            label: String,
            href: String,
            external: Bool = true
        ) {
            self.label = label
            self.href = href
            self.external = external
        }
    }

    public let kind: String
    /// As shown: "20 oktober 2025".
    public let date: String
    /// For `<time datetime>`: "2025-10-20".
    public let datetime: String?
    public let title: String
    public let text: String?
    public let links: [Link]
    /// The id the item can be linked to (`#powned-hondenbeten`).
    public let id: String?
    /// For `FilterChips`; nil: not filterable.
    public let filterValues: [String]?
    public let variant: Variant
    /// The title's level: 2 to 4.
    public let level: Int

    public init(
        kind: String,
        date: String,
        datetime: String? = nil,
        title: String,
        text: String? = nil,
        links: [Link] = [],
        id: String? = nil,
        filterValues: [String]? = nil,
        variant: Variant = .standard,
        level: Int = 3
    ) {
        self.kind = kind
        self.date = date
        self.datetime = datetime
        self.title = title
        self.text = text
        self.links = links
        self.id = id
        self.filterValues = filterValues
        self.variant = variant
        self.level = min(4, max(2, level))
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
        var attributes = HTMLAttribute.class([Self.block, "\(Self.block)--\(variant.rawValue)"])
        if let id {
            attributes.merge(["id": id])
        }
        if let filterValues {
            attributes.merge(FilterChips.item(filterValues))
        }
        let heading: HTMLTag = level == 2 ? .h2 : level == 3 ? .h3 : .h4
        return HTML.el(.article, attributes) {
            HTML.p(["class": e("meta")]) {
                HTML.span(["class": e("kind")]) { HTML.text(kind) }
                if let datetime {
                    HTML.el(.time, ["datetime": datetime]) { HTML.text(date) }
                } else {
                    HTML.span { HTML.text(date) }
                }
            }
            HTML.el(heading, ["class": e("title")]) { HTML.text(title) }
            if let text {
                HTML.p(["class": e("text")]) { HTML.text(text) }
            }
            if !links.isEmpty {
                HTML.ul(["class": e("links")]) {
                    for (index, link) in links.enumerated() {
                        HTML.li {
                            HTML.a(
                                link.href,
                                HTML.attrs(
                                    ["class": variant == .featured && index == 0 ? "\(e("link")) \(e("link"))--primary" : e("link")],
                                    link.external ? ["target": "_blank", "rel": "noopener noreferrer"] : [:]
                                )
                            ) {
                                HTML.text(link.label)
                                if link.external {
                                    HTML.span(["aria-hidden": "true"]) { HTML.text(" ↗") }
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
        let root = "." + block
        let strong = themeValue(.weight(.strong))
        let fast = themeValue(.duration(.fast))

        return CSSStyleSheet(
            rules: [
                themedRule(root, "display: flex; flex-direction: column; gap: 10px; min-width: 0; margin: 0; padding: \(token(.padding)); border: 1px solid \(token(.edge)); border-radius: \(token(.radius)); background: \(token(.ground)); color: \(token(.ink)); box-shadow: \(token(.lift))"),
                themedRule(root + "--featured", "gap: 14px; padding: clamp(24px, 4vw, 44px)"),
                themedRule(e("meta"), "display: flex; flex-wrap: wrap; align-items: center; gap: 6px 12px; margin: 0; color: \(token(.muted)); font-size: .88rem"),
                themedRule(e("kind"), "padding: 3px 10px; border-radius: \(themeValue(.radius(.pill))); background: \(token(.kind_ground)); color: \(token(.kind_ink)); font-size: .8rem; font-weight: \(strong); line-height: 1.3"),
                themedRule(e("title"), "margin: 0; font-size: 1.15rem; font-weight: \(strong); line-height: 1.3; text-wrap: balance"),
                themedRule(root + "--featured " + e("title"), "font-family: \(themeValue(.font(.heading))); font-weight: \(themeValue(.weight(.heading))); font-style: \(themeValue(.headingStyle)); font-size: \(themeValue(.size(.xxl))); line-height: \(themeValue(.lineHeightOf(.xxl))); letter-spacing: \(themeValue(.tracking(.xxl)))"),
                themedRule(e("text"), "margin: 0; max-width: 40em; color: \(token(.muted))"),
                themedRule(root + "--featured " + e("text"), "font-size: 1.08rem"),
                themedRule(e("links"), "display: flex; flex-wrap: wrap; align-items: center; gap: 8px 18px; margin: 4px 0 0; padding: 0; list-style: none"),
                themedRule(e("link"), "color: \(token(.link)); font-size: .95rem; font-weight: \(strong); text-decoration: none"),
                themedRule(e("link") + ":hover", "text-decoration: underline; text-underline-offset: 3px"),
                themedRule(e("link") + "--primary", "display: inline-flex; align-items: center; min-height: 44px; padding: 10px 20px; border-radius: \(themeValue(.radius(.pill))); background: \(token(.button)); color: \(token(.button_ink)); transition: filter \(fast) ease"),
                themedRule(e("link") + "--primary:hover", "filter: brightness(1.08); text-decoration: none"),
                themedRule(e("link") + ":focus-visible", "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 2px; border-radius: 4px"),
            ]
        )
    }
}
