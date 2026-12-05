import Constructors
import DSL
import HTML

public extension Site.MarkdownProjection {
    /// Pages still authored in the HTML DSL, lifted (D8, the bridge): the
    /// page's `<main>`, with links to declared pages typed through
    /// `directory` and the paths the tree serves.
    static func lifted(
        _ directory: Site.Directory
    ) -> Self {
        .init(directory: directory) { document, page, tree in
            HTMLStructuredContent.lift(
                document,
                links: .init(directory: directory, host: page.host, tree: tree)
            ).content
        }
    }
}
