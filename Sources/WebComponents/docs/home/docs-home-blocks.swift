import CSS
import HTML
import JS

// The library's home blocks: plain values in, one section out.

public extension DocsHome {
    /// A site's own markup as a block.
    struct Fragment: DocsHomeBlock {
        public let content: HTMLFragment

        public init(
            _ content: HTMLFragment
        ) {
            self.content = content
        }

        public var isEmpty: Bool { content.isEmpty }

        public var element: any HTMLNode {
            HTML.div(["class": "\(DocsHome.block)__extra"]) { content }
        }
    }

    /// Blocks side by side where there is room. One that hides itself
    /// (`Resume`, with nothing to resume) leaves its place to the others.
    struct Strip: DocsHomeBlock {
        static let block = "wc-docs-home-strip"

        public let inner: [any DocsHomeBlock]

        public init(
            _ blocks: [any DocsHomeBlock]
        ) {
            self.inner = blocks.filter { !$0.isEmpty }
        }

        public var isEmpty: Bool { inner.isEmpty }

        public var element: any HTMLNode {
            HTML.div(["class": Self.block]) { inner.map(\.element) }
        }

        public static func stylesheet() -> CSSStyleSheet {
            CSSStyleSheet(rules: [
                themedRule(".\(block)", "display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 300px), 1fr)); gap: 20px; align-items: stretch"),
            ])
        }
    }

    /// Where the reader stopped, as a card in the page's flow (the home's
    /// `continueReading` is the same as its one large feature). Hidden
    /// until the browser has a place to offer.
    struct Resume: DocsHomeBlock {
        static let block = "wc-docs-home-resume"

        public let place: Continue

        public init(
            _ place: Continue
        ) {
            self.place = place
        }

        public var element: any HTMLNode {
            let b = Self.block
            return HTML.a("#", HTML.attrs(["class": b, "data-docs-continue": place.memory.key], .bool("hidden", true))) {
                HTML.span(["class": "\(b)__kicker"]) { HTML.text(place.kicker) }
                HTML.strong(["class": "\(b)__title", "data-docs-continue-title": ""]) {}
                HTML.span(["class": "\(b)__section", "data-docs-continue-section": ""]) {}
                HTML.span(["class": "\(b)__go"]) {
                    HTML.text(place.action + " · ")
                    HTML.span(["data-docs-continue-read": "", "data-template": place.read]) {}
                }
            }
        }

        public static func scripts() -> [JSScript] {
            [JSSource(DocsReadingMemory.readSource).as_inline_script()]
        }

        public static func stylesheet() -> CSSStyleSheet {
            let b = "." + block
            return CSSStyleSheet(rules: [
                themedRule(b, "display: grid; align-content: end; gap: 6px; padding: 20px 22px; border: 1px solid color-mix(in oklab, \(Ink.accent) 35%, transparent); border-radius: \(Ink.radius); background: color-mix(in oklab, \(Ink.accent) 9%, \(Ink.raised)); color: \(Ink.text); text-decoration: none"),
                themedRule("\(b)[hidden], \(b) [hidden]", "display: none"),
                themedRule("\(b):hover", "border-color: \(Ink.accent)"),
                themedRule("\(b):focus-visible", Ink.focus),
                themedRule("\(b)__kicker", "color: \(Ink.accentText); font-size: \(Ink.small); font-weight: \(Ink.strong)"),
                themedRule("\(b)__title", "font-size: var(--wc-size-xl, 1.5rem); line-height: 1.2; text-wrap: balance"),
                themedRule("\(b)__section", "color: \(Ink.soft); font-size: \(Ink.small)"),
                themedRule("\(b)__go", "margin-top: 6px; font-size: \(Ink.small); font-weight: \(Ink.strong)"),
            ])
        }
    }

    /// The newest of a feed at a fixed height, scrolling inside itself.
    struct Feed: DocsHomeBlock {
        static let block = "wc-docs-home-feed"

        public struct Item: Sendable {
            public let title: String
            public let href: String
            /// What it is ("Article") and what happened to it ("revised").
            public let kind: String
            public let action: String
            /// What was said or changed, cut to one line.
            public let detail: String?
            public let by: Person
            public let date: String
            public let datetime: String

            public init(
                title: String,
                href: String,
                kind: String,
                action: String,
                detail: String? = nil,
                by: Person,
                date: String,
                datetime: String
            ) {
                self.title = title
                self.href = href
                self.kind = kind
                self.action = action
                self.detail = detail
                self.by = by
                self.date = date
                self.datetime = datetime
            }
        }

