import Constructors
import CSS
import HTML
import References

/// A research lineage as a static timeline: an inline SVG strip (lanes, nodes, routes
/// from `ReferenceLineage.layout()`) beside one row per work, oldest first. Each row
/// links to the work's bibliography anchor and names how it relates to earlier works.
/// No script; rows have a fixed height so the SVG and the list line up.
public struct DocsReferenceLineage: ReusableComponent, Sendable {
    public static let block = "wc-docs-reference-lineage"

    public let lineage: ReferenceLineage
    public let linkLabels: [ReferenceLinkKind: String]
    /// Page that holds the bibliography; empty for the same page (`#ref-<id>`).
    public let referencePage: String
    public let includeStyles: Bool

    static let rowHeight = 64
    static let laneWidth = 22
    static let inset = 12

    public init(
        _ lineage: ReferenceLineage,
        linkLabels: [ReferenceLinkKind: String] = [:],
        referencePage: String = "",
        includeStyles: Bool = true
    ) {
        self.lineage = lineage
        self.linkLabels = linkLabels
        self.referencePage = referencePage
        self.includeStyles = includeStyles
    }

    public var nodes: ReusableComponentNodes {
        get throws {
            let layout = try lineage.layout()

            return .body(
                [
                    HTMLElement(
                        .figure,
                        attrs: [
                            "class": Self.block,
                            "id": "lineage-\(lineage.id)",
                        ],
                        children: [
                            caption(),
                            HTMLElement(
                                .div,
                                attrs: ["class": "\(Self.block)__body"],
                                children: [
                                    graph(layout),
                                    rows(layout),
                                ]
                            ),
                        ]
                    ),
                ],
                stylesheets: includeStyles ? [Self.stylesheet()] : []
            )
        }
    }

    // MARK: - Parts

    private func caption() -> any HTMLNode {
        var children: [any HTMLNode] = [
            HTMLElement(
                .span,
                attrs: ["class": "\(Self.block)__title"],
                children: [HTML.text(lineage.title)]
            ),
        ]

        if let summary = lineage.summary {
            children.append(
                HTMLElement(
                    .span,
                    attrs: ["class": "\(Self.block)__summary"],
                    children: [HTML.text(summary)]
                )
            )
        }

        return HTMLElement(
            .figcaption,
            attrs: ["class": "\(Self.block)__caption"],
            children: children
        )
    }

    private func graph(
        _ layout: ReferenceLineageLayout
    ) -> any HTMLNode {
        let width = Self.inset * 2 + max(layout.laneCount - 1, 0) * Self.laneWidth
        let height = layout.rows.count * Self.rowHeight

        func x(_ lane: Int) -> Int { Self.inset + lane * Self.laneWidth }
        func y(_ row: Int) -> Int { row * Self.rowHeight + Self.rowHeight / 2 }

        var shapes: [any HTMLNode] = layout.routes.map { route in
            let d = route.points.enumerated().map { index, point in
                "\(index == 0 ? "M" : "L")\(x(point.lane)) \(y(point.row))"
            }
            .joined(separator: " ")

            return HTMLElement(
                .path,
                attrs: [
                    "class": "\(Self.block)__route \(Self.block)__route--\(route.link.kind.rawValue) \(Self.block)__route--\(Self.basisClass(route.link.basis))",
                    "d": d,
                ]
            )
        }

        shapes += layout.rows.enumerated().map { row, entry in
            HTMLElement(
                .circle,
                attrs: [
                    "class": "\(Self.block)__node",
                    "cx": "\(x(entry.lane))",
                    "cy": "\(y(row))",
                    "r": "5",
                ]
            )
        }

        return HTMLElement(
            .svg,
            attrs: [
                "class": "\(Self.block)__graph",
                "viewBox": "0 0 \(width) \(height)",
                "width": "\(width)",
                "height": "\(height)",
                "aria-hidden": "true",
                "focusable": "false",
            ],
            children: shapes
        )
    }

    private func rows(
        _ layout: ReferenceLineageLayout
    ) -> any HTMLNode {
        HTMLElement(
            .ol,
            attrs: ["class": "\(Self.block)__rows"],
            children: layout.rows.map(row)
        )
    }

