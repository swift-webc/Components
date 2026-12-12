import CSS
import Constructors
import DSL
import HTML

/// A card over a dimmed page that keeps the page as it is underneath: sign
/// in again, confirm it's you, a question before an action. Scripts build
/// it when they need it, with these classes:
///
/// ```html
/// <div class="wc-dialog" role="dialog" aria-modal="true" aria-labelledby="…">
///   <form class="wc-dialog__card">
///     <h2 class="wc-dialog__title">…</h2>
///     <p class="wc-dialog__text">…</p>
///     <div class="wc-dialog__body">fields (FormFields.field)</div>
///     <p class="wc-dialog__error" role="alert" hidden></p>
///     <div class="wc-dialog__actions">buttons (ActionButton classes)</div>
///   </form>
/// </div>
/// ```
///
/// The scrim, surface, corners and lift come from the theme, so the dialog
/// matches whatever site it opens on, in light and dark.
public enum ModalDialog: SelectableComponent, ThemedComponent {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-dialog"

    public enum Token: String, CaseIterable, Sendable {
        case scrim
        case surface
        case ink
        case radius
        case lift
        case padding
        case width
        case layer
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .scrim: return .derived("color-mix(in oklab, black calc(" + CSSTheme.value(.scrim).description + " * 100%), transparent)")
        case .surface: return .role(.color(.surface_overlay))
        case .ink: return .role(.color(.text))
        case .radius: return .role(.radius(.l))
        case .lift: return .role(.shadow(.high))
        case .padding: return .role(.space(.l))
        case .width: return .literal("26rem")
        case .layer: return .role(.layer(.modal))
        }
    }

    public var nodes: ReusableComponentNodes {
        .body([], stylesheets: [Self.css()])
    }

    public static func css() -> CSSStyleSheet {
        let s = selectors
        let root = "." + s.root.rawValue
        func part(_ name: String) -> String { "." + s.element(name).rawValue }

        return CSSStyleSheet(
            rules: [
                themedRule(
                    root,
                    """
                    position: fixed;
                    inset: 0;
                    z-index: \(token(.layer));
                    display: grid;
                    place-items: center;
                    padding: \(CSSTheme.value(.space(.m)).description);
                    background: \(token(.scrim));
                    backdrop-filter: blur(2px)
                    """
                ),
                themedRule(
                    part("card"),
                    """
                    width: min(\(token(.width)), 100%);
                    box-sizing: border-box;
                    display: grid;
                    gap: \(CSSTheme.value(.space(.m)).description);
                    margin: 0;
                    padding: \(token(.padding));
                    border-radius: \(token(.radius));
                    background: \(token(.surface));
                    color: \(token(.ink));
                    box-shadow: \(token(.lift))
                    """
                ),
                themedRule(
                    part("title"),
                    """
                    margin: 0;
                    font-family: \(CSSTheme.value(.font(.heading)).description);
                    font-size: \(CSSTheme.value(.size(.l)).description);
                    font-weight: \(CSSTheme.value(.weight(.heading)).description)
                    """
                ),
                CSS.rule(part("text"), themed("margin", "0"), themed("color", CSSTheme.value(.color(.text_muted)).description)),
                CSS.rule(part("body"), themed("display", "grid"), themed("gap", CSSTheme.value(.space(.s)).description)),
                CSS.rule(
                    part("error"),
                    themed("margin", "0"),
                    themed("color", CSSTheme.value(.color(.danger)).description),
                    themed("font-size", CSSTheme.value(.size(.s)).description)
                ),
                themedRule(
                    part("actions"),
                    """
                    display: flex;
                    flex-wrap: wrap;
                    justify-content: flex-end;
                    gap: \(CSSTheme.value(.space(.s)).description);
                    margin-top: \(CSSTheme.value(.space(.xs)).description)
                    """
                ),
                CSS.rule(root + " [hidden]", themed("display", "none !important")),
            ]
        )
    }
}
