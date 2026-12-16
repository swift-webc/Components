import Constructors
import CSS
import HTML

public struct DocsHoverCard: SelectableComponent {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-docs-hover-card"

    public let href: String
    public let label: HTMLFragment
    public let title: String
    public let summary: HTMLFragment
    public let thumbnail: String?
    public let zIndex: Int

    public init(
        href: String,
        label: HTMLFragment,
        title: String,
        summary: HTMLFragment,
        thumbnail: String? = nil,
        zIndex: Int = 1000
    ) {
        self.href = href
        self.label = label
        self.title = title
        self.summary = summary
        self.thumbnail = thumbnail
        self.zIndex = zIndex
    }

    public init(
        item: DocsItem,
        label: HTMLFragment? = nil,
        thumbnail: String? = nil,
        zIndex: Int = 1000
    ) {
        self.init(
            href: item.href,
            label: label ?? [HTML.text(item.title)],
            title: item.title,
            summary: [HTML.text(item.summary)],
            thumbnail: thumbnail,
            zIndex: zIndex
        )
    }

    public var nodes: ReusableComponentNodes {
        .body(
            [
                HTML.span(["class": Self.block]) {
                    HTML.a(href, ["class": "\(Self.block)__link"]) {
                        label
                    }

                    HTML.span(["class": "\(Self.block)__card"]) {
                        if let thumbnail {
                            HTML.img(
                                src: thumbnail,
                                alt: title,
                                ["class": "\(Self.block)__thumb"]
                            )
                        }

                        HTML.span(["class": "\(Self.block)__meta"]) {
                            HTML.span(["class": "\(Self.block)__title"]) {
                                HTML.text(title)
                            }

                            HTML.span(["class": "\(Self.block)__summary"]) {
                                summary
                            }
                        }
                    }
                }
            ],
            stylesheets: [Self.stylesheet(zIndex: zIndex)]
        )
    }

    public static func stylesheet(
        zIndex: Int = 1000
    ) -> CSSStyleSheet {
        PreviewRoles.inlineCard(
            root: "." + block,
            text: "summary",
            zIndex: zIndex
        )
    }
}
