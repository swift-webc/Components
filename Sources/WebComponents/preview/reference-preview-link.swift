import Constructors
import CSS
import DSL
import HTML
import JS
import References

public struct ReferencePreviewLink: ReusableComponent, Sendable {
    private enum ClassName {
        static let root = "wc-reference-preview"
        static let trigger = "wc-reference-preview__trigger"
        static let card = "wc-reference-preview__card"
        static let eyebrow = "wc-reference-preview__eyebrow"
        static let title = "wc-reference-preview__title"
        static let meta = "wc-reference-preview__meta"
        static let metaItem = "wc-reference-preview__meta-item"
        static let comments = "wc-reference-preview__comments"
        static let comment = "wc-reference-preview__comment"
        static let commentPointer = "wc-reference-preview__comment-pointer"
        static let footer = "wc-reference-preview__footer"
        static let anchorLink = "wc-reference-preview__anchor-link"
        static let named = "wc-reference-preview--named"
        static let claim = "wc-reference-preview__claim"
        static let quote = "wc-reference-preview__quote"
        static let withheld = "wc-reference-preview__withheld"
    }

    public let reference: any Referencable
    public let number: Int
    public let comments: [Reference.Comment]
    public let anchorHref: String?
    public let includeStyles: Bool
    public let presentation: Citation.Presentation
    public let lexicon: CitationLexicon

    public init(
        reference: any Referencable,
        number: Int,
        comments: [Reference.Comment] = [],
        anchorHref: String? = nil,
        includeStyles: Bool = true,
        presentation: Citation.Presentation = .numbered,
        lexicon: CitationLexicon = .dutch
    ) {
        self.presentation = presentation
        self.lexicon = lexicon
        self.reference = reference
        self.number = number
        self.comments = comments
        self.anchorHref = anchorHref
        self.includeStyles = includeStyles
    }

    public var nodes: ReusableComponentNodes {
        if case .text(let label) = presentation.label {
            return .body(
                [namedNode(label)],
                stylesheets: includeStyles ? [Self.stylesheet()] : []
            )
        }

        let cardID = self.cardID

        return .body(
            [
                HTML.sup(
                    [
                        "class": "\(ClassName.root) cite",
                        "data-cite": "\(number)",
                        "id": rootID
                    ]
                ) {
                    HTML.button(
                        [
                            "class": ClassName.trigger,
                            "type": "button",
                            "aria-label": "\(lexicon.show) \(number)",
                            "aria-describedby": cardID
                        ]
                    ) {
                        HTML.text("[\(number)]")
                    }

                    cardNode(eyebrow: "\(lexicon.source) \(number)")
                }
            ],
            stylesheets: includeStyles ? [Self.stylesheet()] : []
        )
    }

    public func node() -> any HTMLNode {
        nodes.body[0]
    }

    // Numbers inside and outside the list run separately, so ids do too.
    private var rootID: String {
        presentation.listed ? "cite-\(number)" : "cite-unlisted-\(number)"
    }

    private var cardID: String {
        presentation.listed ? "reference-preview-\(number)" : "reference-preview-unlisted-\(number)"
    }

    private func namedNode(
        _ label: String
    ) -> any HTMLNode {
        HTML.span(
            [
                "class": "\(ClassName.root) \(ClassName.named) cite",
                "data-cite": "\(number)",
                "id": rootID
            ]
        ) {
            HTML.a(
                Self.href(presentation, reference: reference, anchor: anchorHref),
                [
                    "class": ClassName.trigger,
                    "aria-describedby": cardID
                ]
            ) {
                HTML.text(label)
            }

            cardNode(eyebrow: lexicon.source)
        }
    }

    private static func href(
        _ presentation: Citation.Presentation,
        reference: any Referencable,
        anchor: String?
    ) -> String {
        let anchor = anchor ?? "#ref-\(reference.public_name_or_id)"

        return switch presentation.destination {
        case .page(let href): href
        case .source: reference.url.isEmpty ? anchor : reference.url
        case .references: presentation.listed ? anchor : reference.url
        }
    }

