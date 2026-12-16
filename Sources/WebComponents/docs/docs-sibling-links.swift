import CSS
import HTML

/// The way on at the end of a chapter, as the Kennisbank concept has it:
/// the previous and next chapter of the same part, each a card with its
/// summary. With the site's tree in the sidebar it replaces the row of
/// sibling chapters on top.
public struct DocsSiblingLinks: Sendable {
    public static let block = "wc-docs-siblings"

    public let previous: DocsCategory?
    public let next: DocsCategory?
    public let lexicon: DocsLexicon

    public init(
        previous: DocsCategory?,
        next: DocsCategory?,
        lexicon: DocsLexicon
    ) {
        self.previous = previous
        self.next = next
        self.lexicon = lexicon
    }

    /// The chapters before and after `category` in `categories`.
    public static func around(
        _ category: DocsCategory,
        in categories: [DocsCategory],
        lexicon: DocsLexicon
    ) -> Self {
        guard let index = categories.firstIndex(where: { $0.id == category.id }) else {
            return .init(previous: nil, next: nil, lexicon: lexicon)
        }
        return .init(
            previous: index > 0 ? categories[index - 1] : nil,
            next: index + 1 < categories.count ? categories[index + 1] : nil,
            lexicon: lexicon
        )
    }

    public var element: any HTMLNode {
        let block = Self.block
        guard previous != nil || next != nil else { return HTML.blank() }

        func card(
            _ category: DocsCategory,
            label: String,
            direction: String
        ) -> any HTMLNode {
            HTML.a(["class": "\(block)__card \(block)__card--\(direction)", "href": category.href, "rel": direction == "next" ? "next" : "prev"]) {
                HTML.span(["class": "\(block)__label"]) { HTML.text(label) }
                HTML.span(["class": "\(block)__title"]) { HTML.text(category.label) }
                HTML.span(["class": "\(block)__summary"]) { HTML.text(category.description) }
            }
        }

        return HTML.nav(["class": block, "aria-label": lexicon.reading.previous + " / " + lexicon.reading.next]) {
            if let previous {
                card(previous, label: "← " + lexicon.reading.previous, direction: "previous")
            } else {
                HTML.span(["class": "\(block)__spacer", "aria-hidden": "true"]) {}
            }
            if let next {
                card(next, label: lexicon.reading.next + " →", direction: "next")
            }
        }
    }

    public static func stylesheet() -> CSSStyleSheet {
        let b = "." + block
        let card = "var(--wc-color-surface-raised, var(--surface-color))"
        let ink = "var(--wc-color-text, var(--text-color))"
        let soft = "var(--wc-color-text-muted, var(--muted-text-color))"
        let mark = "var(--wc-color-accent-mark, var(--link-color))"

        return CSSStyleSheet(
            rules: [
                themedRule(b, "display: grid; grid-template-columns: 1fr 1fr; gap: 14px; margin-top: clamp(40px, 6vw, 64px)"),
                themedRule("\(b)__card", "display: grid; gap: 4px; align-content: start; padding: 18px 20px; border-radius: var(--wc-radius-l, 16px); background: \(card); box-shadow: var(--wc-shadow-low); color: \(ink); text-decoration: none; transition: box-shadow var(--wc-duration-fast, 120ms) var(--wc-easing, ease)"),
                themedRule("\(b)__card:hover", "box-shadow: var(--wc-shadow-medium), inset 0 0 0 1px \(mark)"),
                themedRule("\(b)__card--next", "grid-column: 2; text-align: right"),
                themedRule("\(b)__label", "color: \(soft); font-size: var(--wc-label-size, .72rem); font-weight: var(--wc-label-weight, 650); letter-spacing: var(--wc-label-tracking, .08em); text-transform: var(--wc-label-case, uppercase)"),
                themedRule("\(b)__title", "font-weight: var(--wc-weight-strong, 650); font-size: var(--wc-size-m, 1rem)"),
                themedRule("\(b)__summary", "color: \(soft); font-size: .9rem; line-height: 1.45"),
            ],
            media: [
                CSSMedia(query: "(max-width: 640px)", rules: [
                    themedRule(b, "grid-template-columns: 1fr"),
                    themedRule("\(b)__card--next", "grid-column: 1"),
                    themedRule("\(b)__spacer", "display: none"),
                ]),
                CSSMedia(query: "print", rules: [themedRule(b, "display: none")]),
            ]
        )
    }
}
