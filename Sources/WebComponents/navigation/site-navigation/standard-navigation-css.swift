import CSS

/// Colours read the component's theme roles (`--wc-nav-*`) with neutral
/// fallbacks, until the site's theme contract defines them.
extension StandardNavigation {
    public var stylesheets: [CSSStyleSheet] {
        [
            barStyles,
            menuStyles,
            wayfindingStyles,
        ]
    }

    static let ink: CSSValue = "var(--wc-nav-ink, #1f2933)"
    static let muted: CSSValue = "var(--wc-nav-muted, #5d6d79)"
    static let surface: CSSValue = "var(--wc-nav-surface, #ffffff)"
    static let soft: CSSValue = "var(--wc-nav-soft, #f2f4f6)"
    static let border: CSSValue = "var(--wc-nav-border, rgba(15, 23, 42, 0.10))"
    static let accent: CSSValue = "var(--wc-nav-accent, #006acc)"

    /// The bar, the "Meer" panel and the tree they share with the menu.
    var barStyles: CSSStyleSheet {
        let bar = breakpoints.bar
        let secondary = breakpoints.secondary

        return CSSStyleSheet(
            rules: [
                CSS.rule(
                    ".site-nav",
                    CSS.decl("display", "none"),
                    // the bar keeps its width; the logo side gives way
                    CSS.decl("flex", "0 0 auto"),
                    CSS.decl("font-size", "0.95rem")
                ),
                CSS.rule(
                    ".site-nav__bar",
                    CSS.decl("display", "flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "0.25rem"),
                    CSS.decl("margin", "0"),
                    CSS.decl("padding", "0"),
                    CSS.decl("list-style", "none")
                ),
                // placed items show from their width on
                CSS.rule(
                    ".site-nav__bar-item--primary, .site-nav__bar-item--secondary",
                    CSS.decl("display", "none")
                ),
                CSS.rule(
                    ".site-nav__bar-link",
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("min-height", "40px"),
                    CSS.decl("padding", "0 0.75rem"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("color", Self.ink),
                    CSS.decl("font-weight", "600"),
                    CSS.decl("white-space", "nowrap"),
                    CSS.decl("text-decoration", "none"),
                    CSS.decl("transition", "background-color 0.15s ease")
                ),
                CSS.rule(
                    ".site-nav__bar-link:hover",
                    CSS.decl("background", Self.soft)
                ),
                CSS.rule(
                    ".site-nav__bar-link[aria-current=\"page\"]",
                    CSS.decl("color", Self.accent),
                    CSS.decl("background", Self.soft)
                ),
                CSS.rule(
                    ".site-nav__more",
                    CSS.decl("position", "relative")
                ),
                CSS.rule(
                    ".site-nav__more-trigger",
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "0.3rem"),
                    CSS.decl("min-height", "40px"),
                    CSS.decl("padding", "0 0.85rem"),
                    CSS.decl("border", "1px solid \(Self.border)"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("background", Self.surface),
                    CSS.decl("color", Self.ink),
                    CSS.decl("font", "inherit"),
                    CSS.decl("font-weight", "600"),
                    CSS.decl("white-space", "nowrap"),
                    CSS.decl("cursor", "pointer")
                ),
                // the dots: a round icon button, the bar's height
                CSS.rule(
                    ".site-nav__more-trigger--dots",
                    CSS.decl("justify-content", "center"),
                    CSS.decl("width", "40px"),
                    CSS.decl("padding", "0")
                ),
                CSS.rule(
                    ".site-nav__more-trigger:hover, .site-nav__more-trigger[aria-expanded=\"true\"]",
                    CSS.decl("background", Self.soft)
                ),
                CSS.rule(
                    ".site-nav__more-icon",
                    CSS.decl("transform", "rotate(90deg)"),
                    CSS.decl("transition", "transform 0.15s ease-out")
                ),
                CSS.rule(
                    ".site-nav__more-trigger[aria-expanded=\"true\"] .site-nav__more-icon",
                    CSS.decl("transform", "rotate(-90deg)")
                ),
                CSS.rule(
                    ".site-nav__panel",
                    CSS.decl("position", "absolute"),
                    CSS.decl("right", "0"),
                    CSS.decl("top", "calc(100% + 8px)"),
                    CSS.decl("min-width", "260px"),
                    CSS.decl("max-width", "340px"),
                    CSS.decl("max-height", "min(70vh, 520px)"),
                    CSS.decl("overflow", "auto"),
                    CSS.decl("padding", "0.5rem"),
                    CSS.decl("border", "1px solid \(Self.border)"),
                    CSS.decl("border-radius", "14px"),
                    CSS.decl("background", Self.surface),
                    CSS.decl("box-shadow", "0 16px 40px rgba(15, 23, 42, 0.14)"),
                    CSS.decl("text-align", "left"),
                    CSS.decl("opacity", "0"),
                    // closed: out of the tab order and the accessibility tree;
                    // `visibility` flips after the fade (delayed on close)
                    CSS.decl("visibility", "hidden"),
                    CSS.decl("pointer-events", "none"),
                    CSS.decl("transform", "translateY(-4px)"),
                    CSS.decl("transition", "opacity 0.15s ease-out, transform 0.15s ease-out, visibility 0s linear 0.15s"),
                    CSS.decl("z-index", "80")
                ),
                CSS.rule(
                    ".site-nav__panel.is-open",
                    CSS.decl("opacity", "1"),
                    CSS.decl("visibility", "visible"),
                    CSS.decl("pointer-events", "auto"),
                    CSS.decl("transform", "translateY(0)"),
                    CSS.decl("transition", "opacity 0.15s ease-out, transform 0.15s ease-out, visibility 0s linear 0s")
                ),

                // the tree (panel and menu)
                CSS.rule(
                    ".site-nav__tree",
                    CSS.decl("margin", "0"),
                    CSS.decl("padding", "0"),
                    CSS.decl("list-style", "none")
                ),
                CSS.rule(
                    ".site-nav__tree--level-1, .site-nav__tree--level-2",
                    CSS.decl("margin-left", "0.9rem"),
                    CSS.decl("padding-left", "0.6rem"),
                    CSS.decl("border-left", "1px solid \(Self.border)")
                ),
                CSS.rule(
                    ".site-nav__row",
                    CSS.decl("display", "flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "0.25rem")
                ),
                CSS.rule(
                    ".site-nav__link",
                    CSS.decl("flex", "1 1 auto"),
                    CSS.decl("display", "flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("min-height", "40px"),
                    CSS.decl("padding", "0 0.75rem"),
                    CSS.decl("border-radius", "10px"),
                    CSS.decl("color", Self.ink),
                    CSS.decl("text-decoration", "none"),
                    CSS.decl("line-height", "1.3")
                ),
                CSS.rule(
                    ".site-nav__link:hover",
                    CSS.decl("background", Self.soft)
                ),
                CSS.rule(
                    ".site-nav__link[aria-current=\"page\"]",
                    CSS.decl("color", Self.accent),
                    CSS.decl("background", Self.soft),
                    CSS.decl("font-weight", "600")
                ),
                CSS.rule(
                    ".site-nav__toggle",
                    CSS.decl("flex", "0 0 auto"),
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("justify-content", "center"),
                    CSS.decl("width", "40px"),
                    CSS.decl("height", "40px"),
                    CSS.decl("padding", "0"),
                    CSS.decl("border", "0"),
                    CSS.decl("border-radius", "10px"),
                    CSS.decl("background", "transparent"),
                    CSS.decl("color", Self.muted),
                    CSS.decl("cursor", "pointer")
                ),
                CSS.rule(
                    ".site-nav__toggle:hover",
                    CSS.decl("background", Self.soft)
                ),
                CSS.rule(
                    ".site-nav__toggle-icon",
                    CSS.decl("transition", "transform 0.15s ease-out")
                ),
                CSS.rule(
                    ".site-nav__toggle[aria-expanded=\"true\"] .site-nav__toggle-icon",
                    CSS.decl("transform", "rotate(90deg)")
                ),
                CSS.rule(
                    ".site-nav__group[hidden]",
                    CSS.decl("display", "none")
                ),
            ],
            media: [
                CSS.media(
                    "(min-width: \(bar)px)",
                    CSS.rule(".site-nav", CSS.decl("display", "block")),
                    CSS.rule(".site-nav__bar-item--primary", CSS.decl("display", "block")),
                    // in the bar now, so not in the panel
                    CSS.rule(".site-nav__panel .site-nav__tree--level-0 > [data-placement=\"primary\"]", CSS.decl("display", "none")),
                    CSS.rule(".site-menu-button", CSS.decl("display", "none"))
                ),
                CSS.media(
                    "(min-width: \(secondary)px)",
                    CSS.rule(".site-nav__bar-item--secondary", CSS.decl("display", "block")),
                    CSS.rule(".site-nav__panel .site-nav__tree--level-0 > [data-placement=\"secondary\"]", CSS.decl("display", "none"))
                ),
                CSS.media(
                    "(prefers-reduced-motion: reduce)",
                    CSS.rule(
                        ".site-nav__panel, .site-nav__panel.is-open, .site-nav__toggle-icon, .site-nav__more-icon",
                        CSS.decl("transition", "none")
                    )
                ),
            ]
        )
    }

    /// The small-screen menu: a full-height sheet from the right.
    var menuStyles: CSSStyleSheet {
        CSSStyleSheet(
            rules: [
                CSS.rule(
                    ".site-menu-button",
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("justify-content", "center"),
                    CSS.decl("width", "44px"),
                    CSS.decl("height", "44px"),
                    CSS.decl("padding", "0"),
                    CSS.decl("border", "1px solid \(Self.border)"),
                    CSS.decl("border-radius", "12px"),
                    CSS.decl("background", Self.surface),
                    CSS.decl("color", Self.ink),
                    CSS.decl("cursor", "pointer")
                ),
                CSS.rule(
                    ".site-menu",
                    CSS.decl("position", "fixed"),
                    CSS.decl("inset", "0 0 0 auto"),
                    CSS.decl("width", "min(360px, 88vw)"),
                    CSS.decl("height", "100dvh"),
                    CSS.decl("max-height", "none"),
                    CSS.decl("margin", "0"),
                    CSS.decl("padding", "0"),
                    CSS.decl("border", "0"),
                    CSS.decl("border-left", "1px solid \(Self.border)"),
                    CSS.decl("background", Self.surface),
                    CSS.decl("color", Self.ink),
                    CSS.decl("box-shadow", "-16px 0 40px rgba(15, 23, 42, 0.14)"),
                    CSS.decl("overflow", "auto"),
                    CSS.decl("overscroll-behavior", "contain"),
                    CSS.decl("flex-direction", "column")
                ),
                CSS.rule(
                    ".site-menu:popover-open",
                    CSS.decl("display", "flex"),
                    CSS.decl("animation", "site-menu-in 0.25s ease-out")
                ),
                CSS.rule(
                    ".site-menu::backdrop",
                    CSS.decl("background", "rgba(15, 23, 42, 0.28)")
                ),
                CSS.rule(
                    ".site-menu__head",
                    CSS.decl("position", "sticky"),
                    CSS.decl("top", "0"),
                    CSS.decl("display", "flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("justify-content", "space-between"),
                    CSS.decl("padding", "0.75rem 0.75rem 0.75rem 1.25rem"),
                    CSS.decl("border-bottom", "1px solid \(Self.border)"),
                    CSS.decl("background", Self.surface)
                ),
                CSS.rule(
                    ".site-menu__title",
                    CSS.decl("margin", "0"),
                    CSS.decl("font-weight", "700"),
                    CSS.decl("color", Self.muted),
                    CSS.decl("font-size", "0.85rem"),
                    CSS.decl("letter-spacing", "0.04em"),
                    CSS.decl("text-transform", "uppercase")
                ),
                CSS.rule(
                    ".site-menu__close",
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("justify-content", "center"),
                    CSS.decl("width", "44px"),
                    CSS.decl("height", "44px"),
                    CSS.decl("padding", "0"),
                    CSS.decl("border", "0"),
                    CSS.decl("border-radius", "12px"),
                    CSS.decl("background", "transparent"),
                    CSS.decl("color", Self.ink),
                    CSS.decl("cursor", "pointer")
                ),
                CSS.rule(
                    ".site-menu__close:hover",
                    CSS.decl("background", Self.soft)
                ),
                CSS.rule(
                    ".site-menu__nav",
                    CSS.decl("flex", "1 0 auto"),
                    CSS.decl("padding", "0.5rem 0.75rem")
                ),
                CSS.rule(
                    ".site-menu .site-nav__link",
                    CSS.decl("min-height", "48px"),
                    CSS.decl("font-size", "1.05rem")
                ),
                CSS.rule(
                    ".site-menu .site-nav__toggle",
                    CSS.decl("width", "48px"),
                    CSS.decl("height", "48px")
                ),
                CSS.rule(
                    ".site-menu__footer",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "0.5rem"),
                    CSS.decl("padding", "1rem 1.25rem calc(1rem + env(safe-area-inset-bottom))"),
                    CSS.decl("border-top", "1px solid \(Self.border)"),
                    CSS.decl("background", Self.soft)
                ),
            ],
            media: [
                CSS.media(
                    "(prefers-reduced-motion: reduce)",
                    CSS.rule(".site-menu:popover-open", CSS.decl("animation", "none"))
                ),
            ],
            keyframes: [
                CSS.keyframes("site-menu-in") {
                    CSS.from {
                        CSS.decl("translate", "100% 0")
                    }
                    CSS.to {
                        CSS.decl("translate", "0 0")
                    }
                },
            ]
        )
    }

    /// Breadcrumbs and the section row.
    var wayfindingStyles: CSSStyleSheet {
        CSSStyleSheet(
            rules: [
                CSS.rule(
                    ".site-breadcrumbs__list",
                    CSS.decl("display", "flex"),
                    CSS.decl("flex-wrap", "wrap"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "0.25rem"),
                    CSS.decl("margin", "0"),
                    CSS.decl("padding", "0"),
                    CSS.decl("list-style", "none"),
                    CSS.decl("font-size", "0.9rem"),
                    CSS.decl("color", Self.muted)
                ),
                CSS.rule(
                    ".site-breadcrumbs__item + .site-breadcrumbs__item::before",
                    // the separator is decoration: empty alternative text
                    CSS.decl("content", "\"›\" / \"\""),
                    CSS.decl("margin-right", "0.25rem"),
                    CSS.decl("color", Self.muted)
                ),
                CSS.rule(
                    ".site-breadcrumbs__link",
                    CSS.decl("color", Self.muted),
                    CSS.decl("text-decoration", "none")
                ),
                CSS.rule(
                    ".site-breadcrumbs__link:hover",
                    CSS.decl("color", Self.ink),
                    CSS.decl("text-decoration", "underline")
                ),
                CSS.rule(
                    ".site-breadcrumbs__link[aria-current=\"page\"]",
                    CSS.decl("color", Self.ink),
                    CSS.decl("font-weight", "600")
                ),
                CSS.rule(
                    ".site-section-nav__list",
                    CSS.decl("display", "flex"),
                    CSS.decl("flex-wrap", "wrap"),
                    CSS.decl("gap", "0.5rem"),
                    CSS.decl("margin", "0"),
                    CSS.decl("padding", "0"),
                    CSS.decl("list-style", "none")
                ),
                CSS.rule(
                    ".site-section-nav__link",
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("min-height", "36px"),
                    CSS.decl("padding", "0 0.9rem"),
                    CSS.decl("border", "1px solid \(Self.border)"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("color", Self.ink),
                    CSS.decl("font-size", "0.92rem"),
                    CSS.decl("text-decoration", "none")
                ),
                CSS.rule(
                    ".site-section-nav__link:hover",
                    CSS.decl("background", Self.soft)
                ),
                CSS.rule(
                    ".site-section-nav__link[aria-current=\"page\"]",
                    CSS.decl("border-color", Self.accent),
                    CSS.decl("color", Self.accent),
                    CSS.decl("font-weight", "600")
                ),
            ]
        )
    }
}
