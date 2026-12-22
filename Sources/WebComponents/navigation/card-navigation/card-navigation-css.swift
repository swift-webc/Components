import CSS
import DSL

extension CardNavigation {
    public var stylesheets: [CSSStyleSheet] {
        [css(), Wayfinding.stylesheet(), wayfindingFit()] + (notifications == nil ? [] : [notificationsCSS()]) + (appearance.toggle()?.sheets ?? [])
    }

    /// The shared wayfinding row, set to this navigation's width and gutter.
    func wayfindingFit() -> CSSStyleSheet {
        let wide = Self.token(.wide)
        let gut = Self.token(.gutter)
        return CSSStyleSheet(rules: [
            themedRule(".\(Wayfinding.block)", "--wc-layout-width: calc(\(wide) + 2 * \(gut)); --wc-layout-gutter: \(gut)")
        ])
    }

    /// The rules, theme tokens only; layout widths are the component's
    /// tokens (`--wc-card-nav-wide`, `--wc-card-nav-gutter`).
    public func css() -> CSSStyleSheet {
        func t(_ key: CSSTheme.Key) -> String { CSSTheme.value(key).description }
        func e(_ name: String) -> String { "." + Self.element(name) }
        let root = "." + Self.block

        let ink = t(.color(.text))
        let mute = t(.color(.text_muted))
        let soft = "color-mix(in oklab, \(mute) 77%, \(ink))"
        let blue = t(.color(.brand))
        let onBlue = t(.color(.brand_contrast))
        let card = t(.color(.surface_raised))
        let ground = t(.color(.surface))
        let line = t(.color(.border_subtle))
        let warning = t(.color(.warning))
        let rule = t(.color(.border))
        let pill = t(.radius(.pill))
        let rCard = t(.radius(.l))
        let rInner = t(.radius(.m))
        let rBar = "calc((\(rInner) + \(rCard)) / 2)"
        let font = t(.font(.body))
        let fast = t(.duration(.fast))
        let normal = t(.duration(.normal))
        let slow = t(.duration(.slow))
        let ease = t(.easing)
        let strong = t(.weight(.strong))
        let label = "font-family: \(t(.labelFont)); font-size: \(t(.labelSize)); font-weight: \(t(.labelWeight)); letter-spacing: \(t(.labelTracking)); text-transform: \(t(.labelCase))"
        let wide = Self.token(.wide)
        let gut = Self.token(.gutter)
        let roots = [root, e("menu"), e("way"), e("footer")]
        let mask = brand.mark.map { "background: \(ink); -webkit-mask: url(\"\($0)\") center / contain no-repeat; mask: url(\"\($0)\") center / contain no-repeat" } ?? ""
        let b = breakpoints

        return CSSStyleSheet(
            rules: [
                r(roots.map { "\($0), \($0) *" }.joined(separator: ", "), "box-sizing: border-box"),
                CSS.rule(roots.flatMap { ["\($0) a:focus-visible", "\($0) button:focus-visible"] }.joined(separator: ", "), ThemedFocus.declarations),
                r(e("button"), "display: inline-flex; align-items: center; justify-content: center; padding: 12px 22px; border-radius: \(pill); background: \(t(.color(.action))); color: \(t(.color(.action_contrast))); font-weight: \(strong); font-size: .95rem; line-height: 1.2; text-decoration: none; white-space: nowrap; transition: background \(fast) \(ease)"),
                r(e("button") + ":hover", "background: \(t(.color(.action_hover)))"),

                // the bar: one card floating on the ground, sticky
                r(root, "position: sticky; top: 0; z-index: 20; padding: 10px \(gut) 0; background: linear-gradient(\(Self.token(.band)) 70%, transparent)"),
                // a row of the page's under the card: the band runs on under it, fading only at its foot
                r(root + ":has(> " + e("below") + ")", "padding-bottom: 14px; background: linear-gradient(\(Self.token(.band)) calc(100% - 14px), transparent)"),
                r(e("below"), "max-width: \(wide); margin: 0 auto; padding-top: 10px"),
                r(e("bar"), "position: relative; max-width: \(wide); margin: 0 auto; display: flex; align-items: center; gap: 12px; min-height: 64px; padding: 8px 8px 8px 14px; background: \(card); border-radius: \(rBar); box-shadow: \(t(.shadow(.low))), \(t(.shadow(.medium)))"),
                r(e("brand"), "display: flex; align-items: center; gap: 10px; flex: 1 1 auto; min-width: 0; color: \(ink); text-decoration: none"),
                r(e("mark"), "display: block; flex: 0 0 auto; aspect-ratio: 1; width: auto; height: 38px; \(mask)"),
                r(e("word"), "display: flex; flex-direction: column; min-width: 0; line-height: 1.15"),
                // a bar too narrow for its links cuts the name short rather than running it under them
                r(e("word") + " b", "overflow: hidden; font-size: 1.02rem; font-weight: \(strong); letter-spacing: \(t(.tracking(.l))); white-space: nowrap; text-overflow: ellipsis"),
                r(e("word") + " small", "display: none; margin-top: 3px; overflow: hidden; color: \(mute); font-size: .62rem; font-weight: \(t(.labelWeight)); letter-spacing: \(t(.labelTracking)); text-transform: \(t(.labelCase)); white-space: nowrap; text-overflow: ellipsis"),

                r(e("links"), "display: none"),
                r(e("links") + " ul", "display: flex; align-items: center; gap: 2px; margin: 0; padding: 0; list-style: none"),
                r("\(e("links")) a, \(e("more"))", "position: relative; display: inline-flex; align-items: center; gap: 6px; padding: 10px 14px; border: 0; border-radius: \(pill); background: transparent; color: \(soft); font: 500 .95rem \(font); text-decoration: none; white-space: nowrap; cursor: pointer; transition: color \(fast) \(ease), background \(fast) \(ease)"),
                r("\(e("links")) a:hover, \(e("more")):hover, \(e("more"))[aria-expanded=true]", "color: \(ink); background: \(ground)"),
                r("\(e("links")) a[aria-current]", "color: \(ink); font-weight: \(strong)"),
                r("\(e("links")) a[aria-current]::after", "content: \"\"; position: absolute; left: 50%; bottom: 3px; width: 5px; height: 5px; border-radius: 50%; background: \(blue); transform: translateX(-50%)"),
                r(e("wide"), "display: none"),
                r(e("chev"), "transition: transform \(normal) \(ease)"),
                r("\(e("more"))[aria-expanded=true] \(e("chev"))", "transform: rotate(180deg)"),
                r(e("out"), "color: \(mute)"),

                r(e("actions"), "display: flex; align-items: center; gap: 6px; flex: 0 0 auto"),
                r(e("tel"), "display: inline-flex; align-items: center; justify-content: center; gap: 8px; min-width: 44px; min-height: 44px; padding: 0 12px; border-radius: \(pill); color: \(ink); font-size: .92rem; font-weight: 500; font-variant-numeric: tabular-nums; text-decoration: none; transition: background \(fast) \(ease)"),
                r(e("tel") + ":hover", "background: \(ground)"),
                r(e("tel") + " svg", "color: \(blue)"),
                r(e("tel") + " span", "display: none"),
                r(e("cta"), "display: none"),

                // the account: sign-in link or the initials with their menu, by state
                r(e("account"), "position: relative; display: flex; align-items: center"),
                r("[data-card-nav-account=\"signed-out\"] \(e("me")), [data-card-nav-account=\"signed-out\"] \(e("menu-me")), [data-card-nav-account=\"signed-in\"] \(e("sign-in")), [data-card-nav-account=\"signed-in\"] \(e("menu-sign-in"))", "display: none"),
                r(e("sign-in"), "display: inline-flex; align-items: center; justify-content: center; gap: 8px; min-width: 44px; min-height: 44px; padding: 0 12px; border-radius: \(pill); color: \(ink); font-size: .92rem; font-weight: 500; text-decoration: none; white-space: nowrap; transition: background \(fast) \(ease)"),
                r(e("sign-in") + ":hover", "background: \(ground)"),
                r(e("sign-in") + " svg", "color: \(blue)"),
                // the label stays the link's name for screen readers; the bar has no room for it beside the links
                r(e("sign-in") + " span", "position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); clip-path: inset(50%); white-space: nowrap"),
                r(e("me-button"), "display: grid; place-items: center; width: 44px; height: 44px; padding: 0; border: 0; border-radius: 50%; background: transparent; cursor: pointer"),
                r(e("initials"), "display: grid; place-items: center; width: 36px; height: 36px; border-radius: 50%; background: \(blue); color: \(onBlue); font: \(strong) .85rem/1 \(font); letter-spacing: .02em"),
                r(e("me-button") + ":hover " + e("initials") + ", " + e("me-button") + "[aria-expanded=true] " + e("initials"), "box-shadow: 0 0 0 3px color-mix(in oklab, \(blue) 25%, transparent)"),
                // a tier (team): a ring in the warning colour and its label under the initials
                r(e("me--tier") + " " + e("me-button"), "height: auto; width: auto; min-width: 44px; padding: 2px 0; border-radius: \(rInner); gap: 3px"),
                r(e("me--tier") + " " + e("initials"), "box-shadow: 0 0 0 2px \(card), 0 0 0 4px \(warning)"),
                r(e("tier"), "display: inline-block; padding: 1px 7px; border-radius: \(pill); background: color-mix(in oklab, \(warning) 22%, transparent); color: color-mix(in oklab, \(warning) 55%, \(ink)); font: \(strong) .62rem/1.4 \(font); letter-spacing: .08em; text-transform: uppercase"),
                r(e("me-tier"), "margin: 0; padding: 0 12px 10px; color: \(soft); font-size: .88rem; border-bottom: 1px solid \(line)"),
                r(e("me-menu") + " " + e("me-name") + ":has(+ " + e("me-tier") + ")", "border-bottom: 0; padding-bottom: 4px"),
                r(e("menu-me") + " " + e("me-tier"), "padding: 0 4px 8px"),
                r(e("me-menu"), "position: absolute; top: calc(100% + 10px); right: 0; z-index: 30; display: none; min-width: 15rem; padding: 8px; border-radius: \(rCard); background: \(card); box-shadow: \(t(.shadow(.medium))), \(t(.shadow(.high)))"),
                r(e("me-menu") + ".is-open", "display: grid; gap: 2px"),
                r(e("me-name"), "margin: 0; padding: 8px 12px 10px; font-weight: \(strong); color: \(ink); border-bottom: 1px solid \(line); overflow: hidden; text-overflow: ellipsis; white-space: nowrap"),
                r("\(e("me-menu")) ul, \(e("menu-me")) ul", "margin: 0; padding: 4px 0; list-style: none"),
                r("\(e("me-menu")) a, \(e("sign-out"))", "display: block; width: 100%; padding: 9px 12px; border: 0; border-radius: \(rInner); background: transparent; color: \(soft); font: 500 .95rem \(font); text-align: left; text-decoration: none; cursor: pointer"),
                r("\(e("me-menu")) a:hover, \(e("sign-out")):hover", "color: \(ink); background: \(ground)"),
                r(e("me-menu") + " " + e("sign-out"), "border-top: 1px solid \(line); border-radius: 0 0 \(rInner) \(rInner); margin-top: 2px"),
                r(e("menu-account"), "margin: 0 0 18px"),
                r(e("menu-sign-in"), "gap: 8px; width: 100%"),
                r(e("menu-me"), "display: grid; gap: 4px; padding: 12px; border-radius: \(rCard); background: \(ground)"),
                r(e("menu-me-head"), "display: flex; align-items: center; gap: 12px; padding: 4px 4px 8px"),
                r(e("menu-me-head") + " " + e("me-name"), "padding: 0; border: 0"),
                r("\(e("menu-me")) a", "display: block; padding: 10px 8px; color: \(ink); font-size: 1.05rem; font-weight: 500; text-decoration: none"),
                r(e("menu-button"), "display: inline-flex; align-items: center; gap: 8px; min-height: 44px; padding: 0 16px; border: 0; border-radius: \(pill); background: \(t(.color(.action))); color: \(t(.color(.action_contrast))); font: \(strong) .9rem \(font); cursor: pointer"),

                // "Meer": a card under the bar, sections side by side
                r(e("panel"), "position: absolute; left: \(gut); right: \(gut); top: calc(100% + 8px); visibility: hidden; opacity: 0; transform: translateY(-6px); transition: opacity \(fast) ease, transform \(normal) \(ease), visibility 0s linear \(normal)"),
                r(e("panel-foot"), "grid-column: 1 / -1; display: flex; justify-content: flex-end; padding-top: 18px; border-top: 1px solid \(line)"),
                r(e("panel") + ".is-open", "visibility: visible; opacity: 1; transform: none; transition-delay: 0s"),
                r(e("panel-grid"), "max-width: \(wide); margin: 0 auto; display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)) minmax(300px, 1.7fr); gap: 28px; padding: 28px; background: \(card); border-radius: \(rCard); box-shadow: \(t(.shadow(.low))), \(t(.shadow(.high)))"),
            ] + (1...8).map { n in
                r("\(e("panel-grid"))[data-groups=\"\(n)\"]", "grid-template-columns: repeat(\(n), minmax(0, 1fr)) minmax(300px, 1.7fr)")
            } + [
                r(e("group-label"), "display: block; margin: 0 0 12px; color: \(blue); \(label); text-decoration: none"),
                r("a\(e("group-label")):hover", "color: \(ink)"),
                r(e("group-label--plain"), "color: \(mute)"),
                r(e("group") + " ul", "display: grid; gap: 4px; margin: 0; padding: 0; list-style: none"),
                r(e("group") + " li a", "display: inline-flex; align-items: center; gap: 6px; padding: 4px 0; color: \(ink); font-size: 1rem; font-weight: 500; text-decoration: none"),
                r(e("group") + " li a:hover", "color: \(blue)"),

                // the contact card (panel and menu)
                r(e("contact"), "display: grid; gap: 10px; align-content: start; padding: 20px; border-radius: \(rInner); background: \(ground)"),
                r(e("contact-label"), "margin: 0; color: \(blue); \(label)"),
                r(e("contact-text"), "margin: 0 0 4px; color: \(soft); font-size: .95rem"),
                r("\(e("contact")) \(e("button"))", "justify-self: start; max-width: 100%; white-space: normal; text-align: center"),
                r(e("lines"), "display: grid; gap: 2px; margin-top: 6px"),
                r(e("lines") + " a", "display: inline-flex; align-items: center; gap: 10px; padding: 4px 0; color: \(ink); font-size: .92rem; text-decoration: none"),
                r(e("lines") + " a:hover", "color: \(blue)"),
                r(e("lines") + " svg", "flex: 0 0 auto; color: \(blue)"),

                // the small-screen menu: a sheet from the right
                r(e("menu"), "position: fixed; inset: 0 0 0 auto; width: min(420px, 100%); height: 100dvh; max-height: none; margin: 0; padding: 18px 20px calc(20px + env(safe-area-inset-bottom, 0px)); border: 0; border-radius: \(rCard) 0 0 \(rCard); background: \(card); color: \(ink); overflow-y: auto; box-shadow: -24px 0 60px \(t(.effect(.shadow)))"),
                r(e("menu") + ":popover-open", "display: flex; flex-direction: column; gap: 18px"),
                r(e("menu") + "::backdrop", "background: color-mix(in oklab, \(ink) 32%, transparent)"),
                // the menu (the popover; not a static preview of it) slides in from the right on the
                // theme's motion, the backdrop fading with it; closing, the script sets data-closing,
                // the sheet slides back out, and only then is the popover hidden (every browser)
                r(e("menu") + "[popover]", "transition: translate \(normal) \(ease)"),
                r(e("menu") + "[popover]:popover-open", "translate: 0 0; animation: wc-card-nav-menu-in \(slow) \(ease)"),
                r(e("menu") + "[popover]:popover-open[data-closing]", "translate: 100% 0"),
                r(e("menu") + "[popover]::backdrop", "transition: opacity \(normal) ease"),
                r(e("menu") + "[popover]:popover-open::backdrop", "opacity: 1; animation: wc-card-nav-fade-in \(slow) ease"),
                r(e("menu") + "[popover]:popover-open[data-closing]::backdrop", "opacity: 0"),
                r(e("menu-head"), "display: flex; align-items: center; justify-content: space-between"),
                r(e("menu-title"), "margin: 0; color: \(mute); \(label)"),
                r(e("close"), "display: inline-flex; align-items: center; justify-content: center; width: 44px; height: 44px; border: 0; border-radius: 50%; background: \(ground); color: \(ink); cursor: pointer"),
                r(e("menu-list"), "display: grid; gap: 2px; margin: 0; padding: 0; list-style: none"),
                r(e("menu-list") + " > li", "padding: 8px 0; border-bottom: 1px solid \(line)"),
                r(e("big"), "display: inline-flex; align-items: center; gap: 8px; color: \(ink); font-size: 1.45rem; font-weight: \(t(.weight(.heading))); letter-spacing: \(t(.tracking(.xl))); text-decoration: none"),
                r(e("big") + "[aria-current]", "color: \(blue)"),
                r(e("big") + "[aria-current]::before", "content: \"\"; width: 6px; height: 6px; border-radius: 50%; background: \(blue)"),
                r(e("subs"), "display: flex; flex-wrap: wrap; gap: 0; margin: 4px 0 2px; padding: 0; list-style: none"),
                r(e("subs") + ":empty", "display: none"),
                r(e("subs") + " a", "color: \(mute); \(label); text-decoration: none"),
                r(e("subs") + " a:hover", "color: \(blue)"),
                r(e("subs") + " li:not(:last-child)::after", "content: \"\\00a0\\00a0/\\00a0\\00a0\"; color: \(rule); font-size: \(t(.labelSize))"),
                r(e("contact--menu"), "margin-top: auto"),
                r(e("menu-foot"), "padding-top: 14px; border-top: 1px solid \(line)"),

                // the footer: the sections again, contact, the scheme control
                r(e("footer"), "padding: 0 \(gut) calc(88px + env(safe-area-inset-bottom, 0px))"),
                r(e("footer-in"), "max-width: \(wide); margin: 0 auto; padding: clamp(24px, 3vw, 40px); background: \(card); border-radius: \(rCard); box-shadow: \(t(.shadow(.low)))"),
                r(e("footer-grid"), "display: grid; grid-template-columns: minmax(200px, 1.5fr) repeat(3, minmax(0, 1fr)) max-content; gap: 28px"),
            ] + (1...8).map { n in
                r("\(e("footer-grid"))[data-groups=\"\(n)\"]", "grid-template-columns: minmax(200px, 1.5fr) repeat(\(n), minmax(0, 1fr)) max-content")
            } + [
                r("\(e("footer")) \(e("lines")) span", "overflow-wrap: anywhere"),
                r(e("footer-brand"), "display: grid; gap: 8px; align-content: start"),
                r(e("footer-name"), "margin: 6px 0 0; font-weight: \(strong); letter-spacing: \(t(.tracking(.l)))"),
                r(e("footer-text"), "margin: 0; max-width: 30ch; color: \(soft); font-size: .92rem"),
                r(e("footer-detail"), "display: grid; gap: 2px; margin: 4px 0 0; color: \(soft); font-size: .92rem; font-style: normal"),
                r(e("footer-detail-label"), "color: \(mute); font-size: .8rem; font-weight: \(strong); letter-spacing: \(t(.tracking(.l)))"),
                r(e("footer-bottom"), "display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 14px 24px; margin-top: 28px; padding-top: 18px; border-top: 1px solid \(line)"),
                r(e("footer-legal"), "margin: 0; color: \(mute); font-size: .85rem"),
                r(e("footer-start"), "display: flex; flex-wrap: wrap; align-items: center; gap: 6px 18px"),
                r(e("footer-links"), "display: flex; flex-wrap: wrap; gap: 6px 16px; margin: 0; padding: 0; list-style: none"),
                r(e("footer-link"), "padding: 0; border: 0; background: none; color: \(mute); font: inherit; font-size: .85rem; text-decoration: none; cursor: pointer"),
                r(e("footer-link") + ":hover", "color: \(ink); text-decoration: underline; text-underline-offset: 3px"),

                // breadcrumbs as small labels, the section row as a labeled switch
                r(e("way"), "max-width: calc(\(wide) + 2 * \(gut)); margin: 0 auto; padding: 18px \(gut) 0; display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 12px"),
                r(e("crumbs") + " ol", "display: flex; flex-wrap: wrap; margin: 0; padding: 0; list-style: none"),
                r(e("crumbs") + " li", "color: \(mute); \(label)"),
                r(e("crumbs") + " li:not(:last-child)::after", "content: \"\\00a0\\00a0/\\00a0\\00a0\"; color: \(rule)"),
                r(e("crumbs") + " a", "color: \(mute); text-decoration: none"),
                r(e("crumbs") + " a:hover", "color: \(blue)"),
                r(e("crumbs") + " [aria-current]", "color: \(ink)"),
                r(e("section"), "display: inline-flex; flex-wrap: wrap; align-items: center; gap: 8px 12px"),
                r(e("section-label"), "color: \(blue); \(label)"),
                r(e("switch"), "display: inline-flex; gap: 2px; padding: 3px; border-radius: \(pill); background: \(card); box-shadow: \(t(.shadow(.low)))"),
                r(e("switch") + " a", "padding: 7px 14px; border-radius: \(pill); color: \(ink); font-size: .85rem; font-weight: 500; text-decoration: none"),
                r(e("switch") + " a:hover", "color: \(blue)"),
                r(e("switch") + " a[aria-current=page]", "background: \(blue); color: \(onBlue)"),
            ],
            media: [
                // the links and "Meer" from `bar`; the menu button goes
                CSS.media("(min-width: \(b.bar)px)", r(e("links"), "display: block"), r(e("menu-button"), "display: none")),
                // the call to action from `action`, the tagline with it
                CSS.media("(min-width: \(b.action)px)", r(e("cta"), "display: inline-flex"), r(e("word") + " small", "display: block")),
                // `.secondary` items and the number as text from `wide`
                CSS.media("(min-width: \(b.wide)px)", r(e("wide"), "display: list-item"), r(e("tel") + " span", "display: inline")),
                CSS.media(
                    "(max-width: \(b.action - 1)px)",
                    r(e("panel-grid") + ", " + (1...8).map { "\(e("panel-grid"))[data-groups=\"\($0)\"]" }.joined(separator: ", "), "grid-template-columns: repeat(2, minmax(0, 1fr))"),
                    r(e("contact--panel"), "grid-column: 1 / -1"),
                    r(e("footer-grid") + ", " + (1...8).map { "\(e("footer-grid"))[data-groups=\"\($0)\"]" }.joined(separator: ", "), "grid-template-columns: repeat(3, minmax(0, 1fr))"),
                    r(e("footer-brand"), "grid-column: 1 / -1")
                ),
                CSS.media(
                    "(max-width: \(b.bar - 1)px)",
                    r(e("footer-grid") + ", " + (1...8).map { "\(e("footer-grid"))[data-groups=\"\($0)\"]" }.joined(separator: ", "), "grid-template-columns: repeat(2, minmax(0, 1fr))"),
                    r(e("panel"), "display: none"),
                    r(e("bar"), "min-height: 58px; padding: 6px 6px 6px 12px; border-radius: 18px"),
                    r(e("mark"), "height: 34px"),
                    r(e("way"), "justify-content: flex-start")
                ),
                CSS.media("(max-width: 360px)", r(e("word"), "display: none")),
                CSS.media(
                    "(prefers-reduced-motion: reduce)",
                    r("\(e("panel")), \(e("chev")), \(e("menu"))[popover], \(e("menu"))[popover]::backdrop", "transition: none"),
                    r("\(e("menu"))[popover]:popover-open, \(e("menu"))[popover]:popover-open::backdrop", "animation: none")
                ),
            ],
            keyframes: [
                CSS.keyframes("wc-card-nav-menu-in") {
                    CSS.from { CSS.decl("translate", "100% 0") }
                    CSS.to { CSS.decl("translate", "0 0") }
                },
                CSS.keyframes("wc-card-nav-fade-in") {
                    CSS.from { CSS.decl("opacity", "0") }
                    CSS.to { CSS.decl("opacity", "1") }
                },
            ]
        )
    }

