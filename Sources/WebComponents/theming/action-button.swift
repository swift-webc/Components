import CSS
import Constructors
import DSL
import HTML
import JS

/// A button or a link that looks like one: `.primary` fills with the
/// theme's action colour (accent, brand or ink, as the language says) and
/// hovers to `action-hover`; `.secondary` is outlined, `.quiet` text only,
/// `.danger` outlined in the theme's danger colour for actions that can't be
/// undone. Its corners follow the language's controls (pill or box).
///
/// `confirm`: the button asks for a second click first. The first click
/// changes its label to `confirm` ("Click again: every device signs out")
/// and fills it; a second click within 4 seconds goes through to the
/// page's own click handler, otherwise it returns to its label.
/// `confirmScript` does this for every such button on the page (the page
/// brings it once; `nodes` brings it when `confirm` is set).
public struct ActionButton: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-button"

    public enum Token: String, CaseIterable, Sendable {
        case fill
        case ink
        case hover_fill = "hover-fill"
        case hover_ink = "hover-ink"
        case edge
        case radius
        case padding_block = "padding-block"
        case padding_inline = "padding-inline"
        case size
        case weight
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .fill: return .role(.color(.action))
        case .ink: return .role(.color(.action_contrast))
        case .hover_fill: return .role(.color(.action_hover))
        case .hover_ink: return .role(.color(.action_contrast))
        case .edge: return .literal("transparent")
        case .radius: return .role(.radius(.pill))
        case .padding_block: return .derived("calc(" + CSSTheme.value(.space(.s)).description + " + 0.25rem)")
        case .padding_inline: return .derived("calc(" + CSSTheme.value(.space(.m)).description + " + 0.375rem)")
        case .size: return .literal("0.95rem")
        case .weight: return .role(.weight(.strong))
        }
    }

    public enum Variant: String, Sendable, CaseIterable {
        case primary
        case secondary
        case quiet
        case danger
    }

    public enum Action: Sendable {
        /// A link (`<a href>`).
        case link(String)
        /// A `<button type="button">`.
        case button
        /// A `<button type="submit">`.
        case submit
    }

    public let label: String
    public let action: Action
    public let variant: Variant
    public let confirm: String?
    /// More attributes (a page script's `data-*` hook, `hidden`, `id`);
    /// `class` stays the component's.
    public let attributes: HTMLAttribute

    public init(
        _ label: String,
        action: Action,
        variant: Variant = .primary,
        confirm: String? = nil,
        attributes: HTMLAttribute = [:]
    ) {
        self.label = label
        self.action = action
        self.variant = variant
        self.confirm = confirm
        self.attributes = attributes
    }

    public var nodes: ReusableComponentNodes {
        let s = Self.selectors
        // one class attribute: `merge` would add a second
        var attrs = HTMLAttribute.class(variant == .primary ? [s.root] : [s.root, s.modifier(variant.rawValue)])
        attrs.merge(attributes)
        if let confirm { attrs.merge(["data-wc-confirm": confirm]) }

        let node: any HTMLNode
        switch action {
        case .link(let href):
            node = HTML.a(href, attrs) { HTML.text(label) }
        case .button:
            attrs.merge(["type": "button"])
            node = HTML.button(attrs) { HTML.text(label) }
        case .submit:
            attrs.merge(["type": "submit"])
            node = HTML.button(attrs) { HTML.text(label) }
        }

        return .body([node], stylesheets: [Self.css()], scripts: confirm == nil ? [] : [Self.confirmScript])
    }

    /// The two-click confirmation for every `[data-wc-confirm]` button: a
    /// capture listener on the document, so the page's handler sees only
    /// the confirming click.
    public static var confirmScript: JSScript {
        JSSource(confirmRuntime).as_inline_script()
    }

    public static let confirmRuntime = #"""