    private func row(
        _ entry: ReferenceLineageLayout.Row
    ) -> any HTMLNode {
        let data = entry.reference.data

        var head: [any HTMLNode] = [
            HTMLElement(
                .a,
                attrs: [
                    "class": "\(Self.block)__cite",
                    "href": href(entry.reference),
                ],
                children: [HTML.text(data.shortCitation)]
            ),
        ]

        head += entry.links.map { link in
            var attrs: HTMLAttribute = [
                "class": "\(Self.block)__link \(Self.block)__link--\(link.kind.rawValue) \(Self.block)__link--\(Self.basisClass(link.basis))",
                "href": href(link.earlier),
            ]

            if let title = Self.linkTitle(link) {
                attrs.merge(["title": title])
            }

            return HTMLElement(
                .a,
                attrs: attrs,
                children: [
                    HTML.text("\(label(link.kind)) \(link.earlier.data.shortCitation)"),
                ]
            )
        }

        return HTMLElement(
            .li,
            attrs: [
                "class": "\(Self.block)__row",
                "data-reference-id": entry.reference.public_name_or_id,
            ],
            children: [
                HTMLElement(
                    .span,
                    attrs: ["class": "\(Self.block)__head"],
                    children: head
                ),
                HTMLElement(
                    .span,
                    attrs: [
                        "class": "\(Self.block)__work",
                        "title": data.title,
                    ],
                    children: [HTML.text(data.title)]
                ),
            ]
        )
    }

    /// `citation`, `unverified` or `conceptual`: the class modifier for a link's basis.
    public static func basisClass(
        _ basis: ReferenceLinkBasis
    ) -> String {
        switch basis {
        case .citation:
            return "citation"
        case .unverified:
            return "unverified"
        case .conceptual:
            return "conceptual"
        }
    }

