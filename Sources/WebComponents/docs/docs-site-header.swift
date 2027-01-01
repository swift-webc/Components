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
        public var mark: Mark
        public var title: String
        public var subtitle: String
        /// With a release, the brand link and the release labels sit in
        /// a `__brand-group` (labels in `__release`).
        public var release: Release?
        public var navigation: Navigation?
        public var menu: Menu
        public var lexicon: DocsLexicon
        /// The theme's toggle (system, light, dark) in the actions; without
        /// one, the docs' own light/dark button (`DocsThemeToggle`).
        public var themeToggle: ThemeToggle?
        /// The site search, before the actions.
        public var search: Search?
        /// The bell (`CardNavigation.Notifications`), first in the actions:
        /// what needs attention and the collected technical problems. Its
        /// rules and runtime come with `nodes` (with `element` alone, add
        /// `CardNavigation.Notifications.stylesheet()` and `.script`).
        public var notifications: CardNavigation.Notifications?

        public init(
            block: String,
            homeHref: String = "/",
            mark: Mark,
            title: String,
            subtitle: String,
            release: Release? = nil,
            navigation: Navigation? = nil,
            menu: Menu,
            lexicon: DocsLexicon = .english,
            themeToggle: ThemeToggle? = nil,
            search: Search? = nil,
            notifications: CardNavigation.Notifications? = nil
        ) {
            self.notifications = notifications
            self.block = block
            self.homeHref = homeHref
            self.mark = mark
            self.title = title
            self.subtitle = subtitle
            self.release = release
            self.navigation = navigation
            self.menu = menu
            self.lexicon = lexicon
            self.themeToggle = themeToggle
            self.search = search
        }

        public var nodes: ReusableComponentNodes {
            guard notifications != nil else { return .body([element]) }
            return .body([element], stylesheets: [CardNavigation.Notifications.stylesheet(narrow: 641)], scripts: [CardNavigation.Notifications.script])
        }

        public var element: any HTMLNode {
            HTML.header(["id": "global-header", "class": block]) {
                HTML.div(["class": "\(block)__inner"]) {
                    brand()

                    // the chapter and minutes left, once the reader is past the hero
                    // (`DocsReadingProgressScript` fills it; empty elsewhere)
                    HTML.span(["class": "\(block)__now", "data-docs-reading-now": "", "aria-hidden": "true"]) {}

                    if let navigation {
                        HTML.nav(["class": "\(block)__nav", "aria-label": navigation.ariaLabel]) {
                            let (shown, rest) = placed(navigation.links)
                            for link in shown {
                                self.link(link)
                            }
                            if !rest.isEmpty {
                                HTML.el(.details, ["class": "\(block)__more"]) {
                                    HTML.el(.summary, ["class": "\(block)__link"]) { HTML.text(lexicon.more) }
                                    HTML.ul(["role": "list"]) {
                                        for link in rest { HTML.li { self.link(link) } }
                                    }
                                }
                            }
                        }
                    }

                    if let search {
                        search.element
                    }

                    HTML.div(["class": "\(block)__actions"]) {
                        if let notifications {
                            notifications.control(id: "\(block)-notifications")
                        }
                        if let themeToggle {
                            themeToggle.node()
                        } else {
                            DocsThemeToggle(
                                lexicon: lexicon,
                                includeStyles: false,
                                includeScript: false
                            ).nodes.body
                        }

                        menuButton()
                    }
                }
            }
        }

        // MARK: - Parts

        /// The links the bar has room for, and the rest for "More", by
        /// estimate at the narrowest bar that shows links (a 1201px window);
        /// the search at its smallest, the subtitle cut off.
        func placed(
            _ links: [Link]
        ) -> (shown: [Link], rest: [Link]) {
            func width(_ label: String) -> Double { LabelWidth.estimate(label, fontSize: 14.4) + 24 }
            func badge(_ label: String?) -> Double { label.map { LabelWidth.estimate($0, fontSize: 11) + 22 } ?? 0 }

            // the bar less its padding, its gaps and the theme toggle
            var room = 1140.0 - 20 - 48 - 100
            room -= 44 + LabelWidth.estimate(title, fontSize: 14.4)
            if let release { room -= badge(release.version) + badge(release.maturity) + badge(release.lifecycle) }
            if search != nil { room -= 150 }
            if notifications != nil { room -= 44 }

            guard links.reduce(0, { $0 + width($1.label) }) > room else { return (links, []) }

            room -= width(lexicon.more) + 12
            var count = 0
            for link in links {
                room -= width(link.label)
                guard room >= 0 else { break }
                count += 1
            }
            return (Array(links.prefix(count)), Array(links.dropFirst(count)))
        }

        /// The brand link holds the mark, title and subtitle and is named
        /// by them; the release (version link, badges) sits next to it in
        /// `__brand-group`, never inside it (no link in a link).
        private func brand() -> any HTMLNode {
            let link = HTML.a(homeHref, ["class": "\(block)__brand"]) {
                markNodes()

                HTML.span(["class": "\(block)__brand-text"]) {
                    HTML.span(["class": "\(block)__title"]) {
                        HTML.text(title)
                    }

                    HTML.span(["class": "\(block)__subtitle"]) {
                        HTML.text(subtitle)
                    }
                }
            }

            let release = releaseNodes()
            guard !release.isEmpty else {
                return link
            }

            return HTML.div(["class": "\(block)__brand-group"]) {
                link
                HTML.span(["class": "\(block)__release"]) { release }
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

        private func releaseNodes() -> HTMLFragment {
            guard let release else {
                return []
            }

            var row: HTMLFragment = []

            if let version = release.version {
                // the visible version is in the name: "Documentatieversie 1.2"
                let attributes: HTMLAttribute = [
                    "class": "\(block)__version",
                    "aria-label": release.versionLabel(version),
                ]

                if let href = release.notesHref, !href.isEmpty {
                    row.append(HTML.a(href, attributes) { HTML.text(version) })
                } else {
                    row.append(HTML.span(["class": "\(block)__version"]) { HTML.text(version) })
                }
            }

            for (label, kind) in [(release.maturity, "maturity"), (release.lifecycle, "lifecycle")] {
                guard let label else { continue }
                row.append(
                    HTML.span(
                        [
                            "class": "\(block)__release-badge \(block)__release-badge--\(kind)",
                        ]
                    ) {
                        HTML.text(label)
                    }
                )
            }

            return row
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
