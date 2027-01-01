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

                // room for the scrollbar on every page: a short page without one
                // would otherwise sit a few pixels to the side of a long one,
                // and the centred bar would jump between them
                themedRule("html", "scrollbar-gutter: stable"),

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

                themedRule("\(header)__nav", "display: flex; align-items: center; gap: 2px; flex: none; margin-left: 6px"),
                // the links past the bar's room (`Header.placed`)
                themedRule("\(header)__more", "position: relative"),
                themedRule("\(header)__more summary", "display: flex; align-items: center; gap: 7px; list-style: none; cursor: pointer"),
                themedRule("\(header)__more summary::-webkit-details-marker", "display: none"),
                themedRule("\(header)__more summary::after", "content: \"\"; flex: none; width: 5px; height: 5px; margin-top: -3px; border-right: 1.5px solid currentColor; border-bottom: 1.5px solid currentColor; transform: rotate(45deg)"),
                themedRule("\(header)__more[open] summary::after", "margin-top: 3px; transform: rotate(-135deg)"),
                themedRule("\(header)__more ul", "position: absolute; right: 0; top: calc(100% + 8px); z-index: 1100; min-width: 180px; margin: 0; padding: 6px; list-style: none; border-radius: var(--wc-radius-l); background: \(card); box-shadow: var(--wc-shadow-high)"),
                themedRule("\(header)__more ul \(header)__link", "display: block; border-radius: var(--wc-radius-m)"),
                themedRule("\(header)__link", "padding: 8px 11px; border-radius: var(--wc-radius-pill); color: \(soft); font-size: var(--wc-size-s); font-weight: var(--wc-weight-strong); text-decoration: none; white-space: nowrap; transition: background \(ease), color \(ease)"),
                themedRule("\(header)__link:hover, \(header)__link:focus-visible", "color: \(ink); background: \(surface)"),
                themedRule("\(header)__link[aria-current]", "color: \(ink); background: \(tint)"),

                // past the hero: the chapter and minutes left instead of the links
                themedRule("\(header)__now", "display: none; min-width: 0; margin-left: 6px; color: \(ink); font-weight: var(--wc-weight-strong); font-size: var(--wc-size-s); font-variant-numeric: tabular-nums; white-space: nowrap; overflow: hidden; text-overflow: ellipsis"),
                themedRule("[data-docs-scrolled] \(header)__nav", "display: none"),
                themedRule("[data-docs-scrolled] \(header)__now:not(:empty)", "display: block"),

                themedRule("\(header)__actions", "display: flex; align-items: center; gap: 8px; flex: none; margin-left: auto"),
                themedRule("\(header)__menu", "display: none"),

                // the theme toggle in the bar: icons only, compact
                themedRule("\(header)__actions [data-theme-toggle] .wc-segmented", "padding: 2px; background: \(surface); box-shadow: none"),

                // the search field, as the concept's pill; results drop below it
                themedRule(".wc-docs-search", "position: relative; display: flex; align-items: center"),
                // in the header: pushed right, a fixed share of the bar (a hub's field keeps its own width)
                themedRule(".\(block) .wc-docs-search", "flex: 0 4 240px; min-width: 150px; margin-left: auto"),
                themedRule(".wc-docs-search__label", "position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); white-space: nowrap"),
                themedRule(".wc-docs-search__input", "width: 100%; height: 36px; box-sizing: border-box; padding: 0 34px 0 14px; border: 1px solid \(line); border-radius: var(--wc-radius-pill); background: \(surface); color: \(ink); font: inherit; font-size: var(--wc-size-s); outline: none; -webkit-appearance: none; appearance: none"),
                themedRule(".wc-docs-search__input::placeholder", "color: \(soft)"),
                themedRule(".wc-docs-search__input:focus-visible", "border-color: \(mark); box-shadow: var(--wc-effect-focus-halo, 0 0 0 3px color-mix(in oklab, \(mark) 25%, transparent))"),
                themedRule(".wc-docs-search__key", "position: absolute; right: 8px; display: grid; place-items: center; min-width: 20px; height: 20px; border-radius: var(--wc-radius-s); background: \(card); box-shadow: inset 0 0 0 1px \(line); color: \(soft); font-family: var(--wc-font-mono); font-size: .72rem; pointer-events: none"),
                themedRule(".wc-docs-search__input:focus + .wc-docs-search__key", "display: none"),
                themedRule(".wc-docs-search__results", "position: absolute; top: calc(100% + 8px); right: 0; width: min(420px, calc(100vw - 24px)); max-height: min(60vh, 420px); overflow: auto; scrollbar-width: none; margin: 0; padding: 6px; list-style: none; border-radius: var(--wc-radius-l); background: \(card); box-shadow: var(--wc-shadow-high); z-index: 1100"),
                themedRule(".wc-docs-search__results[hidden]", "display: none"),
                themedRule(".wc-docs-search__results a", "display: grid; gap: 2px; padding: 9px 12px; border-radius: var(--wc-radius-m); color: \(ink); text-decoration: none"),
                themedRule(".wc-docs-search__results [aria-selected=\"true\"] a, .wc-docs-search__results a:hover", "background: \(tint)"),
                themedRule(".wc-docs-search__title", "font-weight: var(--wc-weight-strong)"),
                themedRule(".wc-docs-search__context", "color: \(soft); font-size: .82rem"),
                // a match in the chapter's words: the words around it
                themedRule(".wc-docs-search__snippet", "grid-column: 1 / -1; color: \(soft); font-size: .82rem; line-height: 1.4; display: -webkit-box; -webkit-box-orient: vertical; -webkit-line-clamp: 2; line-clamp: 2; overflow: hidden"),
                themedRule(".wc-docs-search__empty", "padding: 10px 12px; color: \(soft)"),
                themedRule("\(header)__search + \(header)__actions, .wc-docs-search + \(header)__actions", "margin-left: 0"),

                // the trail and the chapter row scroll away: sticky things sit right under the bar
                // its own selector: the site bundle merges identical selectors, and the page's 60px/44px/66px would win
                themedRule(".wc-docs-category-page[data-wc-docs-category-page]", "--wc-docs-header-height: var(--hm-docs-header-height, 72px); --wc-docs-project-context-height: 0px; --wc-docs-category-nav-height: 0px"),
                // under the bar, as the concept: the trail as a small line, the chapters as chips; neither sticks
                themedRule(".wc-docs-project-context-nav", "position: static; top: auto; border: 0; background: transparent; -webkit-backdrop-filter: none; backdrop-filter: none"),
                themedRule(".wc-docs-project-context-nav__inner", "max-width: var(--wc-layout-width); margin: 0 auto; padding: 14px var(--wc-layout-gutter) 0; box-sizing: content-box"),
                themedRule(".wc-docs-project-context-nav__crumb", "color: \(soft); text-decoration: none"),
                themedRule(".wc-docs-project-context-nav__crumb:hover", "color: \(ink)"),
                themedRule(".wc-docs-project-context-nav__crumb--active", "color: \(ink); font-weight: var(--wc-weight-strong)"),
                themedRule(".wc-docs-project-context-nav__toggle", "padding: 5px 12px; border-radius: var(--wc-radius-pill); box-shadow: inset 0 0 0 1px \(line); color: \(ink)"),
                themedRule(".wc-docs-category-nav", "position: static; top: auto; min-height: 0; border: 0; background: transparent; -webkit-backdrop-filter: none; backdrop-filter: none"),
                themedRule(".wc-docs-category-nav__inner", "max-width: var(--wc-layout-width); margin: 0 auto; padding: 12px var(--wc-layout-gutter) 4px; box-sizing: content-box"),
                themedRule(".wc-docs-category-nav__track", "display: flex; flex-wrap: wrap; gap: 8px"),
                themedRule(".wc-docs-category-nav__link", "display: inline-flex; align-items: center; min-height: 0; padding: 7px 14px; border: 0; border-radius: var(--wc-radius-pill); background: transparent; box-shadow: inset 0 0 0 1px \(line); color: \(soft); font-weight: var(--wc-weight-strong); font-size: var(--wc-size-s); text-decoration: none; transition: background \(ease), color \(ease)"),
                themedRule(".wc-docs-category-nav__link:hover", "color: \(ink); background: \(card)"),
                themedRule(".wc-docs-category-nav__link[aria-current], .wc-docs-category-nav__link.is-active", "color: \(ink); background: \(tint); box-shadow: none"),
                themedRule(".wc-docs-category-nav__description", "display: none"),
                themedRule(".wc-docs-category-nav__label", "white-space: nowrap"),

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
                themedRule("#toc.wc-docs-toc::after", "content: \"\"; display: block; height: 3px; margin-top: 16px; flex: none; border-radius: 3px; background: linear-gradient(\(mark), \(mark)) left / calc(var(--docs-read, 0) * 100%) 100% no-repeat, \(line)"),
            ],
            media: [
                // where the drawer's button takes over (`DocsMobileMenuButton`)
                CSSMedia(
                    query: "(max-width: 1200px)",
                    rules: [
                        themedRule("\(header)__nav", "display: none"),
                        themedRule("[data-docs-scrolled] \(header)__now:not(:empty)", "display: block"),
                    ]
                ),
                CSSMedia(
                    query: "(max-width: 640px)",
                    rules: [
                        themedRule(".\(block) .wc-docs-search", "display: none"),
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
