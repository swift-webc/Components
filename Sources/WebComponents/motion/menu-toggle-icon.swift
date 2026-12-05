import CSS
import HTML

/// Three lines that morph into an ✕ when their button opens what it
/// controls: the middle line fades, the outer two meet in the middle and
/// rotate ±45°. Open is `aria-expanded="true"` on the button (or its
/// `.open` class). First made for the docs menu button
/// (`DocsMobileMenuButton`, which builds on this).
///
/// The icon only: the button around it (size, border, when it shows) is the
/// caller's. The button needs `position: relative` and a fixed size, since
/// the lines are positioned in it.
public struct MenuToggleIcon:
    Sendable,
    Hashable
{
    /// The button's class; the lines are `<block>__line`.
    public var block: String
    /// Inset of the lines from the button's sides.
    public var inset: String
    public var thickness: String
    /// Distance of the outer lines from the middle one.
    public var spacing: String

    public init(
        block: String,
        inset: String = "10px",
        thickness: String = "1.5px",
        spacing: String = "6px"
    ) {
        self.block = block
        self.inset = inset
        self.thickness = thickness
        self.spacing = spacing
    }

    /// The three lines, to put inside the button.
    public var lines: [any HTMLNode] {
        [
            HTML.span(["class": "\(block)__line"]) {},
            HTML.span(["class": "\(block)__line"]) {},
            HTML.span(["class": "\(block)__line"]) {},
        ]
    }

    /// The lines and the morph.
    public var rules: [CSSRule] {
        let open = { (child: Int) in
            ".\(block).open .\(block)__line:nth-child(\(child)), .\(block)[aria-expanded=\"true\"] .\(block)__line:nth-child(\(child))"
        }

        return [
            CSS.rule(
                ".\(block)__line",
                CSS.decl("position", "absolute"),
                CSS.decl("left", "\(inset)"),
                CSS.decl("right", "\(inset)"),
                CSS.decl("height", "\(thickness)"),
                CSS.decl("border-radius", "999px"),
                CSS.decl("background", "currentColor"),
                CSS.decl("transform-origin", "center"),
                CSS.decl("transition", "transform 160ms ease, opacity 120ms ease")
            ),

            CSS.rule(
                ".\(block)__line:nth-child(1)",
                CSS.decl("transform", "translateY(-\(spacing))")
            ),

            CSS.rule(
                ".\(block)__line:nth-child(2)",
                CSS.decl("transform", "translateY(0)")
            ),

            CSS.rule(
                ".\(block)__line:nth-child(3)",
                CSS.decl("transform", "translateY(\(spacing))")
            ),

            CSS.rule(
                open(1),
                CSS.decl("transform", "translateY(0) rotate(45deg)")
            ),

            CSS.rule(
                open(2),
                CSS.decl("opacity", "0")
            ),

            CSS.rule(
                open(3),
                CSS.decl("transform", "translateY(0) rotate(-45deg)")
            ),
        ]
    }
}
