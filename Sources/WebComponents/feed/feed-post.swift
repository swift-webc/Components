/// One post in a `PostFeed`: who, when, their words, and what it is about as
/// cards. The words are the page's own text; a post elsewhere (a social
/// network, a newspaper) is a card that links to it, never an embed, so
/// the page loads nothing from there.
public struct FeedPost: Sendable, Hashable {
    /// Who a post is by.
    public struct Author: Sendable, Hashable {
        public let name: String
        /// The letters in the round mark; by default the name's initials.
        public let mark: String

        public init(
            _ name: String,
            mark: String? = nil
        ) {
            self.name = name
            self.mark = mark ?? Self.initials(name)
        }

        /// Two letters for a name's mark: "Ada Lovelace" is AL.
        public static func initials(
            _ name: String
        ) -> String {
            let words = name.split(separator: " ").filter { $0.first?.isLetter ?? false }
            let letters = words.count > 1 ? [words.first, words.last].compactMap { $0?.first } : Array(name.filter(\.isLetter).prefix(2))
            return String(letters).uppercased()
        }
    }

    public struct Tag: Sendable, Hashable {
        public enum Tone: String, Sendable, Hashable, CaseIterable {
            case plain
            case accent
            case warning
        }

        public let label: String
        public let href: String?
        public let tone: Tone

        public init(
            _ label: String,
            href: String? = nil,
            tone: Tone = .plain
        ) {
            self.label = label
            self.href = href
            self.tone = tone
        }
    }

    public struct Link: Sendable, Hashable {
        public let label: String
        public let href: String
        /// Leaves the site: a new tab, marked ↗.
        public let external: Bool

        public init(
            _ label: String,
            href: String,
            external: Bool = true
        ) {
            self.label = label
            self.href = href
            self.external = external
        }
    }

    public struct Image: Sendable, Hashable {
        public let src: String
        public let alt: String
        public let width: Int?
        public let height: Int?

        public init(
            src: String,
            alt: String,
            width: Int? = nil,
            height: Int? = nil
        ) {
            self.src = src
            self.alt = alt
            self.width = width
            self.height = height
        }
    }

    /// A film the site serves itself: a plain player that loads nothing until
    /// it is played. One on a platform is a `Card` with `playable`.
    public struct Video: Sendable, Hashable {
        public let src: String
        /// Shown before it plays, and its size.
        public let poster: Image

        public init(
            src: String,
            poster: Image
        ) {
            self.src = src
            self.poster = poster
        }
    }

    public enum Media: Sendable, Hashable {
        case image(Image)
        case video(Video)
    }

    /// What the post is about: a page, an article, a post elsewhere.
    public struct Card: Sendable, Hashable {
        public let title: String
        public let tag: Tag?
        public let detail: String?
        /// Nil: the card is not a link.
        public let href: String?
        public let external: Bool
        public let image: Image?
        /// It leads to something to watch: a play mark on the image, or before
        /// the title without one.
        public let playable: Bool

        public init(
            _ title: String,
            tag: Tag? = nil,
            detail: String? = nil,
            href: String? = nil,
            external: Bool = false,
            image: Image? = nil,
            playable: Bool = false
        ) {
            self.title = title
            self.tag = tag
            self.detail = detail
            self.href = href
            self.external = external
            self.image = image
            self.playable = playable
        }
    }

    /// The id the post can be linked to (`#powned-hondenbeten`).
    public let id: String?
    /// The mark is the first one's.
    public let authors: [Author]
    /// What they did ("revised"); nil: nothing between name and date.
    public let action: String?
    /// As shown: "20 oktober 2025".
    public let date: String
    /// For `<time datetime>`: "2025-10-20".
    public let datetime: String
    public let tags: [Tag]
    public let words: String?
    /// Its own photos and films; two or more sit side by side.
    public let media: [Media]
    public let cards: [Card]
    /// Further places to read or watch it.
    public let links: [Link]
    /// What each of the feed's facets filters on, by facet key.
    public let facets: [String: [String]]

    public init(
        id: String? = nil,
        by authors: [Author],
        action: String? = nil,
        date: String,
        datetime: String,
        tags: [Tag] = [],
        words: String? = nil,
        media: [Media] = [],
        cards: [Card] = [],
        links: [Link] = [],
        facets: [String: [String]] = [:]
    ) {
        self.id = id
        self.authors = authors
        self.action = action
        self.date = date
        self.datetime = datetime
        self.tags = tags
        self.words = words
        self.media = media
        self.cards = cards
        self.links = links
        self.facets = facets
    }
}
