import CSS
import DSL

/// How a site's pages choose their scheme: the configuration the theme
/// sheet and the site's chrome (a footer, a menu) read.
public enum ThemeAppearance: Sendable, Equatable {
    /// Light only, no control: pages without a reviewed dark design.
    case lightOnly
    /// The reader chooses (`ThemeToggle`), kept under `key`; `initial`
    /// until they do. `.system` follows the system, without script too.
    case selectable(key: String, initial: ThemeToggle.Mode = .system)

    /// The theme sheet for `tokens` under this appearance.
    public func stylesheet(
        _ tokens: Theme.Tokens
    ) -> CSSStyleSheet {
        switch self {
        case .lightOnly:
            return CSSTheme.lightStyleSheet(tokens)
        case .selectable(_, let initial):
            return CSSTheme.toggledStyleSheet(tokens, followsSystem: initial == .system)
        }
    }

    /// A toggle for this appearance; nil when there is nothing to choose.
    public func toggle(
        placement: ThemeToggle.Placement = .inline,
        labels: ThemeToggle.Labels = .dutch,
        showsLabel: Bool = true,
        icons: Bool = false
    ) -> ThemeToggle? {
        switch self {
        case .lightOnly:
            return nil
        case .selectable(let key, let initial):
            return ThemeToggle(key: key, initial: initial, placement: placement, labels: labels, showsLabel: showsLabel, icons: icons)
        }
    }
}
