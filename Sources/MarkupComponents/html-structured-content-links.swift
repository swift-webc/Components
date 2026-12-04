import Constructors
import DSL
import Foundation

public extension HTMLStructuredContent {
    /// What a lifted page's URLs point at. A URL to a declared page (in this
    /// site, root-relative, or in a sibling site, absolute on its canonical
    /// base) becomes a typed page link, so the writer's resolver spells it
    /// for its output (root-relative for a page's `.md`, absolute for
    /// llms-full). A same-site URL the site doesn't serve is reported.
    struct Links:
        Sendable
    {
        public let directory: Site.Directory
        public let host: String
        /// Root-relative paths the site serves (`/assets/x.png`,
        /// `/guide/`), pages not declared in the directory included.
        public let served: Set<String>

        public init(
            directory: Site.Directory,
            host: String,
            served: Set<String>
        ) {
            self.directory = directory
            self.host = host
            self.served = served
        }

        /// Everything `tree` plans, a directory page also at its `/` form.
        public init(
            directory: Site.Directory,
            host: String,
            tree: ArtifactTree
        ) {
            var served: Set<String> = []
            for entry in tree.entries {
                let path = "/" + entry.path.rendered(asRootPath: false)
                served.insert(path)
                if path.hasSuffix("/index.html") {
                    served.insert(String(path.dropLast("index.html".count)))
                }
            }
            self.init(directory: directory, host: host, served: served)
        }

        public enum Resolution:
            Sendable,
            Hashable
        {
            case resolved(StructuredContent.LinkTarget)
            /// A same-site URL the site doesn't serve; kept as written.
            case unresolved(StructuredContent.LinkTarget)

            public var target: StructuredContent.LinkTarget {
                switch self {
                case .resolved(let target), .unresolved(let target): target
                }
            }
        }

        public func link(
            _ href: String
        ) -> Resolution {
            if href.hasPrefix("#") {
                return .resolved(.anchor(.init(rawValue: String(href.dropFirst()))))
            }
            guard let (site, path, fragment) = locate(href) else {
                return .resolved(.external(href))
            }
            if let page = page(site: site, path: path) {
                return .resolved(.page(page.pageKey, anchor: fragment.flatMap { $0.isEmpty ? nil : .init(rawValue: $0) }))
            }
            return site != host || served.contains(path) ? .resolved(.external(href)) : .unresolved(.external(href))
        }

        /// Whether a same-site image source is served; other sources pass.
        public func serves(
            image src: String
        ) -> Bool {
            guard let (site, path, _) = locate(src), site == host else {
                return true
            }
            return served.contains(path)
        }

        /// The declared site and path a URL names, nil for other hosts,
        /// schemes (`mailto:`, `tel:`) and relative references.
        private func locate(
            _ href: String
        ) -> (site: String, path: String, fragment: String?)? {
            let (head, fragment) = Self.split(href, at: "#")
            let (target, _) = Self.split(head, at: "?")

            if target.hasPrefix("/") && !target.hasPrefix("//") {
                return (host, target, fragment)
            }

            guard let url = URL(string: target.hasPrefix("//") ? "https:" + target : target),
                  url.scheme == "https" || url.scheme == "http",
                  let urlHost = url.host?.lowercased(),
                  let entry = directory.entries.values.first(where: { $0.canonicalBase.host?.lowercased() == urlHost })
            else {
                return nil
            }
            return (entry.host, url.path.isEmpty ? "/" : url.path, fragment)
        }

        private func page(
            site: String,
            path: String
        ) -> Site.Page? {
            guard let pages = directory.entries[site]?.pages else { return nil }
            let normalized = path.hasSuffix("/index.html") ? String(path.dropLast("index.html".count)) : path
            return pages.first { $0.href == normalized }
                ?? pages.first { $0.href == normalized + "/" }
        }

        private static func split(
            _ text: String,
            at separator: Character
        ) -> (String, String?) {
            guard let index = text.firstIndex(of: separator) else { return (text, nil) }
            return (String(text[..<index]), String(text[text.index(after: index)...]))
        }
    }
}
