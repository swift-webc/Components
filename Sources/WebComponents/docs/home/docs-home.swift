import CSS
import HTML
import JS
import Constructors

/// A docs site's home as a featured page beside its catalogue (after
/// Apple's featured documentation): the site's tree on the left
/// (`DocsSiteTree`, filterable), on the right one point at the top (the
/// title, then one featured chapter, or where the reader stopped), then
/// the site's blocks in its own order (`DocsHomeBlock`: rows of cards, a
/// feed, threads, badges), and when the site last changed.
///
/// What is featured is the site's choice (an editorial pick with its
/// reason), not a rule. With `memory` the featured card gives way to a
/// "continue" card when the reader left a chapter unfinished
/// (`DocsReadingMemory`). On a narrow screen the tree is left out: the
/// header's drawer holds the same navigation.
public struct DocsHome: ReusableComponent {
    public static let block = "wc-docs-home"

    public struct Featured: Sendable {
        public let kicker: String
        public let title: String
        public let lead: String
        public let href: String
        public let action: String

        public init(
            kicker: String,
            title: String,
            lead: String,
            href: String,
            action: String
        ) {
            self.kicker = kicker
            self.title = title
            self.lead = lead
            self.href = href
            self.action = action
        }
    }

    public struct Card: Sendable {
        public let kicker: String
        public let title: String
        public let lead: String?
        public let href: String
        public let meta: String?
        public let mark: DocsSiteTree.Mark?

        public init(
            kicker: String,
            title: String,
            lead: String? = nil,
            href: String,
            meta: String? = nil,
            mark: DocsSiteTree.Mark? = nil
        ) {
            self.kicker = kicker
            self.title = title
            self.lead = lead
            self.href = href
            self.meta = meta
            self.mark = mark
        }
    }

    public struct Link: Sendable {
        public let label: String
        public let href: String

        public init(
            _ label: String,
            href: String
        ) {
            self.label = label
            self.href = href
        }
    }

    /// A few cards under one heading.
    public struct Row: DocsHomeBlock {
        public let title: String
        public let more: Link?
        public let cards: [Card]

        public init(
            _ title: String,
            more: Link? = nil,
            cards: [Card]
        ) {
            self.title = title
            self.more = more
            self.cards = cards
        }

        public var isEmpty: Bool { cards.isEmpty }

        public var element: any HTMLNode {
            let b = DocsHome.block
            return DocsHome.section(Heading(title, more: more)) {
                [
                    HTML.div(["class": "\(b)__cards"]) {
                        for card in cards {
                            HTML.a(card.href, ["class": "\(b)__card"]) {
                                HTML.span(["class": "\(b)__card-top"]) {
                                    HTML.span(["class": "\(b)__kicker"]) { HTML.text(card.kicker) }
                                    if let mark = card.mark {
                                        HTML.span(["class": "\(DocsSiteTree.block)__mark \(DocsSiteTree.block)__mark--\(mark.kind.rawValue)"]) { HTML.text(mark.label) }
                                    }
                                }
                                HTML.strong(["class": "\(b)__card-title"]) { HTML.text(card.title) }
                                if let lead = card.lead, !lead.isEmpty {
                                    HTML.span(["class": "\(b)__card-lead"]) { HTML.text(lead) }
                                }
                                if let meta = card.meta, !meta.isEmpty {
                                    HTML.span(["class": "\(b)__card-meta"]) { HTML.text(meta) }
                                }
                            }
                        }
                    },
                ]
            }
        }
    }

    /// When the site last changed, and where that is told.
    public struct Updated: Sendable {
        public let text: String
        public let link: Link?

        public init(
            _ text: String,
            link: Link? = nil
        ) {
            self.text = text
            self.link = link
        }
    }

    /// The "continue" card's words; `{percent}` is filled in.
    public struct Continue: Sendable {
        public let memory: DocsReadingMemory
        public let kicker: String
        public let read: String
        public let action: String

        public init(
            memory: DocsReadingMemory,
            kicker: String,
            read: String,
            action: String
        ) {
            self.memory = memory
            self.kicker = kicker
            self.read = read
            self.action = action
        }

