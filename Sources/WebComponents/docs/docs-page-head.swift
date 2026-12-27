import Constructors
import Foundation
import HTML

/// A docs page's head, generated from what the page declares: the title
/// (the headline, or "label · section"; the build adds the site name), the
/// description (the summary), `og:type` article for chapters and articles,
/// and JSON-LD (`Article`, the type Google reads, not its subtype
/// `TechArticle`; and the `BreadcrumbList`). The
/// subtitle is never in the title. `problems(_:)` checks a whole site's
/// heads: unique titles of 30–60 characters, descriptions of 70–160.
public struct DocsPageHead: Sendable {
    public enum Kind: Sendable {
        /// A knowledge-base chapter.
        case chapter
        /// A written article.
        case article
        /// Hubs, tools, indexes.
        case page
    }

    public struct Crumb: Sendable, Equatable {
        public var label: String
        public var href: String

        public init(
            _ label: String,
            href: String
        ) {
            self.label = label
            self.href = href
        }
    }

    /// The person who wrote a page, for the author markup.
    public struct Author: Sendable, Equatable {
        public var name: String
        /// The page that says who they are.
        public var url: String?
        public var role: String?
        /// Their profiles elsewhere.
        public var profiles: [String]

        public init(
            _ name: String,
            url: String? = nil,
            role: String? = nil,
            profiles: [String] = []
        ) {
            self.name = name
            self.url = url
            self.role = role
            self.profiles = profiles
        }

        var structured: [String: Any] {
            var out: [String: Any] = ["@type": "Person", "name": name]
            if let url { out["url"] = url }
            if let role { out["jobTitle"] = role }
            if !profiles.isEmpty { out["sameAs"] = profiles }
            return out
        }
    }

    public var href: String
    public var label: String
    public var section: String?
    public var headline: String?
    public var summary: String?
    public var kind: Kind
    /// From the home page to this one.
    public var crumbs: [Crumb]
    /// `https://docs.example.com`, for absolute URLs in the JSON-LD.
    public var origin: String
    public var siteName: String
    public var language: String
    public var version: String?
    public var publisher: String?
    /// The page that says who the publisher is, for the author markup.
    public var publisherURL: String?
    /// Nil where it isn't recorded: the publisher then stands as author.
    public var author: Author?
    /// ISO dates from the page's history (`DocsRevision.history`): its
    /// first and its latest revision.
    public var published: String?
    public var modified: String?

    public init(
        href: String,
        label: String,
        section: String? = nil,
        headline: String? = nil,
        summary: String? = nil,
        kind: Kind = .page,
        crumbs: [Crumb] = [],
        origin: String,
        siteName: String,
        language: String,
        version: String? = nil,
        publisher: String? = nil,
        publisherURL: String? = nil,
        author: Author? = nil,
        published: String? = nil,
        modified: String? = nil
    ) {
        self.author = author
        self.published = published
        self.modified = modified
        self.href = href
        self.label = label
        self.section = section
        self.headline = headline
        self.summary = summary
        self.kind = kind
        self.crumbs = crumbs
        self.origin = origin
        self.siteName = siteName
        self.language = language
        self.version = version
        self.publisher = publisher
        self.publisherURL = publisherURL
    }

    /// The headline, or "label · section".
    public var title: String {
        if let headline { return headline }
        guard let section, section != label else { return label }
        return label + " · " + section
    }

    /// For the build's head: title, description and the JSON-LD.
    public var documentHead: DocumentHead {
        DocumentHead(
            title: title,
            description: summary,
            structuredData: structuredData
        )
    }

    /// What the page writes itself: `og:type` article for chapters and
    /// articles (the build keeps it over its `website`).
    public var head: HTMLFragment {
        switch kind {
        case .chapter, .article:
            return [HTML.meta(["property": "og:type", "content": "article"])]
        case .page:
            return []
        }
    }

    public var structuredData: [String] {
        var documents: [[String: Any]] = []
        let url = origin + href

        switch kind {
        case .chapter, .article:
            var article: [String: Any] = [
                "@context": "https://schema.org",
                "@type": "Article",
                "headline": title,
                "inLanguage": language,
                "url": url,
                "mainEntityOfPage": url,
                "isPartOf": ["@type": "WebSite", "name": siteName, "url": origin + "/"],
            ]
            if headline != nil { article["alternativeHeadline"] = label }
            if let summary { article["description"] = summary }
            if let version { article["version"] = version }
            if let published { article["datePublished"] = published }
            if let modified { article["dateModified"] = modified }
            if let publisher {
                var organization = ["@type": "Organization", "name": publisher]
                if let publisherURL { organization["url"] = publisherURL }
                article["publisher"] = organization
                article["author"] = organization
            }
            if let author { article["author"] = author.structured }
            documents.append(article)
        case .page:
            break
        }

        if crumbs.count > 1 {
            documents.append([
                "@context": "https://schema.org",
                "@type": "BreadcrumbList",
                "itemListElement": crumbs.enumerated().map { index, crumb in
                    ["@type": "ListItem", "position": index + 1, "name": crumb.label, "item": origin + crumb.href] as [String: Any]
                },
            ])
        }

        return documents.compactMap { document in
            guard let data = try? JSONSerialization.data(withJSONObject: document, options: [.sortedKeys, .withoutEscapingSlashes]) else { return nil }
            return String(decoding: data, as: UTF8.self)
        }
    }

    /// What a site's heads get wrong: duplicate titles, titles outside
    /// 30–60 characters, descriptions outside 70–160 (`descriptions: false`
    /// leaves those out).
    public static func problems(
        _ heads: [DocsPageHead],
        descriptions: Bool = true
    ) -> [String] {
        var problems: [String] = []
        var seen: [String: String] = [:]

        for head in heads {
            let title = head.title
            if let other = seen[title] {
                problems.append("\(head.href): title \"\(title)\" also on \(other)")
            }
            seen[title] = head.href
            if !(30...60).contains(title.count) {
                problems.append("\(head.href): title \"\(title)\" is \(title.count) characters (30–60)")
            }
            if descriptions {
                let count = head.summary?.count ?? 0
                if !(70...160).contains(count) {
                    problems.append("\(head.href): description is \(count) characters (70–160)")
                }
            }
        }

        return problems
    }
}
