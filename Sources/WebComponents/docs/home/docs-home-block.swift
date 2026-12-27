import Constructors
import CSS
import HTML
import JS

/// One part of a docs home. A home is a list of these in the order the site
/// declares, each shown as suits what it holds: a feed scrolls, inquiries
/// have threads, people have badges. The library's own are in `DocsHome`
/// (`Row`, `Feed`, `Shelf`, `Matrix`, `Badges`, `Threads`, …); a site adds
/// one by conforming a type of its own.
///
/// A block holds plain values and knows nothing of where they came from.
/// What content fills it is said elsewhere: `DocsCompendiumBlock` for a
/// compendium.
public protocol DocsHomeBlock: Sendable {
    /// The whole block, its heading included.
    var element: any HTMLNode { get }
    /// Nothing to show: the home leaves the block out.
    var isEmpty: Bool { get }
    /// Blocks set inside this one, for their sheets and scripts.
    var inner: [any DocsHomeBlock] { get }
    static func stylesheet() -> CSSStyleSheet
    static func scripts() -> [JSScript]
}

public extension DocsHomeBlock {
    var isEmpty: Bool { false }
    var inner: [any DocsHomeBlock] { [] }
    static func stylesheet() -> CSSStyleSheet { CSSStyleSheet(rules: [] as [CSSRule]) }
    static func scripts() -> [JSScript] { [] }
}

public extension DocsHome {
    /// A block's heading: what it is, optionally something the title does
    /// not say ("3 open"), and the way to all of it.
    struct Heading: Sendable {
        public let title: String
        public let note: String?
        public let more: Link?

        public init(
            _ title: String,
            note: String? = nil,
            more: Link? = nil
        ) {
            self.title = title
            self.note = note
            self.more = more
        }
    }

    /// A block's frame: a named section, its heading, its content.
    static func section(
        _ heading: Heading,
        _ content: () -> HTMLFragment
    ) -> any HTMLNode {
        let content = content()
        return HTML.section(["class": "\(block)__row", "aria-label": heading.title]) {
            HTML.div(["class": "\(block)__row-head"]) {
                HTML.h2 { HTML.text(heading.title) }
                if let note = heading.note {
                    HTML.span(["class": "\(block)__note"]) { HTML.text(note) }
                }
                if let more = heading.more {
                    HTML.a(more.href, ["class": "\(block)__more"]) { HTML.text(more.label + " →") }
                }
            }
            content
        }
    }

    /// Who: a round mark with a portrait or initials, or `AI` for a model.
    struct Person: Sendable, Hashable {
        public let name: String
        public let isModel: Bool
        /// A portrait's address; without one the initials stand.
        public let portrait: String?

        public init(
            _ name: String,
            isModel: Bool = false,
            portrait: String? = nil
        ) {
            self.name = name
            self.isModel = isModel
            self.portrait = portrait
        }

        func mark() -> any HTMLNode {
            // the name stands beside it, so the picture says nothing more
            if let portrait, !isModel {
                return HTML.img(src: portrait, alt: "", ["class": "\(DocsHome.block)__mark", "width": "32", "height": "32", "loading": "lazy", "decoding": "async", "referrerpolicy": "no-referrer"])
            }
            return HTML.span(["class": "\(DocsHome.block)__mark\(isModel ? " \(DocsHome.block)__mark--model" : "")", "aria-hidden": "true"]) {
                HTML.text(isModel ? "AI" : FeedPost.Author.initials(name))
            }
        }
    }

    /// The sheets and scripts of the kinds of block in use, once each.
    static func parts(
        of blocks: [any DocsHomeBlock]
    ) -> (stylesheets: [CSSStyleSheet], scripts: [JSScript]) {
        var seen: Set<ObjectIdentifier> = []
        var sheets: [CSSStyleSheet] = []
        var scripts: [JSScript] = []
        func add(_ block: any DocsHomeBlock) {
            let kind = type(of: block)
            if seen.insert(ObjectIdentifier(kind)).inserted {
                sheets.append(kind.stylesheet())
                scripts += kind.scripts()
            }
            block.inner.forEach(add)
        }
        blocks.forEach(add)
        return (sheets, scripts)
    }

    /// Colours and type the blocks share.
    internal enum Ink {
        static let text = "var(--wc-color-text, var(--text-color))"
        static let soft = "var(--wc-color-text-muted, var(--muted-text-color))"
        static let line = "var(--wc-color-border-subtle, var(--border-color))"
        static let accent = "var(--wc-docs-accent, var(--wc-color-brand, var(--link-color)))"
        /// The accent as small text, readable on either scheme.
        static let accentText = "color-mix(in oklab, \(accent) 55%, \(text))"
        static let raised = "var(--wc-color-surface-raised, var(--surface-color))"
        static let radius = "var(--wc-radius-l, 14px)"
        static let small = "var(--wc-size-s, .92rem)"
        static let tiny = "var(--wc-size-xs, .8rem)"
        static let strong = "var(--wc-weight-strong, 600)"
        static let focus = "outline: var(--wc-focus-width, 2px) solid var(--wc-color-focus, \(accent)); outline-offset: 2px"
        static let hidden = "position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); white-space: nowrap"
    }
}
