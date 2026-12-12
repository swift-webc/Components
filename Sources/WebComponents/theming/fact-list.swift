import CSS
import Constructors
import DSL
import HTML

/// Terms and their values, side by side (`<dl>`): the facts about a
/// session, an order, a record. Terms in the muted text colour, values in
/// the text colour; on a narrow screen each term sits above its value.
///
/// A fact's `attributes` go on its value (`<dd>`), so a page script can
/// fill it in.
public struct FactList: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-facts"

    public enum Token: String, CaseIterable, Sendable {
        case term
        case value
        case gap_row = "gap-row"
        case gap_column = "gap-column"
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .term: return .role(.color(.text_muted))
        case .value: return .role(.color(.text))
        case .gap_row: return .role(.space(.xs))
        case .gap_column: return .role(.space(.l))
        }
    }

    public struct Fact: Sendable {
        public let term: String
        public let value: String
        public let attributes: HTMLAttribute

        public init(
            _ term: String,
            _ value: String = "",
            attributes: HTMLAttribute = [:]
        ) {
            self.term = term
            self.value = value
            self.attributes = attributes
        }
    }

    public let facts: [Fact]

    public init(
        _ facts: [Fact]
    ) {
        self.facts = facts
    }

    public var nodes: ReusableComponentNodes {
        .body([element], stylesheets: [Self.css()])
    }

    public var element: any HTMLNode {
        let s = Self.selectors
        let facts = self.facts
        return HTML.el(.dl, .class([s.root])) {
            for fact in facts {
                HTML.el(.dt, .class([s.element("term")])) { HTML.text(fact.term) }
                HTML.el(.dd, Self.value(fact)) { HTML.text(fact.value) }
            }
        }
    }

    private static func value(
        _ fact: Fact
    ) -> HTMLAttribute {
        var attrs = HTMLAttribute.class([selectors.element("value")])
        attrs.merge(fact.attributes)
        return attrs
    }

    public static func css() -> CSSStyleSheet {
        let s = selectors
        let root = "." + s.root.rawValue

        return CSSStyleSheet(
            rules: [
                themedRule(
                    root,
                    """
                    display: grid;
                    grid-template-columns: max-content minmax(0, 1fr);
                    gap: \(token(.gap_row)) \(token(.gap_column));
                    margin: 0
                    """
                ),
                CSS.rule("." + s.element("term").rawValue, themed("color", token(.term))),
                CSS.rule("." + s.element("value").rawValue, themed("margin", "0"), themed("color", token(.value)), themed("overflow-wrap", "anywhere")),
            ],
            media: [
                CSS.media(
                    "(max-width: 30rem)",
                    CSS.rule(root, themed("grid-template-columns", "minmax(0, 1fr)"), themed("row-gap", "0")),
                    CSS.rule("." + s.element("value").rawValue, themed("margin-bottom", CSSTheme.value(.space(.s)).description))
                ),
            ]
        )
    }
}