        public static func dutch(
            _ memory: DocsReadingMemory
        ) -> Continue {
            Continue(memory: memory, kicker: "Verder lezen", read: "{percent}% gelezen", action: "Lees verder")
        }

        public static func english(
            _ memory: DocsReadingMemory
        ) -> Continue {
            Continue(memory: memory, kicker: "Continue reading", read: "{percent}% read", action: "Continue")
        }
    }

    public let eyebrow: String?
    public let title: String
    public let lead: String?
    public let tree: DocsSiteTree?
    public let treeLabel: String
    public let featured: Featured?
    public let continueReading: Continue?
    /// In the order they are shown.
    public let blocks: [any DocsHomeBlock]
    public let updated: Updated?

    public init(
        eyebrow: String? = nil,
        title: String,
        lead: String? = nil,
        tree: DocsSiteTree?,
        treeLabel: String,
        featured: Featured? = nil,
        continueReading: Continue? = nil,
        blocks: [any DocsHomeBlock],
        updated: Updated? = nil
    ) {
        self.eyebrow = eyebrow
        self.title = title
        self.lead = lead
        self.tree = tree
        self.treeLabel = treeLabel
        self.featured = featured
        self.continueReading = continueReading
        self.blocks = blocks
        self.updated = updated
    }

    public var nodes: ReusableComponentNodes {
        var scripts: [JSScript] = []
        if tree?.filter != nil { scripts.append(DocsSiteTree.filterScript) }
        if continueReading != nil { scripts.append(JSSource(DocsReadingMemory.readSource).as_inline_script()) }
        let parts = Self.parts(of: blocks)
        return .init(
            body: [element],
            stylesheets: [DocsSiteTree.stylesheet(), Self.stylesheet()] + parts.stylesheets,
            scripts: scripts + parts.scripts
        )
    }

    public var element: any HTMLNode {
        let b = Self.block
        return HTML.div(["class": b]) {
            if let tree {
                HTML.div(["class": "\(b)__nav"]) { tree.panel(label: treeLabel) }
            }
            HTML.main(["id": "content", "class": "\(b)__main"]) {
                HTML.header(["class": "\(b)__intro"]) {
                    if let eyebrow {
                        HTML.p(["class": "\(b)__eyebrow"]) { HTML.text(eyebrow) }
                    }
                    HTML.h1(["class": "\(b)__title"]) { HTML.text(title) }
                    if let lead {
                        HTML.p(["class": "\(b)__lead"]) { HTML.text(lead) }
                    }
                }
                if let continueReading {
                    HTML.a("#", HTML.attrs(["class": "\(b)__feature \(b)__feature--continue", "data-docs-continue": continueReading.memory.key], .bool("hidden", true))) {
                        HTML.span(["class": "\(b)__kicker"]) { HTML.text(continueReading.kicker) }
                        HTML.strong(["class": "\(b)__feature-title", "data-docs-continue-title": ""]) {}
                        HTML.span(["class": "\(b)__feature-lead", "data-docs-continue-section": ""]) {}
                        HTML.span(["class": "\(b)__go"]) {
                            HTML.text(continueReading.action + " · ")
                            HTML.span(["data-docs-continue-read": "", "data-template": continueReading.read]) {}
                        }
                    }
                }
                if let featured {
                    HTML.a(featured.href, ["class": "\(b)__feature", "data-docs-featured": ""]) {
                        HTML.span(["class": "\(b)__kicker"]) { HTML.text(featured.kicker) }
                        HTML.strong(["class": "\(b)__feature-title"]) { HTML.text(featured.title) }
                        HTML.span(["class": "\(b)__feature-lead"]) { HTML.text(featured.lead) }
                        HTML.span(["class": "\(b)__go"]) { HTML.text(featured.action) }
                    }
                }
                for block in blocks where !block.isEmpty {
                    block.element
                }
                if let updated {
                    HTML.p(["class": "\(b)__updated"]) {
                        HTML.text(updated.text)
                        if let link = updated.link {
                            HTML.text(" · ")
                            HTML.a(link.href) { HTML.text(link.label) }
                        }
                    }
                }
            }
        }
    }

