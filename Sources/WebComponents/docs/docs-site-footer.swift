import Constructors
import CSS
import HTML

public extension DocsSite {
    /// A docs site's footer, as the main sites' (`CardNavigation.footer`):
    /// the name and a line about the docs, the link groups in columns, and
    /// a bottom row with the legal line, its links and the scheme control
    /// (the theme's toggle, embedded). Colours, radius and shadow from the
    /// theme.
    struct Footer: ReusableComponent, Sendable {
        public struct Link: Sendable {
            public var label: String
            public var href: String
            public var external: Bool

            public init(
                _ label: String,
                href: String,
                external: Bool = false
            ) {
                self.label = label
                self.href = href
                self.external = external
            }
        }

        public struct Group: Sendable {
            public var label: String
            public var links: [Link]

            public init(
                _ label: String,
                links: [Link]
            ) {
                self.label = label
                self.links = links
            }
        }

        public static let block = "wc-docs-footer"

        public var name: String
        public var text: String?
        public var groups: [Group]
        public var legal: String?
        public var links: [Link]
        public var themeToggle: ThemeToggle?

        public init(
            name: String,
            text: String? = nil,
            groups: [Group] = [],
            legal: String? = nil,
            links: [Link] = [],
            themeToggle: ThemeToggle? = nil
        ) {
            self.name = name
            self.text = text
            self.groups = groups
            self.legal = legal
            self.links = links
            self.themeToggle = themeToggle
        }

        public var nodes: ReusableComponentNodes {
            .init(
                body: [element],
                stylesheets: [Self.stylesheet()] + (themeToggle?.sheets ?? [])
            )
        }

        static func e(
            _ name: String
        ) -> String {
            block + "__" + name
        }

        public var element: any HTMLNode {
            let e = Self.e

            return HTML.el(.footer, ["class": Self.block]) {
                HTML.div(["class": e("in")]) {
                    HTML.div(["class": e("grid"), "data-groups": String(groups.count)]) {
                        HTML.div(["class": e("brand")]) {
                            HTML.p(["class": e("name")]) { HTML.text(name) }
                            if let text {
                                HTML.p(["class": e("text")]) { HTML.text(text) }
                            }
                        }
                        for group in groups {
                            HTML.div(["class": e("group")]) {
                                HTML.p(["class": e("label")]) { HTML.text(group.label) }
                                HTML.ul(["role": "list"]) {
                                    for link in group.links {
                                        HTML.li { anchor(link, className: e("link")) }
                                    }
                                }
                            }
                        }
                    }
                    HTML.div(["class": e("bottom")]) {
                        HTML.div(["class": e("start")]) {
                            if let legal {
                                HTML.p(["class": e("legal")]) { HTML.text(legal) }
                            }
                            if !links.isEmpty {
                                HTML.ul(["class": e("links"), "role": "list"]) {
                                    for link in links {
                                        HTML.li { anchor(link, className: e("small")) }
                                    }
                                }
                            }
                        }
                        if let themeToggle {
                            themeToggle.node()
                        }
                    }
                }
            }
        }

        private func anchor(
            _ link: Link,
            className: String
        ) -> any HTMLNode {
            var attrs: HTMLAttribute = ["class": className, "href": link.href]
            if link.external {
                attrs.merge(["rel": "noopener", "target": "_blank"])
            }
            return HTML.a(attrs) { HTML.text(link.label) }
        }

        public static func stylesheet() -> CSSStyleSheet {
            let e = { "." + Self.e($0) }
            let card = CSSTheme.value(.color(.surface_raised), legacy: "--surface-color").description
            let ink = CSSTheme.value(.color(.text), legacy: "--text-color").description
            let soft = CSSTheme.value(.color(.text_muted), legacy: "--muted-text-color").description
            let line = CSSTheme.value(.color(.border_subtle), legacy: "--border-color").description
            let radius = CSSTheme.value(.radius(.l)).description
            let shadow = CSSTheme.value(.shadow(.low)).description
            let gutter = CSSTheme.value(.layoutGutter).description
            let width = CSSTheme.value(.layoutWidth).description
            let label = "font-size: var(--wc-label-size, .72rem); font-weight: var(--wc-label-weight, 650); letter-spacing: var(--wc-label-tracking, .08em); text-transform: var(--wc-label-case, uppercase)"

            return CSSStyleSheet(
                rules: [
                    themedRule("." + block, "padding: clamp(32px, 6vw, 72px) \(gutter) calc(32px + env(safe-area-inset-bottom, 0px)); color: \(ink)"),
                    themedRule(e("in"), "max-width: \(width); margin: 0 auto; padding: clamp(24px, 3vw, 40px); background: \(card); border-radius: \(radius); box-shadow: \(shadow); box-sizing: border-box"),
                    themedRule(e("grid"), "display: grid; grid-template-columns: minmax(200px, 1.5fr) repeat(3, minmax(0, 1fr)); gap: 28px"),
                    themedRule(e("grid") + "[data-groups=\"1\"]", "grid-template-columns: minmax(200px, 1.5fr) minmax(0, 1fr)"),
                    themedRule(e("grid") + "[data-groups=\"2\"]", "grid-template-columns: minmax(200px, 1.5fr) repeat(2, minmax(0, 1fr))"),
                    themedRule(e("grid") + "[data-groups=\"4\"]", "grid-template-columns: minmax(200px, 1.5fr) repeat(4, minmax(0, 1fr))"),
                    themedRule(e("brand"), "display: grid; gap: 8px; align-content: start"),
                    themedRule(e("name"), "margin: 0; font-weight: var(--wc-weight-strong, 650); letter-spacing: -.01em"),
                    themedRule(e("text"), "margin: 0; max-width: 32ch; color: \(soft); font-size: .92rem; line-height: 1.5"),
                    themedRule(e("label"), "margin: 0 0 10px; color: \(soft); \(label)"),
                    themedRule(e("group") + " ul, " + e("links"), "margin: 0; padding: 0; list-style: none"),
                    themedRule(e("group") + " li + li", "margin-top: 6px"),
                    themedRule(e("link"), "color: \(ink); font-size: .95rem; text-decoration: none"),
                    themedRule(e("link") + ":hover, " + e("small") + ":hover", "text-decoration: underline; text-underline-offset: 3px"),
                    themedRule(e("bottom"), "display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 14px 24px; margin-top: 28px; padding-top: 18px; border-top: 1px solid \(line)"),
                    themedRule(e("start"), "display: flex; flex-wrap: wrap; align-items: center; gap: 6px 18px"),
                    themedRule(e("legal"), "margin: 0; color: \(soft); font-size: .85rem"),
                    themedRule(e("links"), "display: flex; flex-wrap: wrap; gap: 6px 16px"),
                    themedRule(e("small"), "color: \(soft); font-size: .85rem; text-decoration: none"),
                ],
                media: [
                    CSSMedia(
                        query: "(max-width: 900px)",
                        rules: [
                            themedRule(e("grid") + ", " + (1...4).map { e("grid") + "[data-groups=\"\($0)\"]" }.joined(separator: ", "), "grid-template-columns: repeat(2, minmax(0, 1fr))"),
                            themedRule(e("brand"), "grid-column: 1 / -1"),
                        ]
                    ),
                    CSSMedia(
                        query: "print",
                        rules: [themedRule("." + block, "display: none")]
                    ),
                ]
            )
        }
    }
}
