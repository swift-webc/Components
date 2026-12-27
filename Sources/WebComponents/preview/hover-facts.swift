import Constructors
import CSS
import HTML

/// A small label that shows a card of facts on hover or focus: a title,
/// label–value rows and an optional note. For metadata a reader may want
/// to check but not read every time, such as which model helped make an
/// item. The card is the docs' inline hover card, a size smaller; the
/// trigger is a button, so it is reachable by keyboard and tap, and the
/// card is its description for assistive technology.
public struct HoverFacts: SelectableComponent {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-hover-facts"

    public struct Fact: Sendable, Hashable {
        public let label: String
        public let value: String
        /// Shown in the monospace face (identifiers, run names).
        public let code: Bool

        public init(
            _ label: String,
            _ value: String,
            code: Bool = false
        ) {
            self.label = label
            self.value = value
            self.code = code
        }
    }

    public struct Link: Sendable, Hashable {
        public let label: String
        public let href: String

        public init(
            _ label: String,
            href: String
        ) {
            self.label = label
            self.href = href
        }
    }

    /// Unique on the page: ties the trigger to its card.
    public let id: String
    public let label: HTMLFragment
    public let title: String
    public let facts: [Fact]
    public let note: String?
    /// Where the card leads on; the card stays open while it has focus.
    public let link: Link?
    public let zIndex: Int

    public init(
        id: String,
        label: HTMLFragment,
        title: String,
        facts: [Fact],
        note: String? = nil,
        link: Link? = nil,
        zIndex: Int = 1000
    ) {
        self.id = id
        self.label = label
        self.title = title
        self.facts = facts
        self.note = note
        self.link = link
        self.zIndex = zIndex
    }

    public var nodes: ReusableComponentNodes {
        .body(
            [
                HTML.span(["class": Self.block]) {
                    HTML.button([
                        "type": "button",
                        "class": "\(Self.block)__trigger",
                        "aria-describedby": id,
                    ]) {
                        label
                    }

                    HTML.span(["class": "\(Self.block)__card", "id": id, "role": link == nil ? "tooltip" : "note"]) {
                        HTML.span(["class": "\(Self.block)__meta"]) {
                            HTML.span(["class": "\(Self.block)__title"]) {
                                HTML.text(title)
                            }
                            if !facts.isEmpty {
                                HTML.span(["class": "\(Self.block)__facts"]) {
                                    for fact in facts {
                                        // `data-label`: the lift to Markdown joins it to its value
                                        HTML.span(["class": "\(Self.block)__label", "data-label": ""]) {
                                            HTML.text(fact.label)
                                        }
                                        HTML.span(["class": "\(Self.block)__value" + (fact.code ? " \(Self.block)__value--code" : "")]) {
                                            HTML.text(fact.value)
                                        }
                                    }
                                }
                            }
                            if let note {
                                HTML.span(["class": "\(Self.block)__note"]) {
                                    HTML.text(note)
                                }
                            }
                            if let link {
                                HTML.a(link.href, ["class": "\(Self.block)__more"]) { HTML.text(link.label + " →") }
                            }
                        }
                    }
                }
            ],
            stylesheets: [Self.stylesheet(zIndex: zIndex)]
        )
    }

    /// The element alone, for placing inline; its stylesheet comes from
    /// `stylesheet(zIndex:)`, once per page.
    public func node() -> any HTMLNode {
        nodes.body[0]
    }

    public static func stylesheet(
        zIndex: Int = 1000
    ) -> CSSStyleSheet {
        let root = "." + block
        let base = PreviewRoles.inlineCard(
            root: root,
            text: "note",
            zIndex: zIndex
        )
        return CSSStyleSheet(
            rules: base.rules + [
                themedRule(
                    root + "__trigger",
                    """
                    margin: 0;
                    padding: 0;
                    border: 0;
                    background: none;
                    color: inherit;
                    font: inherit;
                    line-height: inherit;
                    cursor: help
                    """
                ),
                themedRule(
                    root + "__trigger:focus-visible",
                    """
                    outline: 2px solid \(PreviewRoles.link);
                    outline-offset: 2px;
                    border-radius: \(PreviewRoles.radiusSmall)
                    """
                ),
                themedRule(
                    root + "__card",
                    """
                    min-width: 200px;
                    max-width: min(300px, calc(100vw - 32px));
                    padding: 10px 12px;
                    font-size: 13px
                    """
                ),
                themedRule(
                    root + "__title",
                    """
                    font-size: 13.5px
                    """
                ),
                themedRule(
                    root + "__facts",
                    """
                    display: grid;
                    grid-template-columns: auto minmax(0, 1fr);
                    gap: 3px 12px;
                    margin-top: 2px
                    """
                ),
                themedRule(
                    root + "__label",
                    """
                    color: \(PreviewRoles.muted)
                    """
                ),
                themedRule(
                    root + "__value",
                    """
                    color: \(PreviewRoles.ink);
                    overflow-wrap: anywhere
                    """
                ),
                themedRule(
                    root + "__value--code",
                    """
                    font-family: \(PreviewRoles.mono);
                    font-size: 12px
                    """
                ),
                themedRule(
                    root + "__note",
                    """
                    font-size: 12.5px;
                    margin-top: 2px
                    """
                ),
                themedRule(
                    root + "__more",
                    """
                    margin-top: 4px;
                    color: \(PreviewRoles.link)
                    """
                ),
            ],
            media: base.media
        )
    }
}
