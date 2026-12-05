import Constructors
import DSL
import Path
import Primitives

public extension HTMLStructuredContent {
    /// One document of a site's tree, lifted: what its Markdown projection
    /// is, or why it has none.
    struct PageReport:
        Sendable
    {
        /// The document's tree path: `over-ons.html`, `aanbod/index.html`.
        public let documentPath: String
        public let page: Site.Page?
        public let projection: Projection
        public let content: StructuredContent
        public let diagnostics: [Diagnostic]

        /// Next to the page, as llms.txt has it: `over-ons.html.md`,
        /// `aanbod/index.html.md`.
        public var markdownPath: String {
            documentPath + ".md"
        }
    }

    /// Every document of `tree` lifted, with typed links through
    /// `directory`, in tree order. `site` declares the pages; its pages in
    /// `environment` decide the projection.
    static func pages(
        of tree: ArtifactTree,
        site: any Site.Declaring.Type,
        directory: Site.Directory,
        in environment: BuildEnvironment
    ) -> [PageReport] {
        let declared = site.pages(in: environment)
        let byHref = Dictionary(declared.map { ($0.href, $0) }, uniquingKeysWith: { first, _ in first })
        let links = Links(directory: directory, host: site.host, tree: tree)

        return tree.entries.compactMap { entry in
            guard case .document(let document) = entry.artifact else { return nil }
            let path = entry.path.rendered(asRootPath: false)
            let href = "/" + (path.hasSuffix("index.html") ? String(path.dropLast("index.html".count)) : path)
            let page = byHref[href]
            let lifted = lift(document, links: links)
            return PageReport(
                documentPath: path,
                page: page,
                projection: projection(page: page, content: lifted.content),
                content: lifted.content,
                diagnostics: lifted.diagnostics
            )
        }
    }
}

public extension ArtifactTree {
    /// The Markdown projection (D8): `{page}.md` beside every projected
    /// page, links root-relative; and `llms-full.txt` when the site derives
    /// `llms.txt`: its title and description, then every projected page in
    /// declaration order with its absolute URL, links absolute. Before
    /// content addressing, so the `.md` files are planned like any other
    /// text. Returns what was lifted, for diagnostics.
    @discardableResult
    mutating func addMarkdownProjection(
        site: any Site.Declaring.Type,
        directory: Site.Directory,
        in environment: BuildEnvironment
    ) throws -> [HTMLStructuredContent.PageReport] {
        let reports = HTMLStructuredContent.pages(of: self, site: site, directory: directory, in: environment)
        let projected = reports.filter { $0.projection == .project }
        let local = StructuredContentMarkdown(resolver: directory.resolver(from: site.host))

        for report in projected {
            try add(
                .text(local.markdown(report.content) + "\n"),
                as: .text(StandardPath(rawPath: report.markdownPath))
            )
        }

        let llms = StandardPath(rawPath: "llms.txt")
        guard case .text(let index)? = entry(.text(llms))?.artifact, !projected.isEmpty else {
            return reports
        }

        let base = site.canonicalBase.absoluteString
        let root = base.hasSuffix("/") ? String(base.dropLast()) : base
        let absolute = StructuredContentMarkdown(resolver: directory.resolver(from: site.host), base: root)
        let order = Dictionary(site.pages.enumerated().map { ($0.element.href, $0.offset) }, uniquingKeysWith: { first, _ in first })

        // the index's title and description, without its page lists
        var head: [Substring] = []
        for line in index.split(separator: "\n", omittingEmptySubsequences: false) {
            guard head.isEmpty || line.isEmpty || line.hasPrefix(">") else { break }
            head.append(line)
        }
        while head.last?.isEmpty == true { head.removeLast() }

        let sections = projected
            .sorted { order[$0.page?.href ?? "", default: .max] < order[$1.page?.href ?? "", default: .max] }
            .map { report in
                "Source: " + root + (report.page?.href ?? "/" + report.documentPath)
                    + "\n\n" + absolute.markdown(report.content)
            }

        try add(
            .text(head.joined(separator: "\n") + "\n\n* * *\n\n" + sections.joined(separator: "\n\n* * *\n\n") + "\n"),
            as: .text(StandardPath(rawPath: "llms-full.txt"))
        )
        return reports
    }
}