        public let heading: Heading
        public let items: [Item]

        public init(
            _ heading: Heading,
            items: [Item]
        ) {
            self.heading = heading
            self.items = items
        }

        public var isEmpty: Bool { items.isEmpty }

        public var element: any HTMLNode {
            let b = Self.block
            return DocsHome.section(heading) {
                [
                    // focusable, so the keyboard can scroll it
                    HTML.div(["class": b, "tabindex": "0", "role": "region", "aria-label": heading.title]) {
                        HTML.ol(["class": "\(b)__list"]) {
                            for item in items {
                                HTML.li(["class": "\(b)__item"]) {
                                    item.by.mark()
                                    HTML.div {
                                        HTML.a(item.href, ["class": "\(b)__title"]) { HTML.text(item.title) }
                                        if let detail = item.detail, !detail.isEmpty {
                                            HTML.span(["class": "\(b)__detail"]) { HTML.text(detail) }
                                        }
                                        HTML.span(["class": "\(b)__line"]) {
                                            HTML.text("\(item.kind) · \(item.by.name) \(item.action) · ")
                                            HTML.el(.time, ["datetime": item.datetime]) { HTML.text(item.date) }
                                        }
                                    }
                                }
                            }
                        }
                    },
                ]
            }
        }

        public static func stylesheet() -> CSSStyleSheet {
            let b = "." + block
            return CSSStyleSheet(rules: [
                themedRule(b, "height: 17rem; box-sizing: border-box; overflow-y: auto; overscroll-behavior: contain; padding: 0 16px; border: 1px solid \(Ink.line); border-radius: \(Ink.radius); background: \(Ink.raised); scrollbar-width: thin"),
                themedRule("\(b):focus-visible", Ink.focus),
                themedRule("\(b)__list", "list-style: none; margin: 0; padding: 0"),
                themedRule("\(b)__item", "display: grid; grid-template-columns: auto minmax(0, 1fr); gap: 12px; align-items: start; margin: 0; padding: 12px 0; border-bottom: 1px solid \(Ink.line)"),
                themedRule("\(b)__item:last-child", "border-bottom: 0"),
                themedRule("\(b)__title", "display: block; color: \(Ink.text); font-weight: \(Ink.strong); line-height: 1.35; text-decoration: none"),
                themedRule("\(b)__title:hover", "text-decoration: underline; text-underline-offset: .18em"),
                themedRule("\(b)__detail", "display: block; overflow: hidden; margin-top: 2px; color: \(Ink.text); font-size: \(Ink.small); line-height: 1.4; text-overflow: ellipsis; white-space: nowrap"),
                themedRule("\(b)__line", "display: block; margin-top: 2px; color: \(Ink.soft); font-size: \(Ink.tiny)"),
            ])
        }
    }

    /// The main things of a site, large: whose it is, what it holds in a
    /// sentence, and what it covers as links of their own.
    struct Shelf: DocsHomeBlock {
        static let block = "wc-docs-home-shelf"

        public struct Item: Sendable {
            public let title: String
            public let href: String
            public let lead: String?
            public let by: [Person]
            public let covers: [Link]

            public init(
                title: String,
                href: String,
                lead: String? = nil,
                by: [Person] = [],
                covers: [Link] = []
            ) {
                self.title = title
                self.href = href
                self.lead = lead
                self.by = by
                self.covers = covers
            }
        }

        public let heading: Heading
        public let items: [Item]

        public init(
            _ heading: Heading,
            items: [Item]
        ) {
            self.heading = heading
            self.items = items
        }

        public var isEmpty: Bool { items.isEmpty }

        public var element: any HTMLNode {
            let b = Self.block
            return DocsHome.section(heading) {
                [
                    HTML.div(["class": b]) {
                        for item in items {
                            HTML.article(["class": "\(b)__item"]) {
                                for person in item.by {
                                    HTML.span(["class": "\(b)__by"]) {
                                        person.mark()
                                        HTML.text(person.name)
                                    }
                                }
                                HTML.h3 { HTML.a(item.href) { HTML.text(item.title) } }
                                if let lead = item.lead, !lead.isEmpty {
                                    HTML.p { HTML.text(lead) }
                                }
                                if !item.covers.isEmpty {
                                    HTML.ul(["class": "\(b)__covers"]) {
                                        for link in item.covers {
                                            HTML.li { HTML.a(link.href) { HTML.text(link.label) } }
                                        }
                                    }
                                }
                            }
                        }
                    },
                ]
            }
        }

