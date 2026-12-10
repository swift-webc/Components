import CSS

/// The legal document on its own tokens (`--wc-legal-document-<token>`),
/// each defaulting to a theme role: inside a themed page it takes the
/// theme's surface, text, rules and fonts; a site without the theme sets
/// the tokens itself.
extension LegalDocument: ThemedComponent {
    public enum Token: String, CaseIterable, Sendable {
        case surface
        case ink
        case muted
        case border
        case link
        case body_font = "body-font"
        case heading_font = "heading-font"
        case heading_weight = "heading-weight"
        case heading_style = "heading-style"
        case preview_ground = "preview-ground"
        case preview_lift = "preview-lift"
        case preview_radius = "preview-radius"
        case unresolved
        /// How far below a sticky header a section lands when linked.
        case anchor_offset = "anchor-offset"
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .surface: return .role(.color(.surface))
        case .ink: return .role(.color(.text))
        case .muted: return .role(.color(.text_muted))
        case .border: return .role(.color(.border_subtle))
        case .link: return .role(.color(.link))
        case .body_font: return .literal("inherit")
        case .heading_font: return .role(.font(.heading))
        case .heading_weight: return .role(.weight(.heading))
        case .heading_style: return .role(.headingStyle)
        case .preview_ground: return .role(.color(.surface_overlay))
        case .preview_lift: return .role(.shadow(.medium))
        case .preview_radius: return .role(.radius(.m))
        case .unresolved: return .role(.color(.danger))
        case .anchor_offset: return .literal("88px")
        }
    }
}

