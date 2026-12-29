import HTML

public extension Citation {
    /// How a citation shows in the text and what its card holds. The
    /// default is the numbered mark whose card describes the work.
    struct Presentation: Sendable {
        public enum Label: Sendable, Hashable {
            /// `[3]`, raised.
            case number
            /// The source by name, in the running text: `[RDA (2022), p. 16]`.
            case text(String)
        }

        public enum Destination: Sendable, Hashable {
            /// The entry in this page's own list.
            case references
            /// A page of ours, such as the finding's.
            case page(String)
            /// The work itself, where it is published.
            case source
        }

        public let label: Label
        public let destination: Destination
        public let excerpt: Excerpt?
        /// Whether the page's list of references carries it. Off on a site
        /// that keeps its sources on pages of their own.
        public let listed: Bool

        public init(
            label: Label = .number,
            destination: Destination = .references,
            excerpt: Excerpt? = nil,
            listed: Bool = true
        ) {
            self.label = label
            self.destination = destination
            self.excerpt = excerpt
            self.listed = listed
        }

        public static let numbered = Presentation()

        public static func named(
            _ label: String,
            to destination: Destination = .source,
            excerpt: Excerpt? = nil,
            listed: Bool = true
        ) -> Presentation {
            Presentation(
                label: .text(label),
                destination: destination,
                excerpt: excerpt,
                listed: listed
            )
        }
    }

    /// What was read in the source at this point, for the card.
    struct Excerpt: Sendable {
        public enum Quote: Sendable, Hashable {
            case words(String, language: String?)
            /// There is a quote and it may not be shown. The words are not
            /// carried, so no page can print them.
            case withheld
        }

        public let claim: HTMLFragment
        public let quote: Quote?
        /// Where the source stands: "Current", "Superseded".
        public let standing: String?

        public init(
            claim: HTMLFragment,
            quote: Quote? = nil,
            standing: String? = nil
        ) {
            self.claim = claim
            self.quote = quote
            self.standing = standing
        }
    }
}

/// The card's own words, in the page's language.
public struct CitationLexicon: Sendable, Hashable {
    public let source: String
    public let show: String
    public let toReferences: String
    public let toPage: String
    public let withheld: String
    /// Its journal withdrew it.
    public let retracted: String

    public init(
        source: String,
        show: String,
        toReferences: String,
        toPage: String,
        withheld: String,
        retracted: String
    ) {
        self.retracted = retracted
        self.source = source
        self.show = show
        self.toReferences = toReferences
        self.toPage = toPage
        self.withheld = withheld
    }

    public static let dutch = CitationLexicon(
        source: "Bron",
        show: "Toon bron",
        toReferences: "Naar referentieblok",
        toPage: "Naar de vindplaats",
        withheld: "Er is een citaat, maar dat mogen we hier niet weergeven.",
        retracted: "teruggetrokken"
    )

    public static let english = CitationLexicon(
        source: "Source",
        show: "Show source",
        toReferences: "To the references",
        toPage: "Open the finding",
        withheld: "There is a quote, but we may not show it here.",
        retracted: "retracted"
    )
}
