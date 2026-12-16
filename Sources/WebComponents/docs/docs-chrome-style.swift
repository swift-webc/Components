import CSS

public extension DocsSite {
    /// The docs chrome on the theme, as the Kennisbank concept has it, for
    /// any docs site: the header (`DocsSite.Header`, BEM on `block`) as a
    /// glass bar with the chapter's progress as a hairline and, past the
    /// hero, "Kern · nog 4 min" in place of the links; the hero's facts;
    /// the contents as a numbered rail with its own progress. `--docs-read`
    /// and `data-docs-scrolled` come from `DocsReadingProgressScript`.
    /// Everything else comes from the site's theme.
    static func chromeStylesheet(
        header block: String
    ) -> CSSStyleSheet {
        let surface = "var(--wc-color-surface)"
        let card = "var(--wc-color-surface-raised)"
        let ink = "var(--wc-color-text)"
        let soft = "var(--wc-color-text-muted)"
        let line = "var(--wc-color-border-subtle)"
        let mark = "var(--wc-color-accent-mark)"
        let tint = "var(--wc-color-brand-soft)"
        let label = "font-size: var(--wc-label-size); font-weight: var(--wc-label-weight); letter-spacing: var(--wc-label-tracking); text-transform: var(--wc-label-case)"
        let ease = "var(--wc-duration-fast) var(--wc-easing)"
        let header = "." + block

        return CSSStyleSheet(
            rules: [
                themedRule(":root", "--hm-docs-header-height: 72px; --wc-docs-header-height: 72px; --wc-docs-brand-badge-bg: color-mix(in oklab, \(ink) 9%, transparent); --wc-docs-brand-glyph-color: \(ink)"),

                // the bar: a glass card on the page
                themedRule("#global-header\(header)", "position: sticky; top: 0; z-index: 1000; height: var(--hm-docs-header-height); box-sizing: border-box; padding: 10px var(--wc-layout-gutter) 0; background: transparent; border: 0; pointer-events: none"),
                themedRule("\(header)__inner", "position: relative; display: flex; align-items: center; gap: 14px; max-width: var(--wc-layout-width); height: 52px; margin: 0 auto; padding: 0 10px 0 10px; box-sizing: border-box; border-radius: var(--wc-radius-l); background: color-mix(in oklab, \(card) calc(var(--wc-glass-opacity) * 100%), transparent); -webkit-backdrop-filter: blur(var(--wc-glass-blur)); backdrop-filter: blur(var(--wc-glass-blur)); box-shadow: var(--wc-shadow-low); pointer-events: auto"),
                // the chapter's progress, a hairline along the bar's foot (0 off a chapter)
                themedRule("\(header)__inner::after", "content: \"\"; position: absolute; left: 16px; right: 16px; bottom: 0; height: 2px; border-radius: 2px; background: \(mark); transform: scaleX(var(--docs-read, 0)); transform-origin: left; pointer-events: none"),

                themedRule("\(header)__brand-group", "display: flex; align-items: center; gap: 10px; min-width: 0; flex: 0 1 auto"),
                themedRule("\(header)__brand", "display: inline-flex; align-items: center; gap: 10px; min-width: 0; color: \(ink); text-decoration: none"),
                themedRule("\(header)__brand .wc-docs-brand-badge", "width: 34px; height: 34px; flex: 0 0 34px; border-radius: var(--wc-radius-m)"),
                themedRule("\(header)__brand .wc-docs-brand-badge__glyph", "width: 24px; height: 24px"),
                themedRule("\(header)__brand-text", "display: grid; line-height: 1.1; min-width: 0"),
                themedRule("\(header)__title", "font-weight: var(--wc-weight-strong); font-size: var(--wc-size-s); white-space: nowrap; overflow: hidden; text-overflow: ellipsis"),
                themedRule("\(header)__subtitle", "color: \(soft); font-size: .78rem; white-space: nowrap; overflow: hidden; text-overflow: ellipsis"),
                themedRule("\(header)__release", "display: inline-flex; align-items: center; gap: 6px; flex: none"),
                themedRule("\(header)__version, \(header)__release-badge", "display: inline-flex; align-items: center; height: 20px; padding: 0 8px; border-radius: var(--wc-radius-pill); background: \(tint); color: \(ink); font-family: var(--wc-font-mono); font-size: .68rem; font-weight: 600; line-height: 1; text-decoration: none; white-space: nowrap"),
                themedRule("\(header)__version:hover", "background: color-mix(in oklab, \(mark) 18%, \(tint))"),
                themedRule("\(header)__release-badge", "font-family: var(--wc-font-body); background: transparent; box-shadow: inset 0 0 0 1px \(line); color: \(soft)"),

                themedRule("\(header)__nav", "display: flex; align-items: center; gap: 2px; min-width: 0; margin-left: 6px"),
                themedRule("\(header)__link", "padding: 8px 11px; border-radius: var(--wc-radius-pill); color: \(soft); font-size: var(--wc-size-s); font-weight: var(--wc-weight-strong); text-decoration: none; white-space: nowrap; transition: background \(ease), color \(ease)"),
                themedRule("\(header)__link:hover, \(header)__link:focus-visible", "color: \(ink); background: \(surface)"),
                themedRule("\(header)__link[aria-current]", "color: \(ink); background: \(tint)"),

                // past the hero: the chapter and minutes left instead of the links
                themedRule("\(header)__now", "display: none; min-width: 0; margin-left: 6px; color: \(ink); font-weight: var(--wc-weight-strong); font-size: var(--wc-size-s); font-variant-numeric: tabular-nums; white-space: nowrap; overflow: hidden; text-overflow: ellipsis"),
                themedRule("[data-docs-scrolled] \(header)__nav", "display: none"),
                themedRule("[data-docs-scrolled] \(header)__now:not(:empty)", "display: block"),

                themedRule("\(header)__actions", "display: flex; align-items: center; gap: 8px; flex: none; margin-left: auto"),
                themedRule("\(header)__menu", "display: none"),

                // the hero's facts: reading time, topics, sources
                themedRule(".wc-docs-scroll-document__facts", "display: flex; flex-wrap: wrap; gap: 10px 28px; margin: 22px 0 0; padding: 0"),
                themedRule(".wc-docs-scroll-document__fact", "display: grid; gap: 2px"),
                themedRule(".wc-docs-scroll-document__fact dt", "margin: 0; color: \(soft); \(label)"),
                themedRule(".wc-docs-scroll-document__fact dd", "margin: 0; color: \(ink); font-weight: var(--wc-weight-strong); font-variant-numeric: tabular-nums"),

                // the contents as a rail: numbered, the current item marked, the chapter's progress at its foot
                themedRule("#toc.wc-docs-toc #toc-list", "counter-reset: docs-toc; border-left: 1px solid \(line)"),
                themedRule("#toc.wc-docs-toc #toc-list > li", "counter-increment: docs-toc"),
                themedRule("#toc.wc-docs-toc #toc-list > li > .toc-category__title > a", "position: relative; display: flex; gap: 12px; margin-left: -1px; padding: 8px 12px; border-left: 2px solid transparent; border-radius: 0 var(--wc-radius-m) var(--wc-radius-m) 0; color: \(soft); font-weight: 500; text-decoration: none; transition: background \(ease), color \(ease)"),
                themedRule("#toc.wc-docs-toc #toc-list > li > .toc-category__title > a::before", "content: counter(docs-toc); min-width: 1.1em; color: \(soft); font-variant-numeric: tabular-nums; opacity: .7"),
                themedRule("#toc.wc-docs-toc #toc-list > li > .toc-category__title > a[href$=\"#references\"]::before", "content: \"\""),
                themedRule("#toc.wc-docs-toc #toc-list > li > .toc-category__title > a:hover", "color: \(ink); background: color-mix(in oklab, \(ink) 5%, transparent)"),
                themedRule("#toc.wc-docs-toc #toc-list > li > .toc-category__title > a.selected-item, #toc.wc-docs-toc #toc-list > li > .toc-category__title > a[aria-current]", "color: \(ink); border-left-color: \(mark); background: \(tint)"),
                themedRule("#toc.wc-docs-toc::after", "content: \"\"; display: block; height: 3px; margin-top: 16px; border-radius: 3px; background: linear-gradient(\(mark), \(mark)) left / calc(var(--docs-read, 0) * 100%) 100% no-repeat, \(line)"),
            ],
            media: [
                CSSMedia(
                    query: "(max-width: 1240px)",
                    rules: [themedRule("\(header)__link--external", "display: none")]
                ),
                CSSMedia(
                    query: "(max-width: 1120px)",
                    rules: [
                        themedRule("\(header)__nav", "display: none"),
                        themedRule("[data-docs-scrolled] \(header)__now:not(:empty)", "display: block"),
                    ]
                ),
                CSSMedia(
                    query: "(max-width: 640px)",
                    rules: [
                        themedRule("\(header)__subtitle, \(header)__release-badge", "display: none"),
                        themedRule("#global-header\(header)", "padding: 8px 10px 0"),
                    ]
                ),
                CSSMedia(
                    query: "(max-width: 430px)",
                    rules: [themedRule("\(header)__release", "display: none")]
                ),
                CSSMedia(
                    query: "(prefers-reduced-motion: reduce)",
                    rules: [themedRule("\(header)__link, #toc.wc-docs-toc #toc-list > li > .toc-category__title > a", "transition: none")]
                ),
                CSSMedia(
                    query: "print",
                    rules: [themedRule("#global-header\(header)", "position: static")]
                ),
            ]
        )
    }
}