(() => {
  if (window.__wcConfirm) return;
  window.__wcConfirm = true;
  const reset = (button) => {
    if (!button.hasAttribute("data-wc-armed")) return;
    button.removeAttribute("data-wc-armed");
    button.textContent = button.getAttribute("data-wc-label");
  };
  document.addEventListener("click", (event) => {
    const button = event.target && event.target.closest ? event.target.closest("[data-wc-confirm]") : null;
    if (!button || button.disabled) return;
    if (button.hasAttribute("data-wc-armed")) { reset(button); return; }
    event.preventDefault();
    event.stopImmediatePropagation();
    button.setAttribute("data-wc-label", button.textContent);
    button.setAttribute("data-wc-armed", "");
    button.textContent = button.getAttribute("data-wc-confirm");
    setTimeout(() => reset(button), 4000);
  }, true);
})();
"""#

    public static func css() -> CSSStyleSheet {
        let s = selectors
        let root = "." + s.root.rawValue
        let secondary = "." + s.modifier(Variant.secondary.rawValue).rawValue
        let quiet = "." + s.modifier(Variant.quiet.rawValue).rawValue
        let danger = "." + s.modifier(Variant.danger.rawValue).rawValue
        let dangerColor = CSSTheme.value(.color(.danger)).description
        let text = CSSTheme.value(.color(.text)).description
        let hover = "color-mix(in oklab, " + text + " calc(" + CSSTheme.value(.state(.hover)).description + " * 100%), transparent)"

        return CSSStyleSheet(
            rules: [
                CSS.rule(
                    root,
                    themed("display", "inline-flex"),
                    themed("align-items", "center"),
                    themed("justify-content", "center"),
                    themed("gap", "0.5em"),
                    themed("padding", token(.padding_block) + " " + token(.padding_inline)),
                    themed("border", "1px solid " + token(.edge)),
                    themed("border-radius", token(.radius)),
                    themed("background", token(.fill)),
                    themed("color", token(.ink)),
                    themed("font", "inherit"),
                    themed("font-size", token(.size)),
                    themed("font-weight", token(.weight)),
                    themed("line-height", "1.2"),
                    themed("text-decoration", "none"),
                    themed("white-space", "nowrap"),
                    themed("cursor", "pointer"),
                    themed("transition", "background " + CSSTheme.value(.duration(.fast)).description + " " + CSSTheme.value(.easing).description + ", color " + CSSTheme.value(.duration(.fast)).description + " " + CSSTheme.value(.easing).description)
                ),
                CSS.rule(
                    root + ":hover",
                    themed("background", token(.hover_fill)),
                    themed("color", token(.hover_ink))
                ),
                CSS.rule(root + ":focus-visible", ThemedFocus.declarations),
                CSS.rule(root + "[hidden]", themed("display", "none")),
                CSS.rule(
                    secondary,
                    themed(variable(.fill), "transparent"),
                    themed(variable(.ink), text),
                    themed(variable(.edge), CSSTheme.value(.color(.border)).description),
                    themed(variable(.hover_fill), hover),
                    themed(variable(.hover_ink), text)
                ),
                CSS.rule(
                    quiet,
                    themed(variable(.fill), "transparent"),
                    themed(variable(.ink), text),
                    themed(variable(.hover_fill), hover),
                    themed(variable(.hover_ink), text)
                ),
                CSS.rule(
                    danger,
                    themed(variable(.fill), "transparent"),
                    themed(variable(.ink), dangerColor),
                    themed(variable(.edge), "color-mix(in oklab, " + dangerColor + " 45%, transparent)"),
                    themed(variable(.hover_fill), "color-mix(in oklab, " + dangerColor + " 10%, transparent)"),
                    themed(variable(.hover_ink), dangerColor)
                ),
                // asking for the second click: filled, in danger for a
                // danger button and in the action colour otherwise
                CSS.rule(
                    root + "[data-wc-armed]",
                    themed(variable(.fill), CSSTheme.value(.color(.action)).description),
                    themed(variable(.ink), CSSTheme.value(.color(.action_contrast)).description),
                    themed(variable(.hover_fill), CSSTheme.value(.color(.action)).description),
                    themed(variable(.hover_ink), CSSTheme.value(.color(.action_contrast)).description)
                ),
                CSS.rule(
                    danger + "[data-wc-armed]",
                    themed(variable(.fill), dangerColor),
                    themed(variable(.ink), CSSTheme.value(.color(.danger_contrast)).description),
                    themed(variable(.edge), dangerColor),
                    themed(variable(.hover_fill), dangerColor),
                    themed(variable(.hover_ink), CSSTheme.value(.color(.danger_contrast)).description)
                ),
                CSS.rule(
                    root + "[disabled], " + root + "[aria-busy=\"true\"]",
                    themed("opacity", "max(" + CSSTheme.value(.state(.disabled)).description + ", 0.55)"),
                    themed("cursor", "progress")
                ),
            ]
        )
    }
}
