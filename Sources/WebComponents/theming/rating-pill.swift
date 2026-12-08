import CSS
import Constructors
import DSL
import Foundation
import HTML

/// The rating as a pill: five stars filled to the average (a half star
/// where it falls between), the average, the number of reviews, and the
/// source's mark. A link to the reviews (the site's page or the listing),
/// or a plain pill.
///
/// The pill reads the theme (raised surface, text, border, shadow, pill
/// radius), so it sits in any tone and in dark mode. The stars' gold and
/// Google's mark are the reviews' own convention, not theme colours: the
/// gold is the `star` token, overridable like any other.
public struct RatingPill: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-rating"

    public enum Token: String, CaseIterable, Sendable {
        case ground
        case ink
        case muted
        case edge
        case lift
        case lift_hover = "lift-hover"
        case star
        case star_empty = "star-empty"
        case radius
        case size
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
        case .lift_hover: return .role(.shadow(.medium))
        // the reviews' gold, as stars are drawn everywhere
        case .star: return .literal("#fbbc05")
        case .star_empty: return .role(.color(.border))
        case .radius: return .role(.radius(.pill))
        case .size: return .literal("0.9rem")
        }
    }

    public enum Source: Sendable, Hashable {
        /// Google reviews: its G after the count.
        case google
        /// Another source, named in the label.
        case named(String)

        var name: String {
            switch self {
            case .google: return "Google"
            case .named(let name): return name
            }
        }
    }

    public struct Copy: Sendable, Hashable {
        /// After the count: "39 beoordelingen".
        public var reviews: String
        /// One review: "1 beoordeling".
        public var review: String
        /// "5,0 van 5".
        public var outOf: String
        public var stars: String
        /// The decimal separator.
        public var decimal: String

        public init(
            reviews: String,
            review: String,
            outOf: String,
            stars: String,
            decimal: String
        ) {
            self.reviews = reviews
            self.review = review
            self.outOf = outOf
            self.stars = stars
            self.decimal = decimal
        }

        public static let dutch = Copy(reviews: "beoordelingen", review: "beoordeling", outOf: "van", stars: "sterren", decimal: ",")
        public static let english = Copy(reviews: "reviews", review: "review", outOf: "out of", stars: "stars", decimal: ".")
    }

    public let average: Double
    public let scale: Int
    public let count: Int?
    public let source: Source
    /// Where the pill links to; nil: a plain pill.
    public let href: String?
    /// The link leaves the site (the listing): opens in a new tab.
    public let external: Bool
    public let copy: Copy

    public init(
        average: Double,
        scale: Int = 5,
        count: Int? = nil,
        source: Source = .google,
        href: String? = nil,
        external: Bool = false,
        copy: Copy = .dutch
    ) {
        self.average = min(Double(scale), max(0, average))
        self.scale = scale
        self.count = count
        self.source = source
        self.href = href
        self.external = external
        self.copy = copy
    }

    /// "4,9": one decimal, always.
    public var value: String {
        let tenths = Int((average * 10).rounded())
        return "\(tenths / 10)\(copy.decimal)\(tenths % 10)"
    }

    var countText: String? {
        count.map { "\($0) \($0 == 1 ? copy.review : copy.reviews)" }
    }

    /// "Google: 4,9 van 5 sterren, 39 beoordelingen".
    public var label: String {
        "\(source.name): \(value) \(copy.outOf) \(scale) \(copy.stars)" + (countText.map { ", " + $0 } ?? "")
    }

    /// Each star full, half or empty: half from a quarter to three
    /// quarters of a star.
    var fills: [String] {
        (0..<scale).map { index in
            let part = average - Double(index)
            return part >= 0.75 ? "full" : part >= 0.25 ? "half" : "empty"
        }
    }

    public var nodes: ReusableComponentNodes {
        .body([node()], stylesheets: [Self.css()])
    }

    public func node() -> any HTMLNode {
        let s = Self.selectors
        let content: [any HTMLNode] = [
            HTML.span(["class": s.element("stars").rawValue, "aria-hidden": "true"]) {
                for fill in fills {
                    HTML.span(["class": "\(s.element("star").rawValue) \(s.element("star").rawValue)--\(fill)"]) { HTML.text("★") }
                }
            },
            HTML.span(["class": s.element("value").rawValue, "aria-hidden": "true"]) { HTML.text(value) },
        ] + (countText.map { text in
            [HTML.span(["class": s.element("count").rawValue, "aria-hidden": "true"]) { HTML.text(text) }]
        } ?? []) + (source == .google ? [Self.googleMark(s.element("mark").rawValue)] : [])

        if let href {
            var attributes: HTMLAttribute = ["class": s.root.rawValue, "aria-label": label]
            if external {
                attributes.merge(["target": "_blank", "rel": "noopener noreferrer"])
            }
            return HTML.a(href, attributes) { content }
        }
        return HTML.span(["class": s.root.rawValue, "role": "img", "aria-label": label]) { content }
    }

    public static func css() -> CSSStyleSheet {
        let s = selectors
        let root = "." + s.root.rawValue
        func e(_ name: String) -> String { "." + s.element(name).rawValue }

        return CSSStyleSheet(
            rules: [
                CSS.rule(
                    root,
                    themed("display", "inline-flex"),
                    themed("align-items", "center"),
                    themed("gap", "8px"),
                    themed("padding", "7px 14px 7px 12px"),
                    themed("border", "1px solid " + token(.edge)),
                    themed("border-radius", token(.radius)),
                    themed("background", token(.ground)),
                    themed("color", token(.ink)),
                    themed("box-shadow", token(.lift)),
                    themed("font-size", token(.size)),
                    themed("line-height", "1.2"),
                    themed("text-decoration", "none"),
                    themed("white-space", "nowrap"),
                    themed("transition", "box-shadow " + CSSTheme.value(.duration(.fast)).description + " " + CSSTheme.value(.easing).description)
                ),
                CSS.rule("a" + root + ":hover", themed("box-shadow", token(.lift_hover))),
                CSS.rule("a" + root + ":focus-visible", ThemedFocus.declarations),
                CSS.rule(e("stars"), themed("display", "inline-flex"), themed("gap", "1px"), themed("font-size", "1.05em"), themed("line-height", "1")),
                CSS.rule(e("star") + "--full", themed("color", token(.star))),
                CSS.rule(e("star") + "--empty", themed("color", token(.star_empty))),
                CSS.rule(
                    e("star") + "--half",
                    themed("background", "linear-gradient(90deg, " + token(.star) + " 50%, " + token(.star_empty) + " 50%)"),
                    themed("-webkit-background-clip", "text"),
                    themed("background-clip", "text"),
                    themed("color", "transparent")
                ),
                CSS.rule(e("value"), themed("font-weight", CSSTheme.value(.weight(.strong)).description), themed("font-variant-numeric", "tabular-nums")),
                CSS.rule(e("count"), themed("color", token(.muted))),
                CSS.rule(e("count") + "::before", themed("content", "\"·\""), themed("margin-right", "8px")),
                CSS.rule(e("mark"), themed("flex", "0 0 auto"), themed("width", "16px"), themed("height", "16px")),
            ]
        )
    }

    /// Google's G in its own colours: a brand mark, kept as Google draws it.
    static func googleMark(
        _ className: String
    ) -> any HTMLNode {
        HTML.raw(##"<svg class="\##(className)" viewBox="0 0 48 48" width="16" height="16" aria-hidden="true" focusable="false"><path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/><path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/><path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24s.92 7.54 2.56 10.78l7.97-6.19z"/><path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/></svg>"##)
    }
}
