import CSS
import DSL
import HTML

/// A component styled by its own tokens only (component theming, T1–T2):
/// its rules read `--<block>-<token>`, and each token's default sits in
/// the `var()` fallback, so a site, a section around it (a tone) or the
/// instance can override it without touching the rules.
///
/// Defaults read the theme's roles at the place the component renders, so
/// inside a tone (`data-tone="inverse"`) every themed component takes the
/// tone's roles: no variant per tone is needed.
public protocol ThemedComponent {
    associatedtype Token: RawRepresentable & CaseIterable & Sendable where Token.RawValue == String

    static var block: String { get }

    static func fallback(
        _ token: Token
    ) -> TokenDefault
}

/// Where a component token's default comes from.
public enum TokenDefault:
    Sendable,
    Hashable
{
    /// A theme token (`--wc-color-action`), with the standard value behind it.
    case role(CSSTheme.Key)
    /// A fixed value.
    case literal(String)
    /// CSS computed from theme tokens (`color-mix(…)`).
    case derived(String)
    /// No default: the declaration resolves to nothing unless set.
    case unset
}

public extension ThemedComponent {
    /// `--wc-button-fill`.
    static func variable(
        _ token: Token
    ) -> String {
        "--" + block + "-" + token.rawValue
    }

    /// `var(--wc-button-fill, var(--wc-color-action, #0969da))`: what a
    /// rule writes.
    static func token(
        _ token: Token
    ) -> String {
        switch fallback(token) {
        case .role(let key):
            return "var(" + variable(token) + ", " + CSSTheme.value(key).description + ")"
        case .literal(let value), .derived(let value):
            return "var(" + variable(token) + ", " + value + ")"
        case .unset:
            return "var(" + variable(token) + ")"
        }
    }

    /// Every token and its default as CSS, in declaration order: for a
    /// token table (design.lan, the inspector).
    static var tokenTable: [(name: String, fallback: String)] {
        Token.allCases.map { token in
            let text: String
            switch fallback(token) {
            case .role(let key): text = CSSTheme.value(key).description
            case .literal(let value), .derived(let value): text = value
            case .unset: text = "(unset)"
            }
            return (variable(token), text)
        }
    }
}

public extension CSSTheme {
    /// `data-tone="inverse"` on a container: the theme's roles inside it
    /// become the tone's (CSSTheme's tone rules), and it paints itself in
    /// the tone's surface and text.
    static func tone(
        _ tone: Theme.Tokens.Tone
    ) -> HTMLAttribute {
        [toneAttribute: tone.rawValue]
    }
}

/// The focus ring every themed control draws: the theme's ring and, when
/// two-tone, its band.
enum ThemedFocus {
    static let declarations: [CSSDeclaration] = [
        themed("outline", "var(--wc-focus-width, 2px) solid " + CSSTheme.value(.color(.focus)).description),
        themed("outline-offset", "var(--wc-focus-offset, 2px)"),
        themed("box-shadow", "var(--wc-effect-focus-halo, none)"),
    ]
}

/// A declaration from text: the property and value as written.
func themed(
    _ property: String,
    _ value: String
) -> CSSDeclaration {
    CSSDeclaration(property: .raw(property), value: .raw(value))
}
