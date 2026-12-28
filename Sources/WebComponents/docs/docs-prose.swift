import Constructors
import HTML

/// The small vocabulary chapter bodies are written in, so the same markup
/// gets the same look on every docs site (`DocsScrollDocument` styles the
/// plain elements; `DocsCompendium.stylesheet()` the classed ones).
public enum DocsProse {
    public static func text(
        _ text: String
    ) -> any HTMLNode {
        HTML.p { HTML.text(text) }
    }

    public static func list(
        _ items: [String]
    ) -> any HTMLNode {
        HTML.ul {
            for item in items {
                HTML.li { HTML.text(item) }
            }
        }
    }

    public static func numbered(
        _ items: [String]
    ) -> any HTMLNode {
        HTML.ol {
            for item in items {
                HTML.li { HTML.text(item) }
            }
        }
    }

    public static func link(
        _ page: Site.Page,
        _ label: String? = nil
    ) -> any HTMLNode {
        HTML.a(page.href) { HTML.text(label ?? page.title) }
    }

    /// A passage in a source's own wording, with where it is from.
    public static func quote(
        _ passage: String,
        from label: String,
        href: String,
        external: Bool = false
    ) -> any HTMLNode {
        HTML.blockquote(["class": "wc-docs-quote"]) {
            HTML.p { HTML.text("“\(passage)”") }
            HTML.el(.footer, ["class": "wc-docs-quote__source"]) {
                HTML.a(href, external ? ["rel": "noopener noreferrer"] : [:]) { HTML.text(label) }
            }
        }
    }

    /// A claim with how it stands (`Primary`, `Secondary`, `Inferred`).
    public static func claim(
        _ standing: String,
        _ text: String
    ) -> any HTMLNode {
        HTML.li(["class": "wc-docs-claim"]) {
            HTML.span(["class": "wc-docs-tag wc-docs-tag--\(standing.lowercased())"]) { HTML.text(standing) }
            HTML.text(" " + text)
        }
    }

    public static func claims(
        @HTMLBuilder _ items: () -> [any HTMLNode]
    ) -> any HTMLNode {
        let items = items()
        return HTML.ul(["class": "wc-docs-claims"]) { items }
    }

    /// Pages as a list: the title is the link, the page's own summary
    /// under it. `absolute` for pages on another of our sites.
    public static func pages(
        _ pages: [Site.Page],
        absolute: Bool = false
    ) -> any HTMLNode {
        HTML.ul(["class": "wc-docs-links"]) {
            for page in pages {
                HTML.li {
                    HTML.a(absolute ? "https://\(page.host)\(page.href)" : page.href, ["class": "wc-docs-links__title"]) {
                        HTML.text(page.title)
                    }
                    if let summary = page.summary {
                        HTML.span(["class": "wc-docs-links__summary"]) { HTML.text(summary) }
                    }
                }
            }
        }
    }

    public static func table(
        head: [String],
        rows: [[String]]
    ) -> any HTMLNode {
        HTML.div(["class": "wc-docs-table"]) {
            HTML.table {
                HTML.thead {
                    HTML.tr {
                        for cell in head {
                            HTML.th { HTML.text(cell) }
                        }
                    }
                }
                HTML.tbody {
                    for row in rows {
                        HTML.tr {
                            for cell in row {
                                HTML.td { HTML.text(cell) }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - with links and emphasis

    // The same elements for text that carries inline markup (`<b>`,
    // `<code>`, `<a>`). The text is trusted HTML written by the site's
    // authors, never input from elsewhere.

    public static func text(
        html: String
    ) -> any HTMLNode {
        HTML.p { HTML.raw(html) }
    }

    public static func list(
        html items: [String]
    ) -> any HTMLNode {
        HTML.ul {
            for item in items {
                HTML.li { HTML.raw(item) }
            }
        }
    }

    public static func numbered(
        html items: [String]
    ) -> any HTMLNode {
        HTML.ol {
            for item in items {
                HTML.li { HTML.raw(item) }
            }
        }
    }

    /// Cells and caption as markup; the head stays plain text.
    public static func table(
        head: [String],
        html rows: [[String]],
        caption: String? = nil
    ) -> any HTMLNode {
        HTML.div(["class": "wc-docs-table"]) {
            HTML.table {
                if let caption {
                    HTML.el(.caption, ["class": "wc-docs-table__caption"]) { HTML.raw(caption) }
                }
                HTML.thead {
                    HTML.tr {
                        for cell in head {
                            HTML.th { HTML.text(cell) }
                        }
                    }
                }
                HTML.tbody {
                    for row in rows {
                        HTML.tr {
                            for cell in row {
                                HTML.td { HTML.raw(cell) }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - with citations

    // The same again for text that cites: the markup as above, and each
    // citation a node, with its card and its place in the references.

    public static func text(
        cited text: CitedHTML
    ) -> any HTMLNode {
        HTML.p { text.inline }
    }

    public static func list(
        cited items: [CitedHTML]
    ) -> any HTMLNode {
        HTML.ul {
            for item in items {
                HTML.li { item.inline }
            }
        }
    }

    public static func numbered(
        cited items: [CitedHTML]
    ) -> any HTMLNode {
        HTML.ol {
            for item in items {
                HTML.li { item.inline }
            }
        }
    }

    public static func table(
        head: [String],
        cited rows: [[CitedHTML]],
        caption: CitedHTML? = nil
    ) -> any HTMLNode {
        HTML.div(["class": "wc-docs-table"]) {
            HTML.table {
                if let caption {
                    HTML.el(.caption, ["class": "wc-docs-table__caption"]) { caption.inline }
                }
                HTML.thead {
                    HTML.tr {
                        for cell in head {
                            HTML.th { HTML.text(cell) }
                        }
                    }
                }
                HTML.tbody {
                    for row in rows {
                        HTML.tr {
                            for cell in row {
                                HTML.td { cell.inline }
                            }
                        }
                    }
                }
            }
        }
    }

    /// The point of a page, set apart from its running text.
    public static func callout(
        _ label: String,
        html: String
    ) -> any HTMLNode {
        HTML.el(.aside, ["class": "wc-docs-callout"]) {
            HTML.p(["class": "wc-docs-callout__label"]) { HTML.text(label) }
            HTML.p { HTML.raw(html) }
        }
    }

    /// A drawing (inline SVG) with its caption; wide ones scroll.
    public static func figure(
        svg: String,
        caption: String? = nil
    ) -> any HTMLNode {
        HTML.el(.figure, ["class": "wc-docs-figure"]) {
            HTML.div(["class": "wc-docs-figure__view"]) { HTML.raw(svg) }
            if let caption {
                HTML.el(.figcaption) { HTML.raw(caption) }
            }
        }
    }

    /// What a page rests on, numbered; one without an address is a file or
    /// a paper source.
    public static func sources(
        _ sources: [(label: String, url: String?)]
    ) -> any HTMLNode {
        HTML.ol(["class": "wc-docs-sources"]) {
            for source in sources {
                HTML.li {
                    if let url = source.url {
                        HTML.a(url) { HTML.text(source.label) }
                    } else {
                        HTML.text(source.label)
                    }
                }
            }
        }
    }
}