    /// A named citation nothing has resolved: the link, without a card.
    static func bareLink(
        _ citation: Citation
    ) -> any HTMLNode {
        guard case .text(let label) = citation.presentation.label else {
            return citation
        }

        return HTML.a(
            href(citation.presentation, reference: citation.reference, anchor: nil),
            ["class": "cite"]
        ) {
            HTML.text(label)
        }
    }

    private func cardNode(
        eyebrow: String
    ) -> any HTMLNode {
        HTML.span(
            [
                "class": ClassName.card,
                "id": cardID,
                "role": "note",
                "data-supplement": ""
            ]
        ) {
            HTML.span([ "class": ClassName.eyebrow ]) {
                HTML.text(reference.isRetracted ? "\(eyebrow) · \(lexicon.retracted)" : eyebrow)
            }

            titleNode()

            metaNodes()

            if let excerpt = presentation.excerpt {
                excerptNode(excerpt)
            }

            commentNodes()

            if let footer {
                HTML.span([ "class": ClassName.footer ]) {
                    HTML.a(
                        footer.href,
                        [ "class": ClassName.anchorLink ]
                    ) {
                        HTML.text(footer.label)
                    }
                }
            }
        }
    }

    private var footer: (href: String, label: String)? {
        if case .page(let href) = presentation.destination {
            return (href, lexicon.toPage)
        }

        guard presentation.listed, let anchorHref, !anchorHref.isEmpty else {
            return nil
        }

        return (anchorHref, lexicon.toReferences)
    }

    private static func quoteAttributes(
        _ language: String?
    ) -> HTMLAttribute {
        guard let language else {
            return ["class": ClassName.quote]
        }

        return ["class": ClassName.quote, "lang": language]
    }

    private func excerptNode(
        _ excerpt: Citation.Excerpt
    ) -> any HTMLNode {
        HTML.span([ "class": ClassName.claim ]) {
            HTMLInlineGroup(excerpt.claim)

            switch excerpt.quote {
            case .words(let words, let language):
                HTML.el(
                    .q,
                    Self.quoteAttributes(language)
                ) {
                    HTML.text(words)
                }
            case .withheld:
                HTML.span([ "class": ClassName.withheld ]) {
                    HTML.text(lexicon.withheld)
                }
            case nil:
                HTML.text("")
            }
        }
    }

    private func titleNode() -> any HTMLNode {
        if reference.url.isEmpty {
            return HTML.span([ "class": ClassName.title ]) {
                HTML.text(reference.title)
            }
        }

        return HTML.a(
            reference.url,
            [
                "class": ClassName.title,
                "target": "_blank",
                "rel": "noopener noreferrer"
            ]
        ) {
            HTML.text(reference.title)
        }
    }

    private func metaNodes() -> any HTMLNode {
        HTML.span([ "class": ClassName.meta ]) {
            if let author = reference.authorLine, !author.isEmpty {
                HTML.span([ "class": ClassName.metaItem ]) {
                    HTML.text(author)
                }
            }

            if let date = reference.dateISO8601, !date.isEmpty {
                HTML.el(
                    .time,
                    [
                        "class": ClassName.metaItem,
                        "datetime": date
                    ]
                ) {
                    HTML.text(date)
                }
            }

            if let standing = presentation.excerpt?.standing, !standing.isEmpty {
                HTML.span([ "class": ClassName.metaItem ]) {
                    HTML.text(standing)
                }
            }

            if let doi = reference.doi, !doi.isEmpty {
                HTML.span([ "class": ClassName.metaItem ]) {
                    HTML.text("DOI: \(doi)")
                }
            }
        }
    }

    private func commentNodes() -> any HTMLNode {
        HTML.span([ "class": ClassName.comments ]) {
            for comment in comments where !comment.text.isEmpty || !comment.locators.isEmpty {
                commentNode(comment)
            }
        }
    }