public extension LegalDocument {
    static func stylesheet()
        -> CSSStyleSheet
    {
        func e(_ name: String) -> String { "." + block + "__" + name }
        let root = "." + block
        let heading = "font-family: \(token(.heading_font)); font-weight: \(token(.heading_weight)); font-style: \(token(.heading_style))"
        let anchor = "scroll-margin-top: \(token(.anchor_offset))"

        return CSSStyleSheet(
            rules: [
                themedRule(root, "box-sizing: border-box; width: min(880px, 100%); margin: 0 auto; padding: clamp(24px, 5vw, 56px) clamp(18px, 5vw, 52px); color: \(token(.ink)); background: \(token(.surface)); font-family: \(token(.body_font)); font-size: 1rem; line-height: 1.7"),
                themedRule(root + " *", "box-sizing: border-box"),

                themedRule(e("header"), "padding-bottom: 28px; border-bottom: 1px solid \(token(.border))"),
                themedRule(e("title"), "margin: 0; max-width: 18ch; \(heading); font-size: clamp(2.15rem, 6vw, 3.4rem); line-height: 1.02; letter-spacing: -.035em; text-wrap: balance"),
                themedRule(e("lead"), "max-width: 68ch; margin: 16px 0 0; font-size: 1.06rem; line-height: 1.65; color: \(token(.muted))"),
                themedRule(e("revision"), "display: flex; flex-wrap: wrap; gap: 8px 26px; margin: 26px 0 0; padding: 0; font-variant-numeric: tabular-nums"),
                themedRule(e("revision-field"), "display: grid; grid-template-columns: auto auto; gap: 8px; align-items: baseline"),
                themedRule(e("revision") + " dt", "margin: 0; font-size: .72rem; font-weight: 750; letter-spacing: .08em; text-transform: uppercase; color: \(token(.muted))"),
                themedRule(e("revision") + " dd", "margin: 0; font-size: .88rem; font-weight: 600"),

                themedRule(e("contents"), "margin: 0 0 42px; padding: 22px 0 24px; border-bottom: 1px solid \(token(.border))"),
                themedRule(e("contents-title"), "margin: 0 0 12px; font-size: .72rem; font-weight: 800; letter-spacing: .09em; text-transform: uppercase; color: \(token(.muted))"),
                themedRule(e("contents-list"), "display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 7px 26px; margin: 0; padding-left: 0; list-style: none"),
                themedRule(e("contents-list") + " li", "padding-left: 0; color: \(token(.muted))"),
                themedRule(e("contents-list") + " a", "color: \(token(.link)); text-decoration: none"),
                themedRule(e("contents-list") + " a:hover, " + e("contents-list") + " a:focus-visible", "text-decoration: underline; text-underline-offset: 3px"),

                themedRule(e("section"), "padding: 34px 0 38px; \(anchor)"),
                themedRule(e("section") + " + " + e("section"), "border-top: 1px solid \(token(.border))"),
                themedRule(e("section-heading"), "display: grid; grid-template-columns: auto minmax(0, 1fr); column-gap: 18px; align-items: baseline; margin: 0 0 19px; \(heading); font-size: clamp(1.28rem, 3vw, 1.62rem); line-height: 1.22; letter-spacing: -.018em; text-wrap: balance"),
                themedRule(e("section-number"), "font-variant-numeric: tabular-nums; white-space: nowrap; color: \(token(.muted))"),
                themedRule(e("section-body"), "max-width: 76ch"),
                themedRule(e("section-body") + " > :first-child", "margin-top: 0"),
                themedRule(e("section-body") + " > :last-child", "margin-bottom: 0"),
                themedRule(e("section-body") + " p", "margin: 0 0 1rem"),
                themedRule(e("section-body") + " ul, " + e("section-body") + " ol", "margin: .7rem 0 1.15rem; padding-left: 1.35rem"),
                themedRule(e("section-body") + " li + li", "margin-top: .45rem"),

                themedRule(e("section-ref") + ", " + e("definition-ref"), "color: \(token(.link)); text-decoration: underline; text-decoration-thickness: 1px; text-underline-offset: 3px"),
                themedRule(e("definition-ref"), "text-decoration-style: dotted"),
                themedRule(e("definition-ref-wrap"), "position: relative; display: inline"),
                themedRule(e("definition-preview"), "position: absolute; left: 0; bottom: calc(100% + 10px); z-index: 50; display: grid; gap: 4px; width: min(360px, 82vw); padding: 12px 14px; border: 1px solid \(token(.border)); border-radius: \(token(.preview_radius)); background: \(token(.preview_ground)); box-shadow: \(token(.preview_lift)); color: \(token(.ink)); opacity: 0; visibility: hidden; pointer-events: none; transform: translateY(5px); transition: opacity 120ms ease, transform 120ms ease, visibility 0s linear 120ms"),
                themedRule(e("definition-ref-wrap") + ":hover " + e("definition-preview") + ", " + e("definition-ref-wrap") + ":focus-within " + e("definition-preview"), "opacity: 1; visibility: visible; transform: translateY(0); transition: opacity 120ms ease, transform 120ms ease, visibility 0s"),
                themedRule(e("definition-preview-term"), "font-size: .9rem; line-height: 1.25"),
                themedRule(e("definition-preview-meaning"), "font-size: .82rem; line-height: 1.45; color: \(token(.muted))"),

                themedRule(e("definitions"), "margin: 1.15rem 0 0; padding: 0"),
                themedRule(e("definition"), "display: grid; grid-template-columns: minmax(130px, .34fr) minmax(0, 1fr); gap: 18px 28px; padding: 17px 0; border-top: 1px solid \(token(.border)); \(anchor)"),
                themedRule(e("definition-term"), "margin: 0; \(heading)"),
                themedRule(e("definition-term") + " dfn", "font-style: normal"),
                themedRule(e("definition-body"), "margin: 0"),
                themedRule(e("definition-meaning"), "margin: 0"),
                themedRule(e("definition-body") + " > :first-child", "margin-top: 0"),
                themedRule(e("definition-body") + " > :last-child", "margin-bottom: 0"),

                themedRule(e("unresolved-ref"), "padding: 0 .2em; border-radius: 4px; background: color-mix(in srgb, \(token(.unresolved)) 10%, transparent); color: \(token(.unresolved)); font-family: \(themeValue(.font(.mono))); font-size: .9em"),
            ],
            media: [
                CSS.media(
                    "(max-width: 700px)",
                    themedRule(e("contents-list"), "grid-template-columns: 1fr"),
                    themedRule(e("definition"), "grid-template-columns: 1fr; gap: 6px")
                ),
            ]
        )
    }
}
