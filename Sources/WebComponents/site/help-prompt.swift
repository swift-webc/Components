import CSS
import Constructors
import HTML

/// A short line offering help, with a link to the help page: "Need help?
/// Go to our help page". `sticky` keeps it at the bottom of the viewport
/// while its container scrolls past.
public struct HelpPrompt:
    ReusableComponent,
    Sendable
{
    public static let block = "wc-help"

    public let text: String
    public let linkText: String
    public let href: String
    public let sticky: Bool
    public let opensInNewTab: Bool
    public let id: String?

    public init(
        text: String,
        linkText: String,
        href: String,
        sticky: Bool = true,
        opensInNewTab: Bool = true,
        id: String? = nil
    ) {
        self.text = text
        self.linkText = linkText
        self.href = href
        self.sticky = sticky
        self.opensInNewTab = opensInNewTab
        self.id = id
    }

    public var nodes: ReusableComponentNodes {
        .body([element], stylesheets: [Self.stylesheet()])
    }

    public var element: any HTMLNode {
        let block = Self.block
        var wrapper: HTMLAttribute = ["class": "\(block)-slot"]
        if let id { wrapper.merge(["id": id]) }

        let link: HTMLAttribute = opensInNewTab
            ? ["class": "\(block)__link", "target": "_blank", "rel": "noopener noreferrer"]
            : ["class": "\(block)__link"]

        return HTML.div(wrapper) {
            HTML.aside(["class": sticky ? "\(block) \(block)--sticky" : block, "aria-label": text]) {
                HTML.p(["class": "\(block)__text"]) {
                    HTML.text(text + " ")
                    HTML.a(href, link) {
                        HTML.text(linkText)
                    }
                }
            }
        }
    }

    /// On the theme tokens; `--wc-help-*` adjust it.
    public static func stylesheet() -> CSSStyleSheet {
        func token(_ key: CSSTheme.Key) -> String {
            CSSTheme.value(key).description
        }

        func rule(
            _ selector: String,
            _ declarations: [(String, String)]
        ) -> CSSRule {
            CSS.rule(selector, declarations.map { CSS.decl($0.0, .raw($0.1)) })
        }

        let accent = token(.color(.accent))

        return CSSStyleSheet(
            rules: [
                rule(".\(block)-slot", [
                    ("margin", "\(token(.space(.m))) 0 \(token(.space(.xxl)))"),
                    ("min-height", "44px"),
                ]),
                rule(".\(block)", [
                    ("display", "flex"),
                    ("justify-content", "center"),
                    ("align-items", "center"),
                    ("padding", "\(token(.space(.s))) \(token(.space(.m)))"),
                    ("background", "var(--wc-help-surface, \(token(.color(.surface_raised))))"),
                    ("color", token(.color(.text))),
                    ("border", "1px solid \(token(.color(.border_subtle)))"),
                    ("border-radius", token(.radius(.l))),
                    ("box-shadow", token(.shadow(.medium))),
                    ("animation", "wc-help-in \(token(.duration(.normal))) \(token(.easing)) both"),
                ]),
                rule(".\(block)--sticky", [
                    ("position", "sticky"),
                    ("bottom", token(.space(.s))),
                    ("z-index", "100"),
                ]),
                rule(".\(block)__text", [
                    ("margin", "0"),
                    ("text-align", "center"),
                    ("font-size", token(.size(.s))),
                    ("font-weight", "500"),
                    ("line-height", "1.35"),
                ]),
                rule(".\(block)__link", [
                    ("display", "inline-block"),
                    ("margin-left", token(.space(.xs))),
                    ("padding", "\(token(.space(.xs))) \(token(.space(.s)))"),
                    ("border-radius", token(.radius(.pill))),
                    ("white-space", "nowrap"),
                    ("font-weight", "600"),
                    ("text-decoration", "none"),
                    ("color", accent),
                    ("background", "color-mix(in srgb, \(accent) 8%, transparent)"),
                    ("border", "1px solid color-mix(in srgb, \(accent) 28%, transparent)"),
                ]),
                rule(".\(block)__link:hover", [
                    ("background", "color-mix(in srgb, \(accent) 14%, transparent)"),
                ]),
                rule(".\(block)__link:focus-visible", [
                    ("outline", "2px solid \(token(.color(.focus)))"),
                    ("outline-offset", "2px"),
                ]),
            ],
            media: [
                CSS.media(
                    "(prefers-reduced-motion: reduce)",
                    rule(".\(block)", [("animation", "none")])
                ),
            ],
            keyframes: [
                CSSKeyframes(
                    name: "wc-help-in",
                    steps: [
                        .init(selector: "from", declarations: [
                            CSS.decl("opacity", "0"),
                            CSS.decl("transform", "translateY(6px)"),
                        ]),
                        .init(selector: "to", declarations: [
                            CSS.decl("opacity", "1"),
                            CSS.decl("transform", "none"),
                        ]),
                    ]
                ),
            ]
        )
    }
}