    private func commentNode(
        _ comment: Reference.Comment
    ) -> any HTMLNode {
        HTML.span([ "class": ClassName.comment ]) {
            if !comment.pointers.isEmpty {
                HTML.span([ "class": ClassName.commentPointer ]) {
                    HTML.text("[\(comment.pointers.map(String.init).joined(separator: ", "))]")
                }
            }

            if !comment.locators.isEmpty {
                HTML.span([ "class": ClassName.commentPointer ]) {
                    HTML.text(comment.locators.map(\.rendered).joined(separator: ", "))
                }
            }

            if !comment.text.isEmpty {
                HTML.text(comment.text)
            }
        }
    }

    public static func stylesheet() -> CSSStyleSheet {
        CSSStyleSheet(
            rules: CitationCluster.rules() + [
                CSS.rule(
                    ".wc-reference-preview, .wc-inline-preview, .cite, .footnote",
                    CSS.decl(
                        "scroll-margin-top", "calc(var(--wc-docs-sticky-offset, 112px) + 24px)")
                ),

                CSS.rule(
                    ".\(ClassName.root)",
                    CSS.decl("position", "relative"),
                    CSS.decl("display", "inline-block"),
                    CSS.decl("vertical-align", "super"),
                    CSS.decl("line-height", "1"),
                    CSS.decl("text-indent", "0"),
                    CSS.decl("--wc-reference-preview-surface", .raw(PreviewRoles.surface)),
                    CSS.decl("--wc-reference-preview-soft", .raw(PreviewRoles.soft)),
                    CSS.decl("--wc-reference-preview-border", .raw(PreviewRoles.border)),
                    CSS.decl("--wc-reference-preview-ink", .raw(PreviewRoles.ink)),
                    CSS.decl("--wc-reference-preview-muted", .raw(PreviewRoles.muted)),
                    CSS.decl("--wc-reference-preview-accent", .raw(PreviewRoles.link)),
                    CSS.decl("--wc-reference-preview-font-family", "var(--wc-font-body, \"Instrument Sans\", ui-sans-serif, system-ui, -apple-system, BlinkMacSystemFont, \"Segoe UI\", sans-serif)"),
                    CSS.decl("font-family", "var(--wc-reference-preview-font-family)")
                ),

                CSS.rule(
                    "[data-docs-paragraph-mode=\"book\"] .\(ClassName.card), [data-docs-paragraph-mode=\"book\"] .wc-inline-preview__card",
                    CSS.decl("font-family", "var(--wc-reference-preview-font-family)")
                ),

                CSS.rule(
                    "[data-docs-paragraph-mode=\"book\"] .\(ClassName.card) p, [data-docs-paragraph-mode=\"book\"] .\(ClassName.card) [data-docs-readable-paragraph], [data-docs-paragraph-mode=\"book\"] .wc-inline-preview__card p, [data-docs-paragraph-mode=\"book\"] .wc-inline-preview__card [data-docs-readable-paragraph]",
                    CSS.decl("margin-block", "0"),
                    CSS.decl("text-indent", "0"),
                    CSS.decl("text-align", "left"),
                    CSS.decl("text-align-last", "auto"),
                    CSS.decl("-webkit-text-align-last", "auto"),
                    CSS.decl("hyphens", "manual"),
                    CSS.decl("-webkit-hyphens", "manual"),
                    CSS.decl("overflow-wrap", "normal"),
                    CSS.decl("word-break", "normal")
                ),

                CSS.rule(
                    "[data-docs-paragraph-mode=\"book\"] .wc-inline-preview--footnote .wc-inline-preview__body, [data-docs-paragraph-mode=\"book\"] .wc-inline-preview--footnote .wc-inline-preview__text",
                    CSS.decl("font-family", "var(--wc-docs-reading-serif-font-family, ui-serif, Charter, \"Iowan Old Style\", \"Palatino Linotype\", Palatino, Georgia, \"Times New Roman\", serif)")
                ),

                CSS.rule(
                    ".\(CitationCluster.className) .\(ClassName.root)",
                    CSS.decl("vertical-align", "baseline"),
                    CSS.decl("text-indent", "0")
                ),

                CSS.rule(
                    ".\(CitationCluster.className) .\(ClassName.card)",
                    CSS.decl("text-align", "left"),
                    CSS.decl("text-indent", "0"),
                    CSS.decl("white-space", "normal"),
                    CSS.decl("overflow-wrap", "normal")
                ),

                CSS.rule(
                    ".\(CitationCluster.className) + .\(ClassName.root), .\(CitationCluster.className) + .wc-inline-preview",
                    CSS.decl("margin-inline-start", ".35em")
                ),

                CSS.rule(
                    ".\(ClassName.trigger)",
                    CSS.decl("-webkit-appearance", "none"),
                    CSS.decl("appearance", "none"),
                    CSS.decl("border", "0"),
                    CSS.decl("padding", "0"),
                    CSS.decl("margin", "0"),
                    CSS.decl("background", "transparent"),
                    CSS.decl("font", "inherit"),
                    CSS.decl("font-size", ".72em"),
                    CSS.decl("line-height", "1"),
                    CSS.decl("color", "var(--wc-reference-preview-accent)"),
                    CSS.decl("text-decoration", "none"),
                    CSS.decl("cursor", "pointer")
                ),

                // by name in the running text: a link like any other
                CSS.rule(
                    ".\(ClassName.named)",
                    CSS.decl("display", "inline"),
                    CSS.decl("vertical-align", "baseline"),
                    CSS.decl("line-height", "inherit")
                ),

                CSS.rule(
                    ".\(ClassName.named) .\(ClassName.trigger)",
                    CSS.decl("font-size", "inherit"),
                    CSS.decl("line-height", "inherit"),
                    CSS.decl("text-decoration", "underline"),
                    CSS.decl("text-decoration-thickness", ".06em"),
                    CSS.decl("text-underline-offset", ".16em")
                ),

                CSS.rule(
                    ".\(ClassName.claim)",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "6px"),
                    CSS.decl("font-size", ".86rem"),
                    CSS.decl("line-height", "1.45")
                ),

                CSS.rule(
                    ".\(ClassName.quote), .\(ClassName.withheld)",
                    CSS.decl("display", "block"),
                    CSS.decl("color", "var(--wc-reference-preview-muted)")
                ),

                CSS.rule(
                    ".\(ClassName.quote)",
                    CSS.decl("font-style", "italic")
                ),

                CSS.rule(
                    ".\(ClassName.trigger):hover, .\(ClassName.trigger):focus-visible",
                    CSS.decl("text-decoration", "underline"),
                    CSS.decl("text-decoration-thickness", ".08em"),
                    CSS.decl("text-underline-offset", ".16em")
                ),

                CSS.rule(
                    ".\(ClassName.card)",
                    CSS.decl("position", "fixed"),
                    CSS.decl("left", "var(--wc-preview-left, 50vw)"),
                    CSS.decl("top", "var(--wc-preview-top, 20vh)"),
                    CSS.decl("bottom", "auto"),
                    CSS.decl("z-index", "var(--z-overlay, 10000)"),
                    CSS.decl("box-sizing", "border-box"),
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "7px"),
                    CSS.decl("width", "min(420px, calc(100vw - 32px))"),
                    CSS.decl("min-width", "300px"),
                    CSS.decl("max-width", "calc(100vw - 28px)"),
                    CSS.decl("max-height", "min(62vh, 460px)"),
                    CSS.decl("overflow", "auto"),
                    CSS.decl("-webkit-overflow-scrolling", "touch"),
                    CSS.decl("scrollbar-width", "none"),
                    CSS.decl("overscroll-behavior", "contain"),
                    CSS.decl("padding", "14px"),
                    CSS.decl("border", "1px solid var(--wc-reference-preview-border)"),
                    CSS.decl("border-radius", .raw(PreviewRoles.radius)),
                    CSS.decl("background", "var(--wc-reference-preview-surface)"),
                    CSS.decl("box-shadow", .raw(PreviewRoles.shadow)),
                    CSS.decl("color", "var(--wc-reference-preview-ink)"),
                    CSS.decl("font-size", ".9rem"),
                    CSS.decl("font-weight", "400"),
                    CSS.decl("line-height", "1.35"),
                    CSS.decl("text-align", "left"),
                    CSS.decl("text-indent", "0"),
                    CSS.decl("white-space", "normal"),
                    CSS.decl("overflow-wrap", "normal"),
                    CSS.decl("opacity", "0"),
                    CSS.decl("visibility", "hidden"),

                    // CSS.decl("pointer-events", "auto"),
                    CSS.decl("pointer-events", "none"),

                    CSS.decl("transform", "translateX(-50%) translateY(8px) scale(.985)"),
                    CSS.decl("transform-origin", "center bottom"),
                    // At rest the card has no transition: a card styled late, restored, or re-themed hides instantly.
                    CSS.decl("transition", "none")
                ),

                CSS.rule(
                    ".\(ClassName.root)[data-preview-placement=\"below\"] .\(ClassName.card)",
                    CSS.decl("transform", "translateX(-50%) translateY(-8px) scale(.985)"),
                    CSS.decl("transform-origin", "center top")
                ),

                // CSS.rule(
                //     ".\(ClassName.root):hover .\(ClassName.card), .\(ClassName.root):focus-within .\(ClassName.card)",
                //     CSS.decl("opacity", "1"),
                //     CSS.decl("visibility", "visible"),
                //     CSS.decl("pointer-events", "auto"),
                //     CSS.decl("transform", "translateX(-50%) translateY(0) scale(1)"),
                //     CSS.decl("transition", "opacity .12s ease, transform .12s ease, visibility 0s linear 0s")
                // ),

                CSS.rule(
                    ".\(ClassName.root)[data-wc-preview-open=\"true\"] .\(ClassName.card)",
                    CSS.decl("opacity", "1"),
                    CSS.decl("visibility", "visible"),
                    CSS.decl("pointer-events", "auto"),
                    CSS.decl("transform", "translateX(-50%) translateY(0) scale(1)"),
                    CSS.decl("transition", "opacity .12s ease, transform .12s ease, visibility 0s linear 0s")
                ),

                CSS.rule(
                    ".\(ClassName.root)[data-preview-state=\"closing\"] .\(ClassName.card)",
                    CSS.decl("transition", "opacity .18s ease .24s, transform .18s ease .24s, visibility 0s linear .42s")
                ),

                CSS.rule(
                    ".\(ClassName.root)[data-preview-state=\"closing\"][data-preview-close-reason=\"superseded\"] .\(ClassName.card), .\(ClassName.root)[data-preview-state=\"closing\"][data-preview-close-reason=\"outside\"] .\(ClassName.card), .\(ClassName.root)[data-preview-state=\"closing\"][data-preview-close-reason=\"escape\"] .\(ClassName.card), .\(ClassName.root)[data-preview-state=\"closing\"][data-preview-close-reason=\"detached\"] .\(ClassName.card)",
                    CSS.decl("opacity", "0"),
                    CSS.decl("visibility", "hidden"),
                    CSS.decl("pointer-events", "none"),
                    CSS.decl("transition", "opacity 0s linear, transform 0s linear, visibility 0s linear")
                ),

                CSS.rule(
                    ".\(ClassName.card)::-webkit-scrollbar",
                    CSS.decl("display", "none")
                ),

                CSS.rule(
                    ".\(ClassName.card)::after",
                    CSS.decl("content", "\"\""),
                    CSS.decl("position", "absolute"),
                    CSS.decl("left", "var(--wc-preview-arrow-left, 50%)"),
                    CSS.decl("bottom", "-7px"),
                    CSS.decl("width", "14px"),
                    CSS.decl("height", "14px"),
                    CSS.decl("border-right", "1px solid var(--wc-reference-preview-border)"),
                    CSS.decl("border-bottom", "1px solid var(--wc-reference-preview-border)"),
                    CSS.decl("background", "var(--wc-reference-preview-surface)"),
                    CSS.decl("transform", "translateX(-50%) rotate(45deg)")
                ),

                CSS.rule(
                    ".\(ClassName.root)[data-preview-placement=\"below\"] .\(ClassName.card)::after",
                    CSS.decl("top", "-7px"),
                    CSS.decl("bottom", "auto"),
                    CSS.decl("border-right", "0"),
                    CSS.decl("border-bottom", "0"),
                    CSS.decl("border-left", "1px solid var(--wc-reference-preview-border)"),
                    CSS.decl("border-top", "1px solid var(--wc-reference-preview-border)")
                ),

                CSS.rule(
                    ".\(ClassName.eyebrow)",
                    CSS.decl("font-size", ".68rem"),
                    CSS.decl("font-weight", "780"),
                    CSS.decl("letter-spacing", ".08em"),
                    CSS.decl("line-height", "1.1"),
                    CSS.decl("text-transform", "uppercase"),
                    CSS.decl("color", "var(--wc-reference-preview-muted)")
                ),

                CSS.rule(
                    ".\(ClassName.title)",
                    CSS.decl("display", "block"),
                    CSS.decl("width", "auto"),
                    CSS.decl("min-width", "0"),
                    CSS.decl("max-width", "100%"),
                    CSS.decl("font-size", ".98rem"),
                    CSS.decl("font-weight", "820"),
                    CSS.decl("letter-spacing", "-.01em"),
                    CSS.decl("line-height", "1.15"),
                    CSS.decl("color", "var(--wc-reference-preview-ink)"),
                    CSS.decl("text-decoration", "none"),
                    CSS.decl("white-space", "normal"),
                    CSS.decl("overflow-wrap", "anywhere"),
                    CSS.decl("word-break", "normal")
                ),

                CSS.rule(
                    "a.\(ClassName.title):hover, a.\(ClassName.title):focus-visible",
                    CSS.decl("color", "var(--wc-reference-preview-accent)"),
                    CSS.decl("text-decoration", "underline"),
                    CSS.decl("text-decoration-thickness", ".08em"),
                    CSS.decl("text-underline-offset", ".18em")
                ),

                CSS.rule(
                    ".\(ClassName.meta)",
                    CSS.decl("display", "flex"),
                    CSS.decl("flex-wrap", "wrap"),
                    CSS.decl("gap", "5px"),
                    CSS.decl("min-width", "0"),
                    CSS.decl("max-width", "100%"),
                    CSS.decl("white-space", "normal")
                ),

                CSS.rule(
                    ".\(ClassName.metaItem)",
                    CSS.decl("box-sizing", "border-box"),
                    CSS.decl("display", "inline-block"),
                    CSS.decl("width", "fit-content"),
                    CSS.decl("max-width", "100%"),
                    CSS.decl("padding", "3px 7px"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("font-size", ".68rem"),
                    CSS.decl("font-weight", "720"),
                    CSS.decl("line-height", "1.1"),
                    CSS.decl("white-space", "normal"),
                    CSS.decl("overflow-wrap", "anywhere"),
                    CSS.decl("word-break", "normal"),
                    CSS.decl("color", "var(--wc-reference-preview-accent)"),
                    CSS.decl("background", "color-mix(in srgb, var(--wc-reference-preview-accent) 10%, transparent)")
                ),

                CSS.rule(
                    ".\(ClassName.comments)",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "6px"),
                    CSS.decl("margin-top", "2px")
                ),

                CSS.rule(
                    ".\(ClassName.comment)",
                    CSS.decl("display", "block"),
                    CSS.decl("padding", "8px 10px"),
                    CSS.decl("border", "1px solid var(--wc-reference-preview-border)"),
                    CSS.decl("border-radius", "12px"),
                    CSS.decl("background", "color-mix(in srgb, var(--wc-reference-preview-soft) 60%, transparent)"),
                    CSS.decl("font-size", ".82rem"),
                    CSS.decl("line-height", "1.4"),
                    CSS.decl("color", "var(--wc-reference-preview-muted)")
                ),

                CSS.rule(
                    ".\(ClassName.commentPointer)",
                    CSS.decl("margin-right", "5px"),
                    CSS.decl("font-weight", "780"),
                    CSS.decl("color", "var(--wc-reference-preview-accent)")
                ),

                CSS.rule(
                    ".\(ClassName.footer)",
                    CSS.decl("display", "flex"),
                    CSS.decl("justify-content", "flex-start"),
                    CSS.decl("padding-top", "2px")
                ),

                CSS.rule(
                    ".\(ClassName.anchorLink)",
                    CSS.decl("font-size", ".74rem"),
                    CSS.decl("font-weight", "720"),
                    CSS.decl("line-height", "1.2"),
                    CSS.decl("color", "var(--wc-reference-preview-accent)"),
                    CSS.decl("text-decoration", "none")
                ),

                CSS.rule(
                    ".\(ClassName.anchorLink):hover, .\(ClassName.anchorLink):focus-visible",
                    CSS.decl("text-decoration", "underline"),
                    CSS.decl("text-decoration-thickness", ".08em"),
                    CSS.decl("text-underline-offset", ".18em")
                )
            ],
            media: [
                CSS.media(
                    "(max-width: 640px)",
                    CSS.rule(
                        ".\(ClassName.card)",
                        CSS.decl("left", "max(14px, env(safe-area-inset-left))"),
                        CSS.decl("right", "max(14px, env(safe-area-inset-right))"),
                        CSS.decl("top", "auto"),
                        CSS.decl("bottom", "calc(88px + env(safe-area-inset-bottom))"),
                        CSS.decl("width", "auto"),
                        CSS.decl("min-width", "0"),
                        CSS.decl("max-width", "none"),
                        CSS.decl("max-height", "min(52vh, 420px)"),
                        CSS.decl("overflow", "auto"),
                        CSS.decl("transform", "translateY(8px) scale(.985)"),
                        CSS.decl("transform-origin", "center bottom")
                    ),

                    // CSS.rule(
                    //     ".\(ClassName.root):hover .\(ClassName.card), .\(ClassName.root):focus-within .\(ClassName.card)",
                    //     CSS.decl("transform", "translateY(0) scale(1)")
                    // ),

                    CSS.rule(
                        ".\(ClassName.root)[data-wc-preview-open=\"true\"] .\(ClassName.card)",
                        CSS.decl("transform", "translateY(0) scale(1)")
                    ),

                    CSS.rule(
                        ".\(ClassName.card)::after",
                        CSS.decl("display", "none")
                    )
                )
            ]
        )
    }
}

