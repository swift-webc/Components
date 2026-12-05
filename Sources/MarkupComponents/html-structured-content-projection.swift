import Constructors
import DSL

public extension HTMLStructuredContent {
    /// Whether a page gets a Markdown projection (`{route}.md`, a section of
    /// llms-full): the same pages llms.txt and the sitemap list, when there
    /// is content to read.
    enum Projection:
        Sendable,
        Hashable,
        CustomStringConvertible
    {
        case project
        /// No declared page: error pages, generated pages.
        case undeclared
        /// `listing: .unlisted`: noindex, out of llms.txt.
        case unlisted
        /// Nothing but headings: a form or a tool.
        case noContent

        public var description: String {
            switch self {
            case .project: "projected"
            case .undeclared: "no .md: not a declared page"
            case .unlisted: "no .md: unlisted"
            case .noContent: "no .md: no content beyond headings"
            }
        }
    }

    /// `page` is the declared page of the document, from
    /// `Site.Declaring.pages(in:)` so pages the build's audience excludes
    /// never project; nil when the document has none.
    static func projection(
        page: Site.Page?,
        content: StructuredContent
    ) -> Projection {
        guard let page else { return .undeclared }
        guard page.listing == .listed else { return .unlisted }
        return hasContent(content) ? .project : .noContent
    }

    /// Whether `content` holds anything to read besides headings.
    static func hasContent(
        _ content: StructuredContent
    ) -> Bool {
        switch content {
        case .collection(let items):
            return items.contains(where: hasContent)
        case .heading, .rule:
            return false
        case .group(_, _, let inner), .native(_, _, let inner):
            return hasContent(inner)
        case .listing:
            return false
        case .paragraph(let inlines):
            return !inlines.isEmpty
        default:
            return true
        }
    }
}
