import Constructors
import CSS
import HTML

public struct DocsReferenceSection: SelectableComponent {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-docs-reference-section"

    public let references: [Reference]
    public let footnotes: [FootnoteReference]
    public let title: String
    public let footnotesTitle: String
    public let includeStyles: Bool

    public init(
        references: [Reference],
        footnotes: [FootnoteReference] = [],
        title: String,
        footnotesTitle: String = "Notes",
        includeStyles: Bool = true
    ) {
        self.references = references
        self.footnotes = footnotes
        self.title = title
        self.footnotesTitle = footnotesTitle
        self.includeStyles = includeStyles
    }

    public var nodes: ReusableComponentNodes {
        guard !references.isEmpty || !footnotes.isEmpty else {
            return .init()
        }

        return .body(
            [
                HTML.section(
                    [
                        "id": "references",
                        "class": "docs-reference-section \(Self.block)",
                        "data-docs-section": "references",
                        "data-scroll-section": "references"
                    ]
                ) {
                    if !footnotes.isEmpty {
                        HTML.div([ "class": "\(Self.block)__group \(Self.block)__group--footnotes" ]) {
                            HTML.h2 {
                                HTML.text(footnotesTitle)
                            }

                            HTML.ol([ "class": "footnotes-list \(Self.block)__list \(Self.block)__notes-list" ]) {
                                for footnote in footnotes {
                                    footnote
                                }
                            }
                        }
                    }

                    if !references.isEmpty {
                        HTML.div([ "class": "\(Self.block)__group \(Self.block)__group--references" ]) {
                            HTML.h2 {
                                HTML.text(title)
                            }

                            HTML.ol([ "class": "refs-list \(Self.block)__list \(Self.block)__refs-list" ]) {
                                for reference in references {
                                    reference
                                }
                            }
                        }
                    }
                }
            ],
            stylesheets: includeStyles ? [Self.stylesheet(), ReferenceReviewNotes.stylesheet()] : []
        )
    }

    /// A references list in the reading column: hairlines between
    /// entries, not boxes; the citation number as a small chip before the
    /// title; author, date and DOI on one muted line. Jumping to an entry
    /// (`:target`) marks it with the link colour. Colours from the theme,
    /// behind it the docs-era variables (`PreviewRoles`).
    public static func stylesheet() -> CSSStyleSheet {
        let root = "." + block
        let items = "\(root) .ref-item, \(root) .footnote-item"
        let chips = "\(root) .ref-backlink, \(root) .footnote-backlink"
        let link = PreviewRoles.link
        let border = PreviewRoles.border

        return CSSStyleSheet(
            rules: [
                themedRule(
                    root,
                    """
                    margin-top: 64px;
                    padding-top: 32px;
                    border-top: 1px solid \(border);
                    color: \(PreviewRoles.ink);
                    scroll-margin-top: calc(var(--wc-docs-sticky-offset, 112px) + 24px)
                    """
                ),
                themedRule("\(root)__group + \(root)__group", "margin-top: 40px"),
                themedRule(
                    "\(root) h2",
                    """
                    margin: 0 0 6px;
                    font-size: 1.35rem;
                    letter-spacing: -.02em
                    """
                ),
                themedRule(
                    "\(root)__list",
                    """
                    list-style: none;
                    margin: 0 -12px;
                    padding: 0
                    """
                ),
                themedRule(
                    items,
                    """
                    margin: 0;
                    padding: 14px 12px;
                    border-bottom: 1px solid \(border);
                    border-radius: \(PreviewRoles.radiusSmall);
                    font-size: .95rem;
                    line-height: 1.55;
                    scroll-margin-top: calc(var(--wc-docs-sticky-offset, 112px) + 24px);
                    transition: background-color 400ms ease, box-shadow 400ms ease
                    """
                ),
                themedRule("\(root) .ref-item:last-child, \(root) .footnote-item:last-child", "border-bottom-color: transparent"),
                themedRule(
                    "\(root) .ref-item:target, \(root) .footnote-item:target",
                    """
                    background: color-mix(in oklab, \(link) 8%, transparent);
                    box-shadow: inset 3px 0 0 \(link)
                    """
                ),
                themedRule(
                    chips,
                    """
                    display: inline-block;
                    margin-right: .5em;
                    padding: 0 .42em;
                    border-radius: \(PreviewRoles.radiusSmall);
                    background: color-mix(in oklab, \(link) 10%, transparent);
                    color: \(link);
                    font-family: \(PreviewRoles.mono);
                    font-size: .78em;
                    font-weight: 600;
                    font-variant-numeric: tabular-nums;
                    line-height: 1.6;
                    vertical-align: .08em;
                    text-decoration: none
                    """
                ),
                themedRule(
                    "\(root) .ref-backlink:hover, \(root) .ref-backlink:focus-visible, \(root) .footnote-backlink:hover, \(root) .footnote-backlink:focus-visible",
                    "background: color-mix(in oklab, \(link) 18%, transparent)"
                ),
                themedRule("\(root) .ref-backlink--empty", "display: none"),
                themedRule(
                    "\(root) .ref-label",
                    """
                    margin-bottom: 2px;
                    color: \(PreviewRoles.muted);
                    font-size: .8rem;
                    font-weight: 600;
                    letter-spacing: .01em
                    """
                ),
                themedRule(
                    "\(root) .ref-title",
                    """
                    font-weight: 600;
                    line-height: 1.4
                    """
                ),
                themedRule(
                    "\(root) .ref-title > a:not(.ref-backlink)",
                    """
                    color: inherit;
                    text-decoration: none
                    """
                ),
                themedRule(
                    "\(root) .ref-title > a:not(.ref-backlink):hover, \(root) .ref-title > a:not(.ref-backlink):focus-visible",
                    """
                    color: \(link);
                    text-decoration: underline;
                    text-decoration-thickness: .08em;
                    text-underline-offset: .16em
                    """
                ),
                themedRule(
                    "\(root) .ref-meta",
                    """
                    display: flex;
                    flex-wrap: wrap;
                    margin-top: 3px;
                    color: \(PreviewRoles.muted);
                    font-size: .88rem
                    """
                ),
                themedRule("\(root) .ref-author, \(root) .ref-date, \(root) .ref-doi", "margin: 0"),
                themedRule("\(root) .ref-meta > :not(:last-child)::after", "content: \"·\"; margin: 0 .5em"),
                themedRule("\(root) .ref-doi", "font-family: \(PreviewRoles.mono); font-size: .92em"),
                themedRule(
                    "\(root) .ref-comment",
                    """
                    margin-top: 10px;
                    padding: 8px 12px;
                    border-left: 2px solid \(border);
                    color: \(PreviewRoles.muted);
                    font-size: .9rem
                    """
                ),
                themedRule("\(root) .footnote-text", "line-height: 1.55"),
            ],
            media: [PreviewRoles.reducedMotion(items)]
        )
    }
}