public struct ReferencePreviewLinkScript: ReusableComponent {
    public init() {}

    public var nodes: ReusableComponentNodes {
        PreviewCoordinatorScript().nodes
    }
}

// public struct ReferencePreviewLinkScript: ReusableComponent {
//     public init() {}

//     public var nodes: ReusableComponentNodes {
//         .init(
//             scripts: [
//                 JSSource(Self.source).as_inline_script()
//             ]
//         )
//     }

//     private static let source = #"""
//     (() => {
//         if (window.wcReferencePreviewLink?.initialized) return;

//         const rootSelector = '.wc-reference-preview';
//         const triggerSelector = '.wc-reference-preview__trigger';
//         const cardSelector = '.wc-reference-preview__card';
//         const sheetQuery = '(max-width: 640px)';
//         const margin = 14;
//         const gap = 12;

//         function clamp(value, min, max) {
//             if (max < min) return min;
//             return Math.min(Math.max(value, min), max);
//         }

//         function viewportBox() {
//             const visual = window.visualViewport;

//             if (visual) {
//                 return {
//                     left: visual.offsetLeft,
//                     top: visual.offsetTop,
//                     width: visual.width,
//                     height: visual.height
//                 };
//             }

//             return {
//                 left: 0,
//                 top: 0,
//                 width: document.documentElement.clientWidth || window.innerWidth,
//                 height: window.innerHeight
//             };
//         }