        public static func stylesheet() -> CSSStyleSheet {
            let b = "." + block
            return CSSStyleSheet(rules: [
                themedRule(b, "display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 320px), 1fr)); gap: 14px"),
                // the title's link covers the card; what it covers stays above that
                themedRule("\(b)__item", "position: relative; display: flex; flex-direction: column; align-items: flex-start; gap: 10px; padding: 22px 24px; border: 1px solid \(Ink.line); border-radius: \(Ink.radius); background: \(Ink.raised)"),
                themedRule("\(b)__item:hover", "border-color: \(Ink.accent)"),
                themedRule("\(b)__by", "display: inline-flex; align-items: center; gap: 9px; color: \(Ink.soft); font-size: \(Ink.small)"),
                themedRule("\(b)__item h3", "margin: 0; font-size: var(--wc-size-xl, 1.5rem); line-height: 1.2; text-wrap: balance"),
                themedRule("\(b)__item h3 a", "color: \(Ink.text); text-decoration: none"),
                themedRule("\(b)__item h3 a::after", "content: \"\"; position: absolute; inset: 0; border-radius: inherit"),
                themedRule("\(b)__item p", "margin: 0; color: \(Ink.soft); line-height: 1.5"),
                themedRule("\(b)__covers", "position: relative; display: flex; flex-wrap: wrap; gap: 6px; list-style: none; margin: auto 0 0; padding: 6px 0 0"),
                themedRule("\(b)__covers li", "margin: 0; padding: 0"),
                themedRule("\(b)__covers a", "display: block; padding: 3px 10px; border: 1px solid \(Ink.line); border-radius: 999px; color: \(Ink.text); font-size: \(Ink.tiny); text-decoration: none"),
                themedRule("\(b)__covers a:hover", "border-color: \(Ink.accent)"),
            ])
        }
    }

    /// Things against who treats them: a row each, a column each, a mark
    /// where they meet. What is missing shows as well as what is there.
    struct Matrix: DocsHomeBlock {
        static let block = "wc-docs-home-matrix"

        public struct Row: Sendable {
            public let link: Link
            /// The columns it has a mark in, by position.
            public let marks: Set<Int>

            public init(
                _ link: Link,
                marks: Set<Int>
            ) {
                self.link = link
                self.marks = marks
            }
        }

        public let heading: Heading
        public let corner: String
        public let columns: [Link]
        public let rows: [Row]
        /// What a mark and its absence are called to a screen reader.
        public let present: String
        public let absent: String

        public init(
            _ heading: Heading,
            corner: String,
            columns: [Link],
            rows: [Row],
            present: String,
            absent: String
        ) {
            self.heading = heading
            self.corner = corner
            self.columns = columns
            self.rows = rows
            self.present = present
            self.absent = absent
        }

        public var isEmpty: Bool { rows.isEmpty }