    /// A rule from `property: value; …` text (values may hold `;` inside
    /// quotes or parentheses).
    func r(
        _ selector: String,
        _ body: String
    ) -> CSSRule {
        var declarations: [CSSDeclaration] = []
        var current = ""
        var depth = 0
        var quote: Character?
        var escaped = false

        func flush() {
            let part = current.trimmingWhitespace
            current = ""
            guard let colon = part.firstIndex(of: ":") else { return }
            let property = String(part[..<colon]).trimmingWhitespace
            let value = String(part[part.index(after: colon)...]).trimmingWhitespace
            guard !property.isEmpty, !value.isEmpty else { return }
            declarations.append(themed(property, value))
        }

        for character in body {
            if escaped {
                escaped = false
            } else if character == "\\" {
                escaped = true
            } else if let open = quote {
                if character == open { quote = nil }
            } else if character == "\"" || character == "'" {
                quote = character
            } else if character == "(" {
                depth += 1
            } else if character == ")" {
                depth -= 1
            } else if character == ";", depth == 0 {
                flush()
                continue
            }
            current.append(character)
        }
        flush()

        return CSS.rule(selector, declarations)
    }
}

private extension String {
    var trimmingWhitespace: String {
        var text = Substring(self)
        while let first = text.first, first.isWhitespace { text = text.dropFirst() }
        while let last = text.last, last.isWhitespace { text = text.dropLast() }
        return String(text)
    }
}