//         function isSheetMode() {
//             return window.matchMedia?.(sheetQuery).matches ?? false;
//         }

//         function position(root) {
//             if (!root) return;

//             const trigger = root.querySelector(triggerSelector) || root;
//             const card = root.querySelector(cardSelector);

//             if (!trigger || !card) return;

//             if (isSheetMode()) {
//                 root.setAttribute('data-preview-placement', 'sheet');
//                 return;
//             }

//             const triggerRect = trigger.getBoundingClientRect();
//             const cardRect = card.getBoundingClientRect();
//             const viewport = viewportBox();

//             const cardWidth = Math.min(
//                 Math.max(cardRect.width || 1, 1),
//                 Math.max(viewport.width - margin * 2, 1)
//             );

//             const cardHeight = Math.min(
//                 Math.max(cardRect.height || 1, 1),
//                 Math.max(viewport.height - margin * 2, 1)
//             );

//             const idealCenterX = triggerRect.left + triggerRect.width / 2;
//             const minCenterX = viewport.left + margin + cardWidth / 2;
//             const maxCenterX = viewport.left + viewport.width - margin - cardWidth / 2;
//             const centerX = clamp(idealCenterX, minCenterX, maxCenterX);

//             const topLimit = viewport.top + margin;
//             const bottomLimit = viewport.top + viewport.height - margin;
//             const spaceAbove = triggerRect.top - topLimit - gap;
//             const spaceBelow = bottomLimit - triggerRect.bottom - gap;

