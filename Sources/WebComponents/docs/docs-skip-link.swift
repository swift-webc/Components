import Constructors
import CSS
import HTML

/// The skip link every docs page starts with: hidden until focused, it
/// jumps past the header and navigation to `<main id="content">`.
public struct DocsSkipLink:
    ReusableComponent,
    Sendable
{
    public static let block = "wc-docs-skip-link"
    /// The id every docs `<main>` carries.
    public static let target = "content"

    public let lexicon: DocsLexicon
    public let includeStyles: Bool

    public init(
        lexicon: DocsLexicon = .english,
        includeStyles: Bool = true
    ) {
        self.lexicon = lexicon
        self.includeStyles = includeStyles
    }

    public var nodes: ReusableComponentNodes {
        .body(
            [
                HTML.a("#\(Self.target)", ["class": Self.block]) {
                    HTML.text(lexicon.skipToContent)
                },
            ],
            stylesheets: includeStyles ? [Self.stylesheet()] : []
        )
    }

    public static func stylesheet() -> CSSStyleSheet {
        CSSStyleSheet(
            rules: [
                CSS.rule(
                    ".\(block)",
                    CSS.decl("position", "absolute"),
                    CSS.decl("top", "8px"),
                    CSS.decl("left", "16px"),
                    CSS.decl("z-index", "10000"),
                    CSS.decl("padding", ".6rem 1rem"),
                    CSS.decl("border", "1px solid var(--wc-color-text, var(--text-color, #202124))"),
                    CSS.decl("border-radius", "8px"),
                    CSS.decl("background", "var(--wc-color-surface, var(--background-color, #ffffff))"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color, #202124))"),
                    CSS.decl("font-weight", "700"),
                    CSS.decl("text-decoration", "none"),
                    CSS.decl("transform", "translateY(-200%)")
                ),

                CSS.rule(
                    ".\(block):focus",
                    CSS.decl("transform", "none")
                ),

                CSS.rule(
                    ".\(block):focus-visible",
                    CSS.decl("outline", "2px solid var(--wc-color-text, var(--text-color, #202124))"),
                    CSS.decl("outline-offset", "2px")
                )
            ]
        )
    }
}
