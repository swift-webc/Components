import CSS
import DSL

/// The colours, radius and shadow every preview (hover cards, link and
/// reference previews) and the references list read: the theme's roles,
/// and behind them the docs-era variables (`--surface-color`, …) for sites
/// not on the theme yet, and behind those the standard light value.
enum PreviewRoles {
    static let surface = role(.surface_raised, legacy: "--surface-color")
    static let soft = role(.surface_soft, legacy: "--surface-soft-color")
    static let border = role(.border_subtle, legacy: "--border-color")
    static let ink = role(.text, legacy: "--text-color")
    static let muted = role(.text_muted, legacy: "--muted-text-color")
    static let link = role(.link, legacy: "--link-color")
    static let accent = role(.accent, legacy: "--link-color")
    static let success = role(.success, legacy: "--success")
    static let warning = role(.warning, legacy: "--warning")
    static let danger = role(.danger, legacy: "--danger")
    static let mono = CSSTheme.value(.font(.mono)).description
    static let radius = CSSTheme.value(.radius(.l)).description
    static let radiusSmall = CSSTheme.value(.radius(.s)).description
    static let shadow = CSSTheme.value(.shadow(.high)).description

    /// Scrolls, without a bar: a preview is short, and a bar beside it
    /// reads as a frame.
    static let hiddenScrollbar: [CSSDeclaration] = [
        themed("scrollbar-width", "none"),
        themed("overscroll-behavior", "contain"),
    ]

    static func role(
        _ color: Theme.Tokens.Color,
        legacy: String
    ) -> String {
        CSSTheme.value(.color(color), legacy: legacy).description
    }

    /// The small card that opens above an inline term (`ArticleHoverCard`,
    /// `DocsHoverCard`): a raised surface with a caret, title in the text
    /// colour, the text under it muted.
    static func inlineCard(
        root: String,
        text: String,
        zIndex: Int
    ) -> CSSStyleSheet {
        let card = root + "__card"
        let reveal = root + ":hover " + card + ", " + root + ":focus-within " + card

        return CSSStyleSheet(rules: [
            themedRule(
                root,
                """
                position: relative;
                display: inline-block
                """
            ),
            themedRule(
                root + "__link",
                """
                color: \(link);
                text-decoration: underline;
                text-decoration-thickness: .08em;
                text-underline-offset: .18em;
                text-decoration-color: color-mix(in oklab, \(link) 45%, transparent)
                """
            ),
            themedRule(
                root + "__link:hover, " + root + "__link:focus-visible",
                """
                text-decoration-color: \(link)
                """
            ),
            themedRule(
                card,
                """
                position: absolute;
                left: 0;
                bottom: calc(100% + 12px);
                z-index: \(zIndex);
                display: flex;
                gap: 12px;
                align-items: flex-start;
                box-sizing: border-box;
                width: max-content;
                min-width: 240px;
                max-width: min(360px, calc(100vw - 32px));
                padding: 14px 16px;
                border: 1px solid \(border);
                border-radius: \(radius);
                background: \(surface);
                color: \(ink);
                box-shadow: \(shadow);
                font-size: 14px;
                font-weight: 400;
                font-style: normal;
                line-height: 1.45;
                letter-spacing: normal;
                text-align: left;
                text-indent: 0;
                text-decoration: none;
                white-space: normal;
                opacity: 0;
                visibility: hidden;
                pointer-events: none;
                transform: translateY(6px) scale(.985);
                transform-origin: 18px 100%;
                transition: opacity 140ms ease, transform 140ms ease, visibility 0s linear 140ms
                """
            ),
            themedRule(
                reveal,
                """
                opacity: 1;
                visibility: visible;
                pointer-events: auto;
                transform: none;
                transition: opacity 140ms ease, transform 140ms ease, visibility 0s
                """
            ),
            themedRule(
                card + "::after",
                """
                content: "";
                position: absolute;
                left: 18px;
                top: 100%;
                width: 10px;
                height: 10px;
                background: \(surface);
                border-right: 1px solid \(border);
                border-bottom: 1px solid \(border);
                transform: translateY(-50%) rotate(45deg)
                """
            ),
            themedRule(
                root + "__thumb",
                """
                width: 56px;
                height: 56px;
                flex: 0 0 auto;
                border-radius: \(radiusSmall);
                object-fit: cover;
                border: 1px solid \(border)
                """
            ),
            themedRule(
                root + "__meta",
                """
                display: flex;
                flex-direction: column;
                gap: 4px;
                min-width: 0
                """
            ),
            themedRule(
                root + "__title",
                """
                font-weight: 650;
                font-size: 15px;
                line-height: 1.25;
                color: \(ink)
                """
            ),
            themedRule(
                root + "__" + text,
                """
                font-size: 13.5px;
                line-height: 1.5;
                color: \(muted)
                """
            ),
            themedRule(
                root + "__" + text + " p",
                """
                margin: 0
                """
            ),
        ], media: [reducedMotion(card)])
    }

    /// No movement for readers who ask for none.
    static func reducedMotion(
        _ selectors: String...
    ) -> CSSMedia {
        CSSMedia(
            query: "(prefers-reduced-motion: reduce)",
            rules: selectors.map { themedRule($0, "transition: none") }
        )
    }
}
