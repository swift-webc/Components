import CSS

/// The hondenmeesters.nl mobile menu's entrance, kept as a reusable piece
/// (it was tuned by hand, and the menu it belonged to was replaced on
/// 2026-12-05): the popover comes into focus (blur 7px to 0), settles from
/// 1.2 to its size and fades in, while the page behind it dims and blurs.
/// Closing runs the same transitions back (`allow-discrete` keeps it in the
/// top layer until they finish). Without motion it simply appears.
///
/// Motion only: position, size and look stay with the popover's own styles.
/// Not used anywhere yet; give it a popover's selector to use it.
public struct PopoverBlurEntrance:
    Sendable,
    Hashable
{
    /// The popover, e.g. `.site-menu` or `#site-menu`.
    public var selector: String
    /// Prefix of the keyframes' names, unique per page.
    public var name: String

    public var blur: String
    public var scale: String
    public var duration: String
    /// The scale settles a little slower than the fade and the blur.
    public var scaleDuration: String
    public var backdrop: String
    public var backdropBlur: String

    public init(
        selector: String,
        name: String = "popover-blur-entrance",
        blur: String = "7px",
        scale: String = "1.2",
        duration: String = "0.5s",
        scaleDuration: String = "0.7s",
        backdrop: String = "rgba(0,0,0,.18)",
        backdropBlur: String = "6px"
    ) {
        self.selector = selector
        self.name = name
        self.blur = blur
        self.scale = scale
        self.duration = duration
        self.scaleDuration = scaleDuration
        self.backdrop = backdrop
        self.backdropBlur = backdropBlur
    }

    public var stylesheet: CSSStyleSheet {
        let open = "\(selector):popover-open"

        return CSSStyleSheet(
            rules: [
                CSS.rule(
                    selector,
                    CSS.decl("opacity", "0"),
                    CSS.decl("filter", "blur(\(blur))"),
                    CSS.decl("scale", "\(scale)"),
                    CSS.decl(
                        "transition",
                        "opacity \(duration) ease, filter \(duration) ease, scale \(scaleDuration) ease, display \(duration) allow-discrete, overlay \(duration) allow-discrete"
                    )
                ),
                CSS.rule(
                    open,
                    CSS.decl("opacity", "1"),
                    CSS.decl("scale", "1.0"),
                    CSS.decl("filter", "blur(0px)"),
                    CSS.decl("animation", "\(name)-in \(duration) ease")
                ),
                CSS.rule(
                    "\(selector)::backdrop",
                    CSS.decl("background", "\(backdrop)"),
                    CSS.decl("backdrop-filter", "blur(\(backdropBlur))"),
                    CSS.decl("-webkit-backdrop-filter", "blur(\(backdropBlur))")
                ),
                CSS.rule(
                    "\(open)::backdrop",
                    CSS.decl("animation", "\(name)-backdrop-in \(duration) ease")
                ),
            ],
            media: [
                CSS.media(
                    "(prefers-reduced-motion: reduce)",
                    CSS.rule(
                        "\(selector), \(open), \(open)::backdrop",
                        CSS.decl("animation", "none"),
                        CSS.decl("transition", "none")
                    )
                ),
            ],
            keyframes: [
                CSS.keyframes("\(name)-in") {
                    CSS.from {
                        CSS.decl("opacity", "0")
                        CSS.decl("filter", "blur(\(blur))")
                        CSS.decl("scale", "\(scale)")
                    }
                    CSS.to {
                        CSS.decl("opacity", "1")
                        CSS.decl("filter", "blur(0px)")
                        CSS.decl("scale", "1.0")
                    }
                },
                CSS.keyframes("\(name)-backdrop-in") {
                    CSS.from {
                        CSS.decl("opacity", "0")
                    }
                    CSS.to {
                        CSS.decl("opacity", "1")
                    }
                },
            ]
        )
    }
}