//             const placement = spaceAbove < cardHeight && spaceBelow > spaceAbove
//                 ? 'below'
//                 : 'above';

//             const rawTop = placement === 'above'
//                 ? triggerRect.top - gap - cardHeight
//                 : triggerRect.bottom + gap;

//             const top = clamp(rawTop, topLimit, bottomLimit - cardHeight);
//             const cardLeft = centerX - cardWidth / 2;
//             const arrowLeft = clamp(idealCenterX - cardLeft, 18, cardWidth - 18);

//             root.style.setProperty('--wc-preview-left', `${centerX}px`);
//             root.style.setProperty('--wc-preview-top', `${top}px`);
//             root.style.setProperty('--wc-preview-arrow-left', `${arrowLeft}px`);
//             root.setAttribute('data-preview-placement', placement);
//         }

//         function rootFromEvent(event) {
//             return event.target?.closest?.(rootSelector) || null;
//         }

//         function activeRoots() {
//             return Array.from(document.querySelectorAll(rootSelector)).filter(root => {
//                 return root.matches(':hover') || root.contains(document.activeElement);
//             });
//         }

//         function updateActive() {
//             activeRoots().forEach(position);
//         }

//         function init(scope = document) {
//             const roots = scope.matches?.(rootSelector)
//                 ? [scope]
//                 : Array.from(scope.querySelectorAll?.(rootSelector) || []);

