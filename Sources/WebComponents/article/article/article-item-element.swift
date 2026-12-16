import HTML
import CSS
import Constructors

public enum ArticleHoverCardNamespace {}

/// A term in running text whose definition opens above it on hover or
/// focus. Its colours come from the theme (`PreviewRoles`).
public struct ArticleHoverCard: SelectableComponent {
    public typealias SelectorNamespace = ArticleHoverCardNamespace

    public static let block = "hoverref"

    public let href: String
    public let label: HTMLFragment
    public let title: String
    public let definition: @Sendable () -> HTMLFragment
    public let thumbnail_src: String?
    public let z_index: Int

    public init(
        href: String,
        label: HTMLFragment,
        title: String,
        definition: @escaping @Sendable () -> HTMLFragment,
        thumbnail_src: String? = nil,
        z_index: Int = 1000
    ) {
        self.href = href
        self.label = label
        self.title = title
        self.definition = definition
        self.thumbnail_src = thumbnail_src
        self.z_index = z_index
    }

    public var nodes: ReusableComponentNodes {
        let s = selectors

        return .body(
            [
                HTML.span(
                    HTMLAttribute.class(s.root)
                ) {
                    HTML.a(
                        href,
                        HTMLAttribute.class(s.element("link"))
                    ) {
                        label
                    }

                    HTML.span(
                        HTMLAttribute.class(s.element("card"))
                    ) {
                        if let thumb = thumbnail_src {
                            HTML.img(
                                src: thumb,
                                alt: title,
                                HTMLAttribute.class(s.element("thumb"))
                            )
                        }

                        HTML.span(
                            HTMLAttribute.class(s.element("meta"))
                        ) {
                            HTML.span(
                                HTMLAttribute.class(s.element("title"))
                            ) {
                                HTML.text(title)
                            }

                            HTML.span(
                                HTMLAttribute.class(s.element("def"))
                            ) {
                                definition()
                            }
                        }
                    }
                }
            ],
            stylesheets: [
                PreviewRoles.inlineCard(
                    root: "." + Self.block,
                    text: "def",
                    zIndex: z_index
                )
            ]
        )
    }

    public func node() -> any HTMLNode {
        nodes.body[0]
    }

    public func sheet() -> CSSStyleSheet {
        nodes.stylesheets[0]
    }
}
