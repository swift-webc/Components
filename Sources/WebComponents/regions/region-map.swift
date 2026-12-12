import CSS
import Constructors
import DSL
import Foundation
import HTML
import JS

/// A region as inline SVG, drawn from geometry in longitude and latitude:
/// its areas (municipalities), the outline, an optional focus circle (the
/// core area around a place), and the places as dots with labels.
///
/// Every colour is a token on the theme: the land is the soft surface, the
/// highlighted areas brand-soft, the outline the border, dots in the text
/// colour, the focus in brand. A place lights up (`data-active`) when it or
/// a `PlaceList` chip with the same name is pointed at or focused.
public struct RegionMap: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-region-map"

    public enum Token: String, CaseIterable, Sendable {
        case land
        case land_edge = "land-edge"
        case outline
        case area
        case area_edge = "area-edge"
        case focus
        case dot
        case dot_core = "dot-core"
        case dot_active = "dot-active"
        case label
        case label_core = "label-core"
        case halo
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .land: return .role(.color(.surface_soft))
        case .land_edge: return .role(.color(.surface))
        case .outline: return .role(.color(.border))
        case .area: return .role(.color(.brand_soft))
        case .area_edge: return .role(.color(.brand))
        case .focus: return .role(.color(.brand))
        case .dot: return .role(.color(.text))
        case .dot_core: return .role(.color(.brand))
        case .dot_active: return .role(.color(.brand))
        case .label: return .role(.color(.text_muted))
        case .label_core: return .role(.color(.text))
        case .halo: return .role(.color(.surface))
        }
    }

    /// `[longitude, latitude]` points, closed.
    public typealias Ring = [[Double]]

    public struct Area: Sendable, Hashable {
        public let name: String
        public let shape: [Ring]
        public let highlighted: Bool

        public init(
            name: String,
            shape: [Ring],
            highlighted: Bool = false
        ) {
            self.name = name
            self.shape = shape
            self.highlighted = highlighted
        }
    }

    public struct Place: Sendable, Hashable {
        public enum Emphasis: String, Sendable, Hashable {
            /// The place the region centres on.
            case core
            /// A place in the focus area.
            case near
            case normal
        }

        public let name: String
        public let lon: Double
        public let lat: Double
        public let emphasis: Emphasis
        /// Labels crowd inside a small focus area: leave those to a list.
        public let labeled: Bool

        public init(
            name: String,
            lon: Double,
            lat: Double,
            emphasis: Emphasis = .normal,
            labeled: Bool = true
        ) {
            self.name = name
            self.lon = lon
            self.lat = lat
            self.emphasis = emphasis
            self.labeled = labeled
        }
    }

    /// A circle around a point: the core area.
    public struct Focus: Sendable, Hashable {
        public let lon: Double
        public let lat: Double
        public let radiusKm: Double

        public init(
            lon: Double,
            lat: Double,
            radiusKm: Double
        ) {
            self.lon = lon
            self.lat = lat
            self.radiusKm = radiusKm
        }
    }

    public let title: String
    public let summary: String
    public let outline: [Ring]
    public let areas: [Area]
    public let places: [Place]
    public let focus: Focus?
    /// Prefix of the ids inside the drawing (unique per page).
    public let id: String
    /// The drawing's width in viewBox units; the height follows the region.
    public let width: Double

    public init(
        title: String,
        summary: String,
        outline: [Ring],
        areas: [Area] = [],
        places: [Place] = [],
        focus: Focus? = nil,
        id: String = "wc-region-map",
        width: Double = 360
    ) {
        self.title = title
        self.summary = summary
        self.outline = outline
        self.areas = areas
        self.places = places
        self.focus = focus
        self.id = id
        self.width = width
    }

    public static func element(
        _ name: String
    ) -> String {
        block + "__" + name
    }

    static let margin = 14.0

    /// An equirectangular projection around the region's middle latitude:
    /// accurate enough for a province.
    struct Projection {
        let minLon: Double
        let maxLat: Double
        let scale: Double
        let lonFactor: Double
        let height: Double

        init(
            _ outline: [Ring],
            width: Double
        ) {
            let points = outline.flatMap { $0 }.filter { $0.count == 2 }
            let lons = points.map { $0[0] }
            let lats = points.map { $0[1] }
            let minLat = lats.min() ?? 0
            maxLat = lats.max() ?? 0
            minLon = lons.min() ?? 0
            lonFactor = cos((minLat + maxLat) / 2 * Double.pi / 180)
            let spanX = ((lons.max() ?? 0) - minLon) * lonFactor
            scale = (width - 2 * RegionMap.margin) / max(spanX, 0.0001)
            height = (maxLat - minLat) * scale + 2 * RegionMap.margin
        }

        func point(
            lon: Double,
            lat: Double
        ) -> (x: Double, y: Double) {
            (RegionMap.margin + (lon - minLon) * lonFactor * scale, RegionMap.margin + (maxLat - lat) * scale)
        }

        /// Kilometres to viewBox units (1° latitude ≈ 111.2 km).
        func length(
            km: Double
        ) -> Double {
            km / 111.2 * scale
        }

        func path(
            _ rings: [Ring]
        ) -> String {
            rings.map { ring in
                ring.enumerated().map { index, coordinate in
                    let p = point(lon: coordinate[0], lat: coordinate[1])
                    return (index == 0 ? "M" : "L") + RegionMap.format(p.x) + " " + RegionMap.format(p.y)
                }.joined() + "Z"
            }.joined()
        }
    }

    static func format(
        _ value: Double
    ) -> String {
        String(format: "%.1f", value)
    }

    public var nodes: ReusableComponentNodes {
        .body([node()], stylesheets: [Self.css()], scripts: [PlaceList.linkScript])
    }

    public func node() -> any HTMLNode {
        let e = Self.element
        let projection = Projection(outline, width: width)
        let titleID = id + "-title"
        let summaryID = id + "-summary"
        let landID = id + "-land"
        let land = areas.filter { !$0.highlighted }
        let highlighted = areas.filter(\.highlighted)

        func areaPath(
            _ area: Area,
            _ className: String
        ) -> any HTMLNode {
            HTMLElement(.path, attrs: ["class": className, "d": projection.path(area.shape)], children: [
                HTMLElement(.title, attrs: [:], children: [HTML.text(area.name)]),
            ])
        }

        // Painted bottom to top, so every edge is drawn the same way:
        // the land; the focus tint on the land only; the province's
        // outline; the highlighted areas as one shape (a wide edge under
        // their fills, so only its outer half shows, around the whole
        // shape); their fills with light borders between them; the
        // focus circle's dashed line; the places.
        var children: [any HTMLNode] = [
            HTMLElement(.title, attrs: ["id": titleID], children: [HTML.text(title)]),
            HTMLElement(.desc, attrs: ["id": summaryID], children: [HTML.text(summary)]),
            HTMLElement(.defs, attrs: [:], children: [
                HTMLElement(.clipPath, attrs: ["id": landID], children: [
                    HTMLElement(.path, attrs: ["d": projection.path(outline)], children: []),
                ]),
            ]),
            HTMLElement(.g, attrs: ["class": e("areas")], children: land.map { areaPath($0, e("area")) }),
        ]
        let circle = focus.map { focus -> (x: String, y: String, r: String) in
            let center = projection.point(lon: focus.lon, lat: focus.lat)
            return (Self.format(center.x), Self.format(center.y), Self.format(projection.length(km: focus.radiusKm)))
        }
        if let circle {
            children.append(HTMLElement(.circle, attrs: ["class": e("reach"), "cx": circle.x, "cy": circle.y, "r": circle.r, "clip-path": "url(#\(landID))"], children: []))
        }
        children.append(HTMLElement(.path, attrs: ["class": e("outline"), "d": projection.path(outline)], children: []))
        if !highlighted.isEmpty {
            children.append(HTMLElement(.g, attrs: ["class": e("core-edge"), "aria-hidden": "true"], children: highlighted.map { area in
                HTMLElement(.path, attrs: ["d": projection.path(area.shape)], children: [])
            }))
            children.append(HTMLElement(.g, attrs: ["class": e("core")], children: highlighted.map { areaPath($0, "\(e("area")) \(e("area"))--highlighted") }))
        }
        if let circle {
            children.append(HTMLElement(.circle, attrs: ["class": e("focus"), "cx": circle.x, "cy": circle.y, "r": circle.r], children: []))
        }
        children.append(HTMLElement(.g, attrs: ["class": e("places")], children: places.map { place in
            let p = projection.point(lon: place.lon, lat: place.lat)
            let leftOfDot = p.x > width * 0.68
            var parts: [any HTMLNode] = [
                HTMLElement(.circle, attrs: [
                    "class": place.emphasis == .core ? "\(e("dot")) \(e("dot"))--core" : e("dot"),
                    "cx": Self.format(p.x),
                    "cy": Self.format(p.y),
                    "r": place.emphasis == .core ? "4.5" : "2.6",
                ], children: []),
                // a larger target for the pointer
                HTMLElement(.circle, attrs: ["class": e("hit"), "cx": Self.format(p.x), "cy": Self.format(p.y), "r": "9"], children: []),
                HTMLElement(.title, attrs: [:], children: [HTML.text(place.name)]),
            ]
            if place.labeled || place.emphasis == .core {
                parts.append(HTMLElement(.text, attrs: [
                    "class": place.emphasis == .core ? "\(e("label")) \(e("label"))--core" : e("label"),
                    "x": Self.format(p.x + (leftOfDot ? -7 : 7)),
                    "y": Self.format(p.y + 3.5),
                    "text-anchor": leftOfDot ? "end" : "start",
                ], children: [HTML.text(place.name)]))
            }
            return HTMLElement(.g, attrs: ["class": e("place"), "data-place": place.name], children: parts)
        }))

        return HTML.svg([
            "class": Self.block,
            "viewBox": "0 0 \(Self.format(width)) \(Self.format(projection.height))",
            "role": "img",
            "aria-labelledby": "\(titleID) \(summaryID)",
            "xmlns": "http://www.w3.org/2000/svg",
        ]) {
            children
        }
    }

    public static func css() -> CSSStyleSheet {
        func e(_ name: String) -> String { "." + element(name) }
        let fast = themeValue(.duration(.fast))

        return CSSStyleSheet(
            rules: [
                themedRule("." + block, "display: block; width: 100%; height: auto; overflow: visible"),
                themedRule(e("area"), "fill: \(token(.land)); stroke: \(token(.land_edge)); stroke-width: .8; stroke-linejoin: round; transition: fill \(fast) ease"),
                // between highlighted areas: thin borders in the land's edge colour; around them all: the core edge
                themedRule(e("area") + "--highlighted", "fill: \(token(.area)); stroke: color-mix(in oklab, \(token(.area_edge)) 30%, \(token(.area))); stroke-width: .7"),
                themedRule(e("area") + ":hover", "fill: color-mix(in oklab, \(token(.area)) 70%, \(token(.land)))"),
                themedRule(e("area") + "--highlighted:hover", "fill: color-mix(in oklab, \(token(.area)) 80%, \(token(.area_edge)))"),
                themedRule(e("core-edge") + " path", "fill: \(token(.area_edge)); stroke: \(token(.area_edge)); stroke-width: 3; stroke-linejoin: round"),
                themedRule(e("outline"), "fill: none; stroke: \(token(.outline)); stroke-width: 1.2; stroke-linejoin: round"),
                // the focus's reach: an even tint on the land around the core, under it
                themedRule(e("reach"), "fill: \(token(.focus)); fill-opacity: .08; stroke: none"),
                themedRule(e("focus"), "fill: none; stroke: \(token(.focus)); stroke-width: 1; stroke-dasharray: 3 4; stroke-opacity: .55"),
                themedRule(e("dot"), "fill: \(token(.dot)); stroke: \(token(.halo)); stroke-width: 1; transition: r \(fast) ease, fill \(fast) ease"),
                themedRule(e("dot") + "--core", "fill: \(token(.dot_core))"),
                themedRule(e("hit"), "fill: transparent; pointer-events: all"),
                themedRule(e("label"), "fill: \(token(.label)); font-size: 9.5px; font-weight: \(themeValue(.weight(.body))); paint-order: stroke; stroke: \(token(.halo)); stroke-width: 3px; stroke-linejoin: round; pointer-events: none"),
                themedRule(e("label") + "--core", "fill: \(token(.label_core)); font-size: 11px; font-weight: \(themeValue(.weight(.strong)))"),
                themedRule(e("place") + "[data-active] " + e("dot"), "fill: \(token(.dot_active)); r: 5"),
                themedRule(e("place") + "[data-active] " + e("label"), "fill: \(token(.label_core)); font-weight: \(themeValue(.weight(.strong)))"),
            ],
            media: [
                CSS.media("(prefers-reduced-motion: reduce)", themedRule("\(e("area")), \(e("dot"))", "transition: none")),
            ]
        )
    }
}