    /// The link's note and, for an exception, why it is not a checked citation.
    public static func linkTitle(
        _ link: ReferenceLink
    ) -> String? {
        let parts = [link.note, link.basis.reason].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " — ")
    }

    private func href(
        _ reference: any ReferenceProviding
    ) -> String {
        "\(referencePage)#ref-\(reference.public_name_or_id)"
    }

    private func label(
        _ kind: ReferenceLinkKind
    ) -> String {
        linkLabels[kind] ?? kind.label
    }

    // MARK: - Styles

    public static func stylesheet() -> CSSStyleSheet {
        CSSStyleSheet(
            rules: [
                CSS.rule(
                    ".\(block)",
                    CSS.decl("margin", "1.5rem 0"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color, currentColor))")
                ),
                CSS.rule(
                    ".\(block)__caption",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", ".25rem"),
                    CSS.decl("margin-bottom", ".75rem")
                ),
                CSS.rule(
                    ".\(block)__title",
                    CSS.decl("font-weight", "700")
                ),
                CSS.rule(
                    ".\(block)__summary",
                    CSS.decl("font-size", ".9rem"),
                    CSS.decl("color", "color-mix(in srgb, var(--wc-color-text, var(--text-color, currentColor)) 55%, transparent)")
                ),
                CSS.rule(
                    ".\(block)__body",
                    CSS.decl("display", "grid"),
                    CSS.decl("grid-template-columns", "auto minmax(0, 1fr)"),
                    CSS.decl("column-gap", ".5rem"),
                    CSS.decl("align-items", "start")
                ),
                CSS.rule(
                    ".\(block)__graph",
                    CSS.decl("display", "block"),
                    CSS.decl("overflow", "visible")
                ),
                CSS.rule(
                    ".\(block)__route",
                    CSS.decl("fill", "none"),
                    CSS.decl("stroke", "currentColor"),
                    CSS.decl("stroke-opacity", ".45"),
                    CSS.decl("stroke-width", "2"),
                    CSS.decl("stroke-linejoin", "round"),
                    CSS.decl("stroke-linecap", "round")
                ),
                CSS.rule(
                    ".\(block)__route--updates",
                    CSS.decl("stroke-opacity", ".8"),
                    CSS.decl("stroke-width", "3")
                ),
                CSS.rule(
                    ".\(block)__route--tests",
                    CSS.decl("stroke-dasharray", "2 4")
                ),
                CSS.rule(
                    ".\(block)__route--challenges, .\(block)__route--fails_to_replicate",
                    CSS.decl("stroke-dasharray", "7 4"),
                    CSS.decl("stroke", "var(--wc-docs-lineage-contrary, #c2410c)"),
                    CSS.decl("stroke-opacity", ".85")
                ),
                CSS.rule(
                    ".\(block)__route--conceptual",
                    CSS.decl("stroke-opacity", ".22")
                ),
                CSS.rule(
                    ".\(block)__link--conceptual",
                    CSS.decl("background", "transparent"),
                    CSS.decl("font-style", "italic"),
                    CSS.decl("box-shadow", "inset 0 0 0 1px color-mix(in srgb, var(--wc-color-text, var(--text-color, currentColor)) 30%, transparent)")
                ),
                CSS.rule(
                    ".\(block)__link--unverified::after",
                    CSS.decl("content", "\" ?\""),
                    CSS.decl("opacity", ".6")
                ),
                CSS.rule(
                    ".\(block)__node",
                    CSS.decl("fill", "var(--wc-color-surface, var(--background-color, Canvas))"),
                    CSS.decl("stroke", "currentColor"),
                    CSS.decl("stroke-width", "2")
                ),
                CSS.rule(
                    ".\(block)__rows",
                    CSS.decl("list-style", "none"),
                    CSS.decl("margin", "0"),
                    CSS.decl("padding", "0"),
                    CSS.decl("min-width", "0")
                ),
                CSS.rule(
                    ".\(block)__row",
                    CSS.decl("height", "\(rowHeight)px"),
                    CSS.decl("display", "flex"),
                    CSS.decl("flex-direction", "column"),
                    CSS.decl("justify-content", "center"),
                    CSS.decl("gap", ".15rem"),
                    CSS.decl("min-width", "0")
                ),
                CSS.rule(
                    ".\(block)__head",
                    CSS.decl("display", "flex"),
                    CSS.decl("flex-wrap", "nowrap"),
                    CSS.decl("gap", ".4rem"),
                    CSS.decl("align-items", "baseline"),
                    CSS.decl("overflow", "hidden"),
                    CSS.decl("white-space", "nowrap")
                ),
                CSS.rule(
                    ".\(block)__cite",
                    CSS.decl("font-weight", "650"),
                    CSS.decl("color", "inherit"),
                    CSS.decl("text-decoration", "none"),
                    CSS.decl("flex", "0 0 auto")
                ),
                CSS.rule(
                    ".\(block)__cite:hover, .\(block)__link:hover",
                    CSS.decl("text-decoration", "underline")
                ),
                CSS.rule(
                    ".\(block)__link",
                    CSS.decl("font-size", ".78rem"),
                    CSS.decl("padding", ".05rem .45rem"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("color", "inherit"),
                    CSS.decl("text-decoration", "none"),
                    CSS.decl("background", "color-mix(in srgb, var(--wc-color-text, var(--text-color, currentColor)) 8%, transparent)"),
                    CSS.decl("flex", "0 1 auto"),
                    CSS.decl("overflow", "hidden"),
                    CSS.decl("text-overflow", "ellipsis")
                ),
                CSS.rule(
                    ".\(block)__link--challenges, .\(block)__link--fails_to_replicate",
                    CSS.decl("background", "color-mix(in srgb, var(--wc-docs-lineage-contrary, #c2410c) 16%, transparent)")
                ),
                CSS.rule(
                    ".\(block)__work",
                    CSS.decl("font-size", ".85rem"),
                    CSS.decl("color", "color-mix(in srgb, var(--wc-color-text, var(--text-color, currentColor)) 55%, transparent)"),
                    CSS.decl("overflow", "hidden"),
                    CSS.decl("text-overflow", "ellipsis"),
                    CSS.decl("white-space", "nowrap")
                ),
            ]
        )
    }
}
