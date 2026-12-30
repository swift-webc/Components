import Primitives

public enum DocsNavMode: Sendable {
    case hidden
    case item
    case group
}

public enum DocsHeaderMode: Sendable {
    case hidden
    case visible

    public var isVisible: Bool {
        switch self {
        case .hidden:
            return false

        case .visible:
            return true
        }
    }
}

public struct DocsArticle: Sendable {
    public let meta: DocsArticleMeta
    public let authors: [ArticleAuthorSection.Author]
    public let sections: [DocsArticleSection]

    public init(
        meta: DocsArticleMeta = .init(),
        authors: [ArticleAuthorSection.Author] = [],
        sections: [DocsArticleSection]
    ) {
        self.meta = meta
        self.authors = authors
        self.sections = sections
    }
}

public struct DocsArticleSection: Sendable {
    public let identifier: String
    public let title: String
    public let summary: String?
    public let nav: DocsNavMode
    public let parts: [DocsArticlePart]
    /// Where it is written.
    public let source: DocsSource

    public init(
        identifier: String,
        title: String,
        summary: String? = nil,
        nav: DocsNavMode = .group,
        parts: [DocsArticlePart],
        fileID: String = #fileID,
        line: Int = #line
    ) {
        self.source = DocsSource(file: fileID, line: line)
        self.identifier = identifier
        self.title = title
        self.summary = summary
        self.nav = nav
        self.parts = parts
    }
}

public struct DocsArticlePart: Sendable {
    public let identifier: String
    public let title: String
    public let summary: String
    public let href: String
    public let header: DocsHeaderMode
    public let body: DocsArticleBody
    public let visibility: Set<BuildEnvironment>
    /// Where it is written.
    public let source: DocsSource

    public init(
        identifier: String,
        title: String,
        summary: String = "",
        href: String? = nil,
        header: DocsHeaderMode = .visible,
        body: DocsArticleBody,
        visibility: Set<BuildEnvironment> = DocsVisibility.live,
        fileID: String = #fileID,
        line: Int = #line
    ) {
        self.source = DocsSource(file: fileID, line: line)
        self.identifier = identifier
        self.title = title
        self.summary = summary
        self.href = href ?? "#\(identifier)"
        self.header = header
        self.body = body
        self.visibility = visibility
    }
}