//             roots.forEach(root => {
//                 if (root.matches(':hover') || root.contains(document.activeElement)) {
//                     position(root);
//                 }
//             });
//         }

//         document.addEventListener(
//             'mouseover',
//             event => {
//                 const root = rootFromEvent(event);
//                 if (root) position(root);
//             },
//             true
//         );

//         document.addEventListener(
//             'focusin',
//             event => {
//                 const root = rootFromEvent(event);
//                 if (root) position(root);
//             },
//             true
//         );

//         document.addEventListener(
//             'touchstart',
//             event => {
//                 const root = rootFromEvent(event);
//                 if (root) position(root);
//             },
//             { capture: true, passive: true }
//         );

//         window.addEventListener('resize', updateActive, { passive: true });
//         window.addEventListener('scroll', updateActive, true);

//         if (window.visualViewport) {
//             window.visualViewport.addEventListener('resize', updateActive, { passive: true });
//             window.visualViewport.addEventListener('scroll', updateActive, { passive: true });
//         }

//         if (document.readyState === 'loading') {
//             document.addEventListener('DOMContentLoaded', () => init());
//         } else {
//             init();
//         }

//         window.wcReferencePreviewLink = {
//             initialized: true,
//             init,
//             position,
//             updateActive
//         };
//     })();
//     """#
// }