    public static func stylesheet() -> CSSStyleSheet {
        let b = "." + block
        let ink = "var(--wc-color-text, var(--text-color))"
        let soft = "var(--wc-color-text-muted, var(--muted-text-color))"
        let line = "var(--wc-color-border-subtle, var(--border-color))"
        let brand = "var(--wc-color-brand, var(--link-color))"
        let raised = "var(--wc-color-surface-raised, var(--surface-color))"
        let label = "font-size: var(--wc-label-size, .72rem); font-weight: var(--wc-label-weight, 600); letter-spacing: var(--wc-label-tracking, .06em); text-transform: var(--wc-label-case, uppercase)"
        let heading = "font-family: var(--wc-font-heading, inherit); font-weight: var(--wc-weight-heading, 700)"
        let ease = "var(--wc-duration-fast, 120ms) var(--wc-easing, ease)"

        return CSSStyleSheet(
            rules: [
                themedRule(b, "display: grid; grid-template-columns: 16rem minmax(0, 1fr); gap: clamp(28px, 4vw, 56px); align-items: start; width: min(1240px, 100% - 2 * var(--wc-layout-gutter, 20px)); margin: 0 auto; padding: clamp(24px, 4vw, 48px) 0 clamp(56px, 8vw, 96px)"),
                themedRule("\(b)__nav", "position: sticky; top: calc(var(--wc-contents-top, 16px)); min-width: 0; max-height: calc(100vh - 32px); overflow-x: hidden; overflow-y: auto; scrollbar-width: thin"),
                themedRule("\(b)__main", "display: grid; gap: clamp(32px, 4vw, 48px); min-width: 0"),
                themedRule("\(b)__intro", "display: grid; gap: 8px"),
                themedRule("\(b)__eyebrow, \(b)__kicker", "margin: 0; color: \(brand); \(label)"),
                themedRule("\(b)__title", "margin: 0; \(heading); font-size: var(--wc-size-xxl, 2.2rem); letter-spacing: var(--wc-tracking-display, -.01em); line-height: var(--wc-line-height-display, 1.1); text-wrap: balance"),
                themedRule("\(b)__lead", "margin: 0; max-width: var(--wc-measure, 40rem); color: \(soft); font-size: var(--wc-size-l, 1.15rem); line-height: 1.5"),

                // the one point: the brand mixed into the card, in both schemes
                themedRule("\(b)__feature", "display: grid; align-content: end; gap: 12px; min-height: clamp(220px, 26vw, 320px); padding: clamp(24px, 4vw, 44px); border: 1px solid color-mix(in oklab, \(brand) 30%, transparent); border-radius: var(--wc-radius-l, 14px); background: radial-gradient(120% 140% at 100% 0%, color-mix(in oklab, \(brand) 32%, \(raised)) 0%, color-mix(in oklab, \(brand) 11%, \(raised)) 45%, \(raised) 100%); color: \(ink); text-decoration: none; box-shadow: var(--wc-shadow-medium, none)"),
                themedRule("\(b)__feature[hidden]", "display: none"),
                themedRule("\(b)__feature-title", "\(heading); font-size: var(--wc-size-display, 2.4rem); letter-spacing: var(--wc-tracking-display, -.01em); line-height: var(--wc-line-height-display, 1.1); text-wrap: balance"),
                themedRule("\(b)__feature-lead", "max-width: var(--wc-measure, 40rem); color: \(soft); font-size: var(--wc-size-l, 1.15rem)"),
                themedRule("\(b)__feature-lead[hidden]", "display: none"),
                themedRule("\(b)__go", "justify-self: start; margin-top: 6px; padding: 10px 18px; border-radius: 999px; background: var(--wc-color-action, \(brand)); color: var(--wc-color-action-contrast, #fff); font-weight: var(--wc-weight-strong, 600); transition: background \(ease)"),
                themedRule("\(b)__feature:hover \(b)__go", "background: var(--wc-color-action-hover, \(brand))"),
                themedRule("\(b)__feature:focus-visible, \(b)__card:focus-visible", "outline: var(--wc-focus-width, 2px) solid var(--wc-color-focus, \(brand)); outline-offset: 2px"),

                // rows of cards
                themedRule("\(b)__row", "display: grid; gap: 10px"),
                themedRule("\(b)__row-head", "display: flex; flex-wrap: wrap; align-items: baseline; justify-content: space-between; gap: 8px"),
                themedRule("\(b)__row-head h2", "margin: 0; \(heading); font-size: var(--wc-size-xl, 1.5rem)"),
                themedRule("\(b)__more", "color: var(--wc-color-link, \(brand)); font-size: var(--wc-size-s, .92rem); font-weight: var(--wc-weight-strong, 600); text-decoration: none"),
                themedRule("\(b)__note", "margin-right: auto; color: \(soft); font-size: var(--wc-size-s, .92rem)"),
                // who: initials, or AI
                themedRule("\(b)__mark", "display: inline-grid; place-items: center; flex: none; width: 2rem; height: 2rem; border-radius: 50%; background: color-mix(in oklab, \(Ink.accent) 20%, \(raised)); color: \(ink); font-size: .7rem; font-weight: 650; line-height: 1"),
                themedRule("img\(b)__mark", "object-fit: cover"),
                themedRule("\(b)__mark--model", "background: \(raised); box-shadow: inset 0 0 0 1px \(line); color: \(soft)"),
                themedRule("\(b)__cards", "display: grid; grid-template-columns: repeat(auto-fill, minmax(min(100%, 240px), 1fr)); gap: 12px"),
                themedRule("\(b)__card", "display: grid; align-content: start; gap: 6px; padding: 16px 18px; border: 1px solid \(line); border-radius: var(--wc-radius-l, 14px); background: \(raised); color: \(ink); text-decoration: none; transition: border-color \(ease)"),
                themedRule("\(b)__card:hover", "border-color: \(brand)"),
                themedRule("\(b)__card-top", "display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 6px"),
                themedRule("\(b)__card-top .\(DocsSiteTree.block)__mark", "padding: 1px 6px; border-radius: 999px; font-size: var(--wc-size-xs, .75rem); font-weight: var(--wc-weight-strong, 600)"),
                themedRule("\(b)__card-top .\(DocsSiteTree.block)__mark--new", "background: \(brand); color: var(--wc-color-brand-contrast, #fff)"),
                themedRule("\(b)__card-top .\(DocsSiteTree.block)__mark--revised", "background: var(--wc-color-brand-soft, color-mix(in oklab, \(brand) 12%, transparent)); color: \(ink)"),
                themedRule("\(b)__card-title", "\(heading); font-size: var(--wc-size-l, 1.15rem); line-height: 1.25; overflow-wrap: anywhere; hyphens: auto"),
                themedRule("\(b)__card-lead", "display: -webkit-box; -webkit-box-orient: vertical; -webkit-line-clamp: 3; line-clamp: 3; overflow: hidden; color: \(soft); font-size: var(--wc-size-s, .92rem)"),
                themedRule("\(b)__card-meta", "color: \(soft); font-size: var(--wc-size-xs, .8rem); font-variant-numeric: tabular-nums"),
                themedRule("\(b)__updated", "margin: 0; color: \(soft); font-size: var(--wc-size-s, .92rem)"),
                themedRule("\(b)__updated a", "color: var(--wc-color-link, \(brand))"),
            ],
            media: [
                // the header's drawer holds the tree on a narrow screen
                CSS.media(
                    "(max-width: 959px)",
                    themedRule(b, "grid-template-columns: minmax(0, 1fr)"),
                    themedRule("\(b)__nav", "display: none")
                ),
                CSS.media(
                    "(prefers-reduced-motion: reduce)",
                    themedRule("\(b)__card, \(b)__go", "transition: none")
                ),
            ]
        )
    }
}