        public var element: any HTMLNode {
            let b = Self.block
            return DocsHome.section(heading) {
                [
                    HTML.div(["class": b, "tabindex": "0", "role": "region", "aria-label": heading.title]) {
                        HTML.table {
                            HTML.thead {
                                HTML.tr {
                                    HTML.el(.th, ["scope": "col"]) { HTML.text(corner) }
                                    for column in columns {
                                        HTML.el(.th, ["scope": "col"]) { HTML.a(column.href) { HTML.text(column.label) } }
                                    }
                                }
                            }
                            HTML.tbody {
                                for row in rows {
                                    HTML.tr {
                                        HTML.el(.th, ["scope": "row"]) { HTML.a(row.link.href) { HTML.text(row.link.label) } }
                                        for index in columns.indices {
                                            HTML.td {
                                                let held = row.marks.contains(index)
                                                HTML.span(["class": held ? "\(b)__mark" : "\(b)__none", "aria-hidden": "true"]) {}
                                                HTML.span(["class": "\(b)__said"]) { HTML.text(held ? present : absent) }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    },
                ]
            }
        }

        public static func stylesheet() -> CSSStyleSheet {
            let b = "." + block
            return CSSStyleSheet(rules: [
                themedRule(b, "overflow-x: auto; border-top: 1px solid \(Ink.line)"),
                themedRule("\(b):focus-visible", Ink.focus),
                themedRule("\(b) table", "width: 100%; border-collapse: collapse"),
                themedRule("\(b) th, \(b) td", "position: relative; padding: 11px 12px; border: 0; border-bottom: 1px solid \(Ink.line); background: none; text-align: center; vertical-align: middle"),
                themedRule("\(b) th:first-child", "padding-left: 0; text-align: left"),
                themedRule("\(b) thead th", "color: \(Ink.soft); font-size: \(Ink.tiny); font-weight: \(Ink.strong); vertical-align: bottom"),
                themedRule("\(b) tbody th", "min-width: 9rem; font-weight: \(Ink.strong)"),
                themedRule("\(b) th a", "color: inherit; text-decoration: none"),
                themedRule("\(b) tbody th a", "color: \(Ink.text)"),
                themedRule("\(b) th a:hover", "text-decoration: underline; text-underline-offset: .18em"),
                themedRule("\(b)__mark", "display: inline-block; width: 11px; height: 11px; border-radius: 50%; background: \(Ink.accent)"),
                themedRule("\(b)__none", "display: inline-block; width: 11px; height: 1px; background: \(Ink.soft); opacity: .5; vertical-align: middle"),
                themedRule("\(b)__said", Ink.hidden),
            ])
        }
    }

    /// People as badges: a mark, a name, what they are here for.
    struct Badges: DocsHomeBlock {
        static let block = "wc-docs-home-badges"

        public struct Item: Sendable {
            public let person: Person
            public let href: String
            public let line: String?

            public init(
                _ person: Person,
                href: String,
                line: String? = nil
            ) {
                self.person = person
                self.href = href
                self.line = line
            }
        }

        public let heading: Heading
        public let items: [Item]

        public init(
            _ heading: Heading,
            items: [Item]
        ) {
            self.heading = heading
            self.items = items
        }

        public var isEmpty: Bool { items.isEmpty }

        public var element: any HTMLNode {
            let b = Self.block
            return DocsHome.section(heading) {
                [
                    HTML.ul(["class": b]) {
                        for item in items {
                            HTML.li {
                                HTML.a(item.href, ["class": "\(b)__item"]) {
                                    item.person.mark()
                                    HTML.span {
                                        HTML.strong { HTML.text(item.person.name) }
                                        if let line = item.line {
                                            HTML.span(["class": "\(b)__line"]) { HTML.text(line) }
                                        }
                                    }
                                }
                            }
                        }
                    },
                ]
            }
        }

        public static func stylesheet() -> CSSStyleSheet {
            let b = "." + block
            return CSSStyleSheet(rules: [
                themedRule(b, "display: grid; grid-template-columns: repeat(auto-fill, minmax(min(100%, 250px), 1fr)); gap: 4px 20px; list-style: none; margin: 0; padding: 0"),
                themedRule("\(b) li", "margin: 0; padding: 0"),
                themedRule("\(b)__item", "display: grid; grid-template-columns: auto minmax(0, 1fr); gap: 12px; align-items: center; padding: 9px 0; color: \(Ink.text); text-decoration: none"),
                themedRule("\(b)__item:focus-visible", Ink.focus),
                themedRule("\(b)__item strong", "display: block; font-weight: \(Ink.strong); line-height: 1.3"),
                themedRule("\(b)__item:hover strong", "text-decoration: underline; text-underline-offset: .18em"),
                themedRule("\(b)__line", "display: -webkit-box; -webkit-box-orient: vertical; -webkit-line-clamp: 2; line-clamp: 2; overflow: hidden; color: \(Ink.soft); font-size: \(Ink.tiny); line-height: 1.4"),
            ])
        }
    }

    /// Questions with the newest that was said on each hanging from it,
    /// and a choice of which to see (radio buttons; no script).
    struct Threads: DocsHomeBlock {
        static let block = "wc-docs-home-threads"

        /// One choice above the list. `empty` shows when it holds nothing.
        public struct View: Sendable {
            public let id: String
            public let label: String
            public let empty: String

            public init(
                _ id: String,
                _ label: String,
                empty: String
            ) {
                self.id = id
                self.label = label
                self.empty = empty
            }
        }

        public struct Chip: Sendable {
            public let label: String
            public let strong: Bool

            public init(
                _ label: String,
                strong: Bool = false
            ) {
                self.label = label
                self.strong = strong
            }
        }

        public struct Reply: Sendable {
            public let by: Person
            public let kind: String
            public let title: String
            public let href: String
            public let date: String
            public let datetime: String

            public init(
                by: Person,
                kind: String,
                title: String,
                href: String,
                date: String,
                datetime: String
            ) {
                self.by = by
                self.kind = kind
                self.title = title
                self.href = href
                self.date = date
                self.datetime = datetime
            }
        }

        public struct Item: Sendable {
            public let title: String
            public let href: String
            public let chips: [Chip]
            /// What it came to, once that is known.
            public let answer: String?
            public let replies: [Reply]
            /// The replies left out ("2 earlier entries").
            public let earlier: String?
            /// The views it is in, by id.
            public let views: Set<String>

            public init(
                title: String,
                href: String,
                chips: [Chip] = [],
                answer: String? = nil,
                replies: [Reply] = [],
                earlier: String? = nil,
                views: Set<String>
            ) {
                self.title = title
                self.href = href
                self.chips = chips
                self.answer = answer
                self.replies = replies
                self.earlier = earlier
                self.views = views
            }
        }

        public let heading: Heading
        public let views: [View]
        public let items: [Item]

        /// The first view that holds something is the one shown at first.
        public init(
            _ heading: Heading,
            views: [View],
            items: [Item]
        ) {
            self.heading = heading
            self.views = views
            self.items = items
        }

        public var isEmpty: Bool { items.isEmpty }

        /// Up to this many views: the sheet pairs a choice with its items by
        /// position.
        static let most = 4

        public var element: any HTMLNode {
            let b = Self.block
            let views = Array(views.prefix(Self.most))
            func held(_ view: View) -> Int { items.filter { $0.views.contains(view.id) }.count }
            let first = views.first { held($0) > 0 }?.id
            // one choice per block: two on a page must not share a group
            let group = "\(b)-\(heading.title)"
            return DocsHome.section(heading) {
                [
                    HTML.div(["class": b]) {
                        HTML.el(.fieldset, ["class": "\(b)__views"]) {
                            HTML.el(.legend) { HTML.text(heading.title) }
                            for (index, view) in views.enumerated() {
                                HTML.label {
                                    HTML.el(.input, HTML.attrs(["type": "radio", "name": group, "value": "\(index)"], .bool("checked", view.id == first)))
                                    HTML.span { HTML.text("\(view.label) \(held(view))") }
                                }
                            }
                        }
                        for (index, view) in views.enumerated() where held(view) == 0 {
                            HTML.p(["class": "\(b)__empty \(b)__in-\(index)"]) { HTML.text(view.empty) }
                        }
                        HTML.ul(["class": "\(b)__list"]) {
                            for item in items {
                                let shown = views.indices.filter { item.views.contains(views[$0].id) }.map { " \(b)__in-\($0)" }.joined()
                                HTML.li(["class": "\(b)__item\(shown)"]) { thread(item) }
                            }
                        }
                    },
                ]
            }
        }

        private func thread(
            _ item: Item
        ) -> HTMLFragment {
            let b = Self.block
            var parts: HTMLFragment = [
                HTML.h3 { HTML.a(item.href) { HTML.text(item.title) } },
            ]
            if !item.chips.isEmpty {
                parts.append(HTML.p(["class": "\(b)__chips"]) {
                    for chip in item.chips {
                        HTML.span(["class": chip.strong ? "\(b)__chip \(b)__chip--strong" : "\(b)__chip"]) { HTML.text(chip.label) }
                    }
                })
            }
            if let answer = item.answer {
                parts.append(HTML.p(["class": "\(b)__answer"]) { HTML.text(answer) })
            }
            if !item.replies.isEmpty {
                parts.append(HTML.ol(["class": "\(b)__replies"]) {
                    if let earlier = item.earlier {
                        HTML.li(["class": "\(b)__earlier"]) { HTML.a(item.href) { HTML.text(earlier) } }
                    }
                    for reply in item.replies {
                        HTML.li {
                            reply.by.mark()
                            HTML.div {
                                HTML.a(reply.href) { HTML.text(reply.title) }
                                HTML.span(["class": "\(b)__line"]) {
                                    HTML.text("\(reply.by.name) · \(reply.kind) · ")
                                    HTML.el(.time, ["datetime": reply.datetime]) { HTML.text(reply.date) }
                                }
                            }
                        }
                    }
                })
            }
            return parts
        }

        public static func stylesheet() -> CSSStyleSheet {
            let b = "." + block
            let views = (0..<most).map { index in
                themedRule("\(b):has(input[value=\"\(index)\"]:checked) :is(\(b)__item, \(b)__empty):not(\(b)__in-\(index))", "display: none")
            }
            return CSSStyleSheet(rules: views + [
                themedRule("\(b)__views", "display: flex; flex-wrap: wrap; gap: 6px; min-width: 0; margin: 0 0 6px; padding: 0; border: 0"),
                themedRule("\(b)__views legend, \(b)__views input", Ink.hidden),
                themedRule("\(b)__views label", "position: relative; cursor: pointer"),
                themedRule("\(b)__views label span", "display: block; padding: 5px 14px; border: 1px solid \(Ink.line); border-radius: 999px; color: \(Ink.soft); font-size: \(Ink.small); font-variant-numeric: tabular-nums"),
                themedRule("\(b)__views input:checked + span", "border-color: \(Ink.accent); color: \(Ink.text); font-weight: \(Ink.strong)"),
                themedRule("\(b)__views input:focus-visible + span", Ink.focus),
                themedRule("\(b)__empty", "margin: 14px 0; color: \(Ink.soft)"),
                themedRule("\(b)__list", "list-style: none; margin: 0; padding: 0"),
                themedRule("\(b)__item", "margin: 0; padding: 20px 0; border-bottom: 1px solid \(Ink.line)"),
                themedRule("\(b)__item h3", "margin: 0; font-size: var(--wc-size-l, 1.15rem); font-weight: \(Ink.strong); line-height: 1.3"),
                themedRule("\(b)__item a", "color: \(Ink.text); text-decoration: none"),
                themedRule("\(b)__item a:hover", "text-decoration: underline; text-underline-offset: .18em"),
                themedRule("\(b)__chips", "display: flex; flex-wrap: wrap; gap: 6px; margin: 8px 0 0"),
                themedRule("\(b)__chip", "padding: 1px 9px; border: 1px solid \(Ink.line); border-radius: 999px; color: \(Ink.soft); font-size: \(Ink.tiny); line-height: 1.6"),
                themedRule("\(b)__chip--strong", "border-color: color-mix(in oklab, \(Ink.accent) 50%, transparent); color: \(Ink.accentText); font-weight: \(Ink.strong)"),
                themedRule("\(b)__answer", "margin: 12px 0 0; padding: 12px 16px; border-radius: var(--wc-radius-m, 10px); background: color-mix(in oklab, \(Ink.accent) 9%, transparent); line-height: 1.5"),
                // the thread: a line down from the question, a mark per entry on it
                themedRule("\(b)__replies", "position: relative; display: grid; gap: 14px; list-style: none; margin: 16px 0 0; padding: 0"),
                themedRule("\(b)__replies::before", "content: \"\"; position: absolute; top: -6px; bottom: 12px; left: 1rem; width: 1px; background: \(Ink.line)"),
                themedRule("\(b)__replies li", "position: relative; display: grid; grid-template-columns: 2rem minmax(0, 1fr); gap: 12px; align-items: start; margin: 0; padding: 0; line-height: 1.4"),
                themedRule("\(b)__replies \(b)__earlier", "display: block; padding-left: calc(2rem + 12px); font-size: \(Ink.small)"),
                themedRule("\(b)__earlier a", "color: \(Ink.soft)"),
                themedRule("\(b)__line", "display: block; margin-top: 1px; color: \(Ink.soft); font-size: \(Ink.tiny)"),
            ])
        }
    }

    /// Dated pieces, a line each: when, what, by whom, on what.
    struct Dated: DocsHomeBlock {
        static let block = "wc-docs-home-dated"

        public struct Item: Sendable {
            public let title: String
            public let href: String
            public let date: String
            public let datetime: String
            public let by: Person?
            public let note: String?

            public init(
                title: String,
                href: String,
                date: String,
                datetime: String,
                by: Person? = nil,
                note: String? = nil
            ) {
                self.title = title
                self.href = href
                self.date = date
                self.datetime = datetime
                self.by = by
                self.note = note
            }
        }

        public let heading: Heading
        public let items: [Item]

        public init(
            _ heading: Heading,
            items: [Item]
        ) {
            self.heading = heading
            self.items = items
        }

        public var isEmpty: Bool { items.isEmpty }

        public var element: any HTMLNode {
            let b = Self.block
            return DocsHome.section(heading) {
                [
                    HTML.ul(["class": b]) {
                        for item in items {
                            HTML.li {
                                HTML.el(.time, ["datetime": item.datetime]) { HTML.text(item.date) }
                                HTML.div {
                                    HTML.a(item.href) { HTML.text(item.title) }
                                    let line = [item.by?.name, item.note].compactMap { $0 }.joined(separator: " · ")
                                    if !line.isEmpty {
                                        HTML.span(["class": "\(b)__line"]) { HTML.text(line) }
                                    }
                                }
                            }
                        }
                    },
                ]
            }
        }

        public static func stylesheet() -> CSSStyleSheet {
            let b = "." + block
            return CSSStyleSheet(
                rules: [
                    themedRule(b, "list-style: none; margin: 0; padding: 0; border-top: 1px solid \(Ink.line)"),
                    themedRule("\(b) li", "display: grid; grid-template-columns: 7rem minmax(0, 1fr); gap: 4px 16px; align-items: baseline; margin: 0; padding: 13px 0; border-bottom: 1px solid \(Ink.line)"),
                    themedRule("\(b) time", "color: \(Ink.soft); font-size: \(Ink.small); font-variant-numeric: tabular-nums"),
                    themedRule("\(b) a", "color: \(Ink.text); font-weight: \(Ink.strong); text-decoration: none"),
                    themedRule("\(b) a:hover", "text-decoration: underline; text-underline-offset: .18em"),
                    themedRule("\(b)__line", "display: block; margin-top: 2px; color: \(Ink.soft); font-size: \(Ink.small)"),
                ],
                media: [CSS.media("(max-width: 520px)", themedRule("\(b) li", "grid-template-columns: minmax(0, 1fr)"))]
            )
        }
    }

    /// Things that are decided or wait to be: where each stands first, then
    /// what it is and who it waits for.
    struct Standing: DocsHomeBlock {
        static let block = "wc-docs-home-standing"

        public struct Item: Sendable {
            public let title: String
            public let href: String
            public let stage: String?
            /// It still waits for someone.
            public let open: Bool
            public let note: String?

            public init(
                title: String,
                href: String,
                stage: String?,
                open: Bool = false,
                note: String? = nil
            ) {
                self.title = title
                self.href = href
                self.stage = stage
                self.open = open
                self.note = note
            }
        }

        public let heading: Heading
        public let items: [Item]

        public init(
            _ heading: Heading,
            items: [Item]
        ) {
            self.heading = heading
            self.items = items
        }

        public var isEmpty: Bool { items.isEmpty }

        public var element: any HTMLNode {
            let b = Self.block
            return DocsHome.section(heading) {
                [
                    HTML.ul(["class": b]) {
                        for item in items {
                            HTML.li {
                                HTML.span(["class": item.open ? "\(b)__stage \(b)__stage--open" : "\(b)__stage"]) { HTML.text(item.stage ?? "") }
                                HTML.div {
                                    HTML.a(item.href) { HTML.text(item.title) }
                                    if let note = item.note {
                                        HTML.span(["class": "\(b)__line"]) { HTML.text(note) }
                                    }
                                }
                            }
                        }
                    },
                ]
            }
        }

        public static func stylesheet() -> CSSStyleSheet {
            let b = "." + block
            return CSSStyleSheet(
                rules: [
                    themedRule(b, "list-style: none; margin: 0; padding: 0; border-top: 1px solid \(Ink.line)"),
                    themedRule("\(b) li", "display: grid; grid-template-columns: 7rem minmax(0, 1fr); gap: 6px 16px; align-items: baseline; margin: 0; padding: 13px 0; border-bottom: 1px solid \(Ink.line)"),
                    themedRule("\(b)__stage", "color: \(Ink.soft); font-size: \(Ink.small)"),
                    themedRule("\(b)__stage--open", "color: \(Ink.accentText); font-weight: \(Ink.strong)"),
                    themedRule("\(b) a", "color: \(Ink.text); font-weight: \(Ink.strong); text-decoration: none"),
                    themedRule("\(b) a:hover", "text-decoration: underline; text-underline-offset: .18em"),
                    themedRule("\(b)__line", "display: block; margin-top: 2px; color: \(Ink.soft); font-size: \(Ink.small)"),
                ],
                media: [CSS.media("(max-width: 520px)", themedRule("\(b) li", "grid-template-columns: minmax(0, 1fr)"))]
            )
        }
    }

    /// Pages side by side, title and a line or two: to pick from, where no
    /// one of them leads.
    struct Pages: DocsHomeBlock {
        static let block = "wc-docs-home-pages"

        public struct Item: Sendable {
            public let link: Link
            public let lead: String?

            public init(
                _ link: Link,
                lead: String? = nil
            ) {
                self.link = link
                self.lead = lead
            }
        }

        public let heading: Heading
        public let items: [Item]

        public init(
            _ heading: Heading,
            items: [Item]
        ) {
            self.heading = heading
            self.items = items
        }

        public var isEmpty: Bool { items.isEmpty }

        public var element: any HTMLNode {
            DocsHome.section(heading) {
                [
                    HTML.ul(["class": Self.block]) {
                        for item in items {
                            HTML.li {
                                HTML.a(item.link.href) { HTML.text(item.link.label) }
                                if let lead = item.lead, !lead.isEmpty {
                                    HTML.p { HTML.text(lead) }
                                }
                            }
                        }
                    },
                ]
            }
        }

        public static func stylesheet() -> CSSStyleSheet {
            let b = "." + block
            return CSSStyleSheet(rules: [
                themedRule(b, "display: grid; grid-template-columns: repeat(auto-fill, minmax(min(100%, 300px), 1fr)); gap: 0 32px; list-style: none; margin: 0; padding: 0"),
                themedRule("\(b) li", "margin: 0; padding: 13px 0; border-top: 1px solid \(Ink.line)"),
                themedRule("\(b) a", "color: \(Ink.text); font-weight: \(Ink.strong); text-decoration: none"),
                themedRule("\(b) a:hover", "text-decoration: underline; text-underline-offset: .18em"),
                themedRule("\(b) p", "display: -webkit-box; -webkit-box-orient: vertical; -webkit-line-clamp: 2; line-clamp: 2; overflow: hidden; margin: 3px 0 0; color: \(Ink.soft); font-size: \(Ink.small); line-height: 1.45"),
            ])
        }
    }

    /// The smallest: a few links on running lines, for what is looked up
    /// rather than read.
    struct Few: DocsHomeBlock {
        static let block = "wc-docs-home-few"

        public let heading: Heading
        public let links: [Link]

        public init(
            _ heading: Heading,
            links: [Link]
        ) {
            self.heading = heading
            self.links = links
        }

        public var isEmpty: Bool { links.isEmpty }

        public var element: any HTMLNode {
            DocsHome.section(heading) {
                [
                    HTML.ul(["class": Self.block]) {
                        for link in links {
                            HTML.li { HTML.a(link.href) { HTML.text(link.label) } }
                        }
                    },
                ]
            }
        }

        public static func stylesheet() -> CSSStyleSheet {
            let b = "." + block
            return CSSStyleSheet(rules: [
                themedRule(b, "display: grid; gap: 7px; list-style: none; margin: 0; padding: 0; font-size: \(Ink.small)"),
                themedRule("\(b) li", "margin: 0; padding: 0"),
                themedRule("\(b) a", "color: \(Ink.soft); text-decoration: none"),
                themedRule("\(b) a:hover", "color: \(Ink.text); text-decoration: underline; text-underline-offset: .18em"),
            ])
        }
    }

    /// One line that leads to a page of its own (the graph).
    struct Pointer: DocsHomeBlock {
        static let block = "wc-docs-home-pointer"

        public let link: Link
        public let note: String?

        public init(
            _ link: Link,
            note: String? = nil
        ) {
            self.link = link
            self.note = note
        }

        public var element: any HTMLNode {
            HTML.a(link.href, ["class": Self.block]) {
                HTML.strong { HTML.text(link.label + " →") }
                if let note {
                    HTML.span { HTML.text(note) }
                }
            }
        }

        public static func stylesheet() -> CSSStyleSheet {
            let b = "." + block
            return CSSStyleSheet(rules: [
                themedRule(b, "display: flex; flex-wrap: wrap; align-items: baseline; justify-content: space-between; gap: 4px 20px; padding: 14px 18px; border: 1px solid \(Ink.line); border-radius: \(Ink.radius); color: \(Ink.text); text-decoration: none"),
                themedRule("\(b):hover", "border-color: \(Ink.accent)"),
                themedRule("\(b):focus-visible", Ink.focus),
                themedRule("\(b) span", "color: \(Ink.soft); font-size: \(Ink.small)"),
            ])
        }
    }
}
