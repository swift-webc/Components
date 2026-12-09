import CSS
import Constructors
import DSL
import Foundation
import HTML
import JS

/// The reviews at a glance: the average large with its stars and count
/// (`RatingPill`), how the ratings spread from five stars to one, when the
/// latest came in, and a link to the listing.
///
/// The latest date is written as a date and shown relative by script
/// ("3 dagen geleden", in the page's language), so a static page doesn't go
/// stale; past a year it stays the date.
public struct RatingSummary: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-rating-summary"

    public enum Token: String, CaseIterable, Sendable {
        case ground
        case ink
        case muted
        case edge
        case radius
        case padding
        case bar
        case bar_track = "bar-track"
        case accent
        /// A bar's length: set per row.
        case share
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .ground: return .role(.color(.surface_raised))
        case .ink: return .role(.color(.text))
        case .muted: return .role(.color(.text_muted))
        case .edge: return .role(.color(.border_subtle))
        case .radius: return .role(.radius(.l))
        case .padding: return .literal("clamp(20px, 3vw, 32px)")
        // the stars' gold, as RatingPill draws it
        case .bar: return .literal("#fbbc05")
        case .bar_track: return .role(.color(.surface_soft))
        case .accent: return .role(.color(.brand))
        case .share: return .literal("0%")
        }
    }

    public struct Latest: Sendable, Hashable {
        /// ISO date: "2026-11-17".
        public let datetime: String
        /// As shown without script: "17 november 2026".
        public let shown: String

        public init(
            datetime: String,
            shown: String
        ) {
            self.datetime = datetime
            self.shown = shown
        }
    }

    public struct Copy: Sendable, Hashable {
        /// The section's name: "Beoordelingen samengevat".
        public var title: String
        /// Before the date: "Laatste beoordeling".
        public var latest: String
        /// A row's name: "{n} sterren: {count}".
        public var row: String
        public var pill: RatingPill.Copy

        public init(
            title: String,
            latest: String,
            row: String,
            pill: RatingPill.Copy
        ) {
            self.title = title
            self.latest = latest
            self.row = row
            self.pill = pill
        }

        public static let dutch = Copy(title: "Beoordelingen samengevat", latest: "Laatste beoordeling", row: "{n} sterren: {count}", pill: .dutch)
        public static let english = Copy(title: "Reviews at a glance", latest: "Latest review", row: "{n} stars: {count}", pill: .english)
    }

    public struct Link: Sendable, Hashable {
        public let label: String
        public let href: String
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

    public let average: Double
    public let count: Int
    /// How many reviews gave each number of stars (5 down to 1); missing: 0.
    public let distribution: [Int: Int]
    public let latest: Latest?
    public let source: RatingPill.Source
    public let link: Link?
    public let copy: Copy

    public init(
        average: Double,
        count: Int,
        distribution: [Int: Int],
        latest: Latest? = nil,
        source: RatingPill.Source = .google,
        link: Link? = nil,
        copy: Copy = .dutch
    ) {
        self.average = average
        self.count = count
        self.distribution = distribution
        self.latest = latest
        self.source = source
        self.link = link
        self.copy = copy
    }

    public static func element(
        _ name: String
    ) -> String {
        block + "__" + name
    }

    var pill: RatingPill {
        RatingPill(average: average, count: count, source: source, copy: copy.pill)
    }

    public var nodes: ReusableComponentNodes {
        .body([node()], stylesheets: [Self.css(), RatingPill.css()], scripts: [Self.script])
    }

    public func node() -> any HTMLNode {
        let e = Self.element
        let rated = max(1, distribution.values.reduce(0, +))
        return HTML.el(.section, ["class": Self.block, "aria-label": copy.title]) {
            HTML.div(["class": e("score")]) {
                HTML.p(["class": e("average"), "aria-hidden": "true"]) { HTML.text(pill.value) }
                pill.node()
                if let latest {
                    HTML.p(["class": e("latest")]) {
                        HTML.text(copy.latest + ": ")
                        HTML.el(.time, ["datetime": latest.datetime, "data-relative": ""]) { HTML.text(latest.shown) }
                    }
                }
                if let link {
                    HTML.a(link.href, link.external ? ["class": e("link"), "target": "_blank", "rel": "noopener noreferrer"] : ["class": e("link")]) {
                        HTML.text(link.label)
                        HTML.span(["aria-hidden": "true"]) { HTML.text(" ↗") }
                    }
                }
            }
            HTML.el(.dl, ["class": e("bars")]) {
                for stars in stride(from: 5, through: 1, by: -1) {
                    let n = distribution[stars] ?? 0
                    let share = Int((Double(n) / Double(rated) * 100).rounded())
                    HTML.div(["class": e("row"), "aria-label": copy.row.replacingOccurrences(of: "{n}", with: "\(stars)").replacingOccurrences(of: "{count}", with: "\(n)")]) {
                        HTML.el(.dt, ["aria-hidden": "true"]) { HTML.text("\(stars) ★") }
                        HTML.el(.dd, ["aria-hidden": "true"]) {
                            HTML.span(["class": e("track")]) {
                                HTML.span(["class": e("fill"), "style": "\(Self.variable(.share)): \(share)%"]) {}
                            }
                            HTML.span(["class": e("n")]) { HTML.text("\(n)") }
                        }
                    }
                }
            }
        }
    }

    public static func css() -> CSSStyleSheet {
        func e(_ name: String) -> String { "." + element(name) }
        let strong = themeValue(.weight(.strong))

        return CSSStyleSheet(
            rules: [
                themedRule("." + block, "display: grid; grid-template-columns: minmax(0, auto) minmax(0, 1fr); align-items: center; gap: clamp(20px, 4vw, 56px); padding: \(token(.padding)); border: 1px solid \(token(.edge)); border-radius: \(token(.radius)); background: \(token(.ground)); color: \(token(.ink))"),
                themedRule(e("score"), "display: grid; justify-items: start; gap: 10px"),
                themedRule(e("average"), "margin: 0; font-family: \(themeValue(.font(.heading))); font-weight: \(themeValue(.weight(.heading))); font-size: clamp(3rem, 7vw, 4.5rem); line-height: 1; letter-spacing: -0.03em; font-variant-numeric: tabular-nums"),
                themedRule(e("latest"), "margin: 0; color: \(token(.muted)); font-size: .92rem"),
                themedRule(e("latest") + " time", "color: \(token(.ink)); font-weight: \(strong)"),
                themedRule(e("link"), "color: \(token(.accent)); font-size: .92rem; font-weight: \(strong); text-decoration: none"),
                themedRule(e("link") + ":hover", "text-decoration: underline; text-underline-offset: 3px"),
                themedRule(e("link") + ":focus-visible", "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 2px; border-radius: 4px"),
                themedRule(e("bars"), "display: grid; gap: 8px; margin: 0; min-width: 0"),
                themedRule(e("row"), "display: grid; grid-template-columns: 3.2em minmax(0, 1fr); align-items: center; gap: 12px"),
                themedRule(e("row") + " dt", "color: \(token(.muted)); font-size: .9rem; font-variant-numeric: tabular-nums; white-space: nowrap"),
                themedRule(e("row") + " dd", "display: grid; grid-template-columns: minmax(0, 1fr) 2.4em; align-items: center; gap: 12px; margin: 0"),
                themedRule(e("track"), "display: block; height: 8px; overflow: hidden; border-radius: \(themeValue(.radius(.pill))); background: \(token(.bar_track))"),
                themedRule(e("fill"), "display: block; width: \(token(.share)); height: 100%; border-radius: inherit; background: \(token(.bar))"),
                themedRule(e("n"), "color: \(token(.muted)); font-size: .9rem; font-variant-numeric: tabular-nums; text-align: right"),
            ],
            media: [
                CSS.media("(max-width: 640px)", themedRule("." + block, "grid-template-columns: minmax(0, 1fr)")),
            ]
        )
    }

    public static var script: JSScript {
        JSSource(source).as_inline_script()
    }

    static let source = #"""
(() => {
  const lang = document.documentElement.lang || navigator.language || 'nl';
  let format;
  try { format = new Intl.RelativeTimeFormat(lang, { numeric: 'auto' }); } catch (_) { return; }
  document.querySelectorAll('time[data-relative]').forEach((time) => {
    const then = new Date(time.getAttribute('datetime'));
    if (isNaN(then)) return;
    const days = Math.round((then - new Date()) / 86400000);
    if (days > 0 || days < -365) return;
    const text = days > -14 ? format.format(days, 'day')
      : days > -60 ? format.format(Math.round(days / 7), 'week')
      : format.format(Math.round(days / 30), 'month');
    time.title = time.textContent;
    time.textContent = text;
  });
})();
"""#
}
