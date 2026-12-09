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

/// A rule from `property: value; …` text (values may hold `;` inside
/// quotes or parentheses): how the larger themed components write theirs.
func themedRule(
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

/// A theme value as CSS text: `var(--wc-color-text, #1f2328)`.
func themeValue(
    _ key: CSSTheme.Key
) -> String {
    CSSTheme.value(key).description
}

private extension String {
    var trimmingWhitespace: String {
        var text = Substring(self)
        while let first = text.first, first.isWhitespace { text = text.dropFirst() }
        while let last = text.last, last.isWhitespace { text = text.dropLast() }
        return String(text)
    }
}
