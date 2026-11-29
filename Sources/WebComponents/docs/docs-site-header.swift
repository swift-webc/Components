import Constructors
import HTML

public extension DocsSite {
    /// A docs site's global header: the brand (mark, title, subtitle and an
    /// optional release row), optional navigation links, and the actions
    /// (theme toggle, menu button). Classes are BEM on `block`
    /// (`<prefix>-docs-header`), so each site styles its own.
    struct Header:
        ReusableComponent,
        Sendable
    {
        public enum Mark:
            Sendable
        {
            /// Text in a `__mark` span.
            case text(String)
            /// An image badge with a text fallback.
            case badge(url: String?, fallback: String)
        }

        /// The version, maturity and lifecycle labels after the subtitle.
        public struct Release:
            Sendable
        {
            public var version: String?
            public var notesHref: String?
            /// The version's accessible label, given the version.
            public var versionLabel: @Sendable (String) -> String
            public var maturity: String?
            public var lifecycle: String?

            public init(
                version: String? = nil,
                notesHref: String? = nil,
                versionLabel: @escaping @Sendable (String) -> String = { "Version \($0)" },
                maturity: String? = nil,
                lifecycle: String? = nil
            ) {
                self.version = version
                self.notesHref = notesHref
                self.versionLabel = versionLabel
                self.maturity = maturity
                self.lifecycle = lifecycle
            }
        }

        public struct Link:
            Sendable
        {
            public var href: String
            public var label: String
            /// Replaces the default `__link` class.
            public var className: String?
            /// Opens in a new tab, with the `__link--external` modifier.
            public var external: Bool

            public init(
                href: String,
                label: String,
                className: String? = nil,
                external: Bool = false
            ) {
                self.href = href
                self.label = label
                self.className = className
                self.external = external
            }
        }

        public struct Navigation:
            Sendable
        {
            public var ariaLabel: String
            public var links: [Link]

            public init(
                ariaLabel: String,
                links: [Link]
            ) {
                self.ariaLabel = ariaLabel
                self.links = links
            }
        }

        public enum Menu:
            Sendable
        {
            /// `DocsMobileMenuButton` opening the navigation drawer.
            case drawer(targetID: String, ariaLabel: String)
            /// A three-line button toggling the table of contents.
            case contents(targetID: String, ariaLabel: String)
        }

        public var block: String
        public var homeHref: String
        /// The brand link's accessible label.
        public var brandLabel: String?
        public var mark: Mark
        public var title: String
        public var subtitle: String
        /// With a release, the subtitle sits in a `__subtitle-row` with it.
        public var release: Release?
        public var navigation: Navigation?
        public var menu: Menu
        public var lexicon: DocsLexicon

        public init(
            block: String,
            homeHref: String = "/",
            brandLabel: String? = nil,
            mark: Mark,
            title: String,
            subtitle: String,
            release: Release? = nil,
            navigation: Navigation? = nil,
            menu: Menu,
            lexicon: DocsLexicon = .english
        ) {
            self.block = block
            self.homeHref = homeHref
            self.brandLabel = brandLabel
            self.mark = mark
            self.title = title
            self.subtitle = subtitle
            self.release = release
            self.navigation = navigation
            self.menu = menu
            self.lexicon = lexicon
        }

        public var nodes: ReusableComponentNodes {
            .body([element])
        }

        public var element: any HTMLNode {
            HTML.header(["id": "global-header", "class": block]) {
                HTML.div(["class": "\(block)__inner"]) {
                    brand()

                    if let navigation {
                        HTML.nav(["class": "\(block)__nav", "aria-label": navigation.ariaLabel]) {
                            for link in navigation.links {
                                self.link(link)
                            }
                        }
                    }

                    HTML.div(["class": "\(block)__actions"]) {
                        DocsThemeToggle(
                            lexicon: lexicon,
                            includeStyles: false,
                            includeScript: false
                        ).nodes.body

                        menuButton()
                    }
                }
            }
        }

        // MARK: - Parts

        private func brand() -> any HTMLNode {
            let attributes: HTMLAttribute = brandLabel.map {
                ["class": "\(block)__brand", "aria-label": $0]
            } ?? ["class": "\(block)__brand"]

            return HTML.a(homeHref, attributes) {
                markNodes()

                HTML.span(["class": "\(block)__brand-text"]) {
                    HTML.span(["class": "\(block)__title"]) {
                        HTML.text(title)
                    }

                    subtitleNodes()
                }
            }
        }

        private func markNodes() -> HTMLFragment {
            switch mark {
            case .text(let text):
                return [
                    HTML.span(["class": "\(block)__mark"]) {
                        HTML.text(text)
                    },
                ]
            case .badge(let url, let fallback):
                return DocsBrandBadge(
                    markURL: url,
                    fallbackText: fallback,
                    accessibilityLabel: nil,
                    includeStyles: false
                ).nodes.body
            }
        }

        private func subtitleNodes() -> any HTMLNode {
            let subtitle = HTML.span(["class": "\(block)__subtitle"]) {
                HTML.text(self.subtitle)
            }

            guard let release else {
                return subtitle
            }

            var row: HTMLFragment = [subtitle]

            if let version = release.version {
                let attributes: HTMLAttribute = [
                    "class": "\(block)__version",
                    "aria-label": release.versionLabel(version),
                ]

                if let href = release.notesHref, !href.isEmpty {
                    row.append(HTML.a(href, attributes) { HTML.text(version) })
                } else {
                    row.append(HTML.span(attributes) { HTML.text(version) })
                }
            }

            for (label, kind) in [(release.maturity, "maturity"), (release.lifecycle, "lifecycle")] {
                guard let label else { continue }
                row.append(
                    HTML.span(
                        [
                            "class": "\(block)__release-badge \(block)__release-badge--\(kind)",
                            "aria-label": label,
                        ]
                    ) {
                        HTML.text(label)
                    }
                )
            }

            return HTML.span(["class": "\(block)__subtitle-row"]) { row }
        }

        private func link(
            _ link: Link
        ) -> any HTMLNode {
            let className = link.className ?? "\(block)__link"

            guard link.external else {
                return HTML.a(link.href, ["class": className]) {
                    HTML.text(link.label)
                }
            }

            return HTML.a(
                link.href,
                [
                    "class": "\(className) \(block)__link--external",
                    "target": "_blank",
                    "rel": "noopener noreferrer",
                ]
            ) {
                HTML.text(link.label)
            }
        }

        private func menuButton() -> HTMLFragment {
            switch menu {
            case .drawer(let targetID, let ariaLabel):
                return DocsMobileMenuButton(
                    targetID: targetID,
                    ariaLabel: ariaLabel,
                    className: "\(block)__menu",
                    includeStyles: false
                ).nodes.body

            case .contents(let targetID, let ariaLabel):
                return [
                    HTML.button(
                        [
                            "id": "menu-btn",
                            "class": "menu-btn \(block)__menu",
                            "type": "button",
                            "aria-controls": targetID,
                            "aria-expanded": "false",
                            "aria-label": ariaLabel,
                        ]
                    ) {
                        HTML.span(["class": "\(block)__menu-line"]) {}
                        HTML.span(["class": "\(block)__menu-line"]) {}
                        HTML.span(["class": "\(block)__menu-line"]) {}
                    },
                ]
            }
        }
    }
}
