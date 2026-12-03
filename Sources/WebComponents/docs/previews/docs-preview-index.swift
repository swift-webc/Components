import Constructors
import CSS
import HTML

/// A light index of a docs site for another site's page: a heading, each
/// project and its categories as a nested list of plain links (absolute on
/// `destinationOrigin`) with their one-line descriptions, and a link to
/// the docs. No hidden panels and no script, unlike `DocsPreviewTree`.
public struct DocsPreviewIndex:
    ReusableComponent,
    Sendable
{
    public static let block = "wc-docs-preview-index"

    public struct Labels:
        Sendable
    {
        public let heading: String
        public let openDocs: String

        public init(
            heading: String,
            openDocs: String
        ) {
            self.heading = heading
            self.openDocs = openDocs
        }

        public static let english = Self(
            heading: "Knowledge base",
            openDocs: "Open the knowledge base"
        )

        public static let dutch = Self(
            heading: "Kennisbank",
            openDocs: "Open de kennisbank"
        )
    }

    public let id: String
    public let site: DocsSite
    /// The docs site's origin (`https://docs.example.org`); relative hrefs
    /// stay relative without it.
    public let destinationOrigin: String?
    public let labels: Labels
    /// Under the heading.
    public let lead: String?
    /// The heading's level (2 by default); the projects take the next one.
    public let headingLevel: Int
    /// Replaces the default link to the docs home (`labels.openDocs`).
    public let action: HTMLFragment?
    public let openLinksInNewTab: Bool
    public let includeStyles: Bool

    public init(
        id: String = "docs-preview-index",
        site: DocsSite,
        destinationOrigin: String? = nil,
        labels: Labels = .english,
        lead: String? = nil,
        headingLevel: Int = 2,
        action: HTMLFragment? = nil,
        showsHeading: Bool = true,
        openLinksInNewTab: Bool = false,
        includeStyles: Bool = true
    ) {
        self.id = id
        self.site = site
        self.destinationOrigin = destinationOrigin
        self.labels = labels
        self.lead = lead
        self.headingLevel = min(max(headingLevel, 1), 5)
        self.action = action
        self.showsHeading = showsHeading
        self.openLinksInNewTab = openLinksInNewTab
        self.includeStyles = includeStyles
    }

    /// Whether the index writes its own heading; off when it sits in a
    /// section that has one (then the section names it).
    public let showsHeading: Bool

    public var nodes: ReusableComponentNodes {
        guard !site.projects.isEmpty else {
            return .init()
        }

        return .body(
            [element],
            stylesheets: includeStyles ? [Self.stylesheet()] : []
        )
    }

    public var element: any HTMLNode {
        let block = Self.block
        let titleID = "\(id)-title"

        let attributes: HTMLAttribute = showsHeading
            ? ["id": id, "class": block, "aria-labelledby": titleID]
            : ["id": id, "class": block]

        return HTML.el(showsHeading ? .section : .div, attributes) {
            if showsHeading {
                HTML.el(.heading(headingLevel), ["id": titleID, "class": "\(block)__title"]) {
                    HTML.text(labels.heading)
                }
            }

            if let lead, !lead.isEmpty {
                HTML.p(["class": "\(block)__lead"]) {
                    HTML.text(lead)
                }
            }

            HTML.ul(["class": "\(block)__projects"]) {
                for project in site.projects {
                    projectNode(project)
                }
            }

            // an empty action leaves the link to the surrounding section
            if action?.isEmpty != true {
                HTML.p(["class": "\(block)__action"]) {
                    if let action {
                        action
                    } else {
                        HTML.a(destinationHref(site.homeHref), link("\(block)__open")) {
                            HTML.text(labels.openDocs)
                        }
                    }
                }
            }
        }
    }

    private func projectNode(
        _ project: DocsProject
    ) -> any HTMLNode {
        let block = Self.block

        return HTML.li(["class": "\(block)__project"]) {
            HTML.el(.heading(headingLevel + 1), ["class": "\(block)__project-title"]) {
                HTML.a(destinationHref(project.href), link("\(block)__project-link")) {
                    HTML.text(project.label)
                }
            }

            if !project.description.isEmpty {
                HTML.p(["class": "\(block)__summary"]) {
                    HTML.text(project.description)
                }
            }

            if !project.knowledgeBase.categories.isEmpty {
                HTML.ul(["class": "\(block)__categories"]) {
                    for category in project.knowledgeBase.categories {
                        HTML.li(["class": "\(block)__category"]) {
                            HTML.a(destinationHref(category.href), link("\(block)__category-link")) {
                                HTML.text(category.label)
                            }

                            if !category.description.isEmpty {
                                HTML.span(["class": "\(block)__summary"]) {
                                    HTML.text(category.description)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func link(
        _ className: String
    ) -> HTMLAttribute {
        var attributes: HTMLAttribute = ["class": className]
        if openLinksInNewTab {
            attributes.merge(["target": "_blank", "rel": "noopener noreferrer"])
        }
        return attributes
    }

    /// `href` on `destinationOrigin`, unless it is already absolute.
    func destinationHref(
        _ href: String
    ) -> String {
        guard !href.hasPrefix("http://"),
              !href.hasPrefix("https://"),
              !href.hasPrefix("//"),
              let destinationOrigin,
              !destinationOrigin.isEmpty
        else {
            return href
        }

        let origin = destinationOrigin.hasSuffix("/") ? String(destinationOrigin.dropLast()) : destinationOrigin
        return origin + (href.hasPrefix("/") ? href : "/" + href)
    }

    public static func stylesheet() -> CSSStyleSheet {
        func token(_ key: CSSTheme.Key) -> String {
            CSSTheme.value(key).description
        }

        func rule(
            _ selector: String,
            _ declarations: [(String, String)]
        ) -> CSSRule {
            CSS.rule(selector, declarations.map { CSS.decl($0.0, .raw($0.1)) })
        }

        return CSSStyleSheet(
            rules: [
                rule(".\(block)", [
                    ("color", token(.color(.text))),
                ]),
                rule(".\(block)__title", [
                    ("margin", "0 0 \(token(.space(.s)))"),
                ]),
                rule(".\(block)__lead", [
                    ("margin", "0 0 \(token(.space(.l)))"),
                    ("color", token(.color(.text_muted))),
                ]),
                rule(".\(block)__projects, .\(block)__categories", [
                    ("list-style", "none"),
                    ("margin", "0"),
                    ("padding", "0"),
                ]),
                rule(".\(block)__projects", [
                    ("display", "grid"),
                    ("grid-template-columns", "repeat(auto-fit, minmax(min(100%, 18rem), 1fr))"),
                    ("gap", token(.space(.l))),
                ]),
                rule(".\(block)__project-title", [
                    ("margin", "0 0 \(token(.space(.xs)))"),
                    ("font-size", token(.size(.l))),
                ]),
                rule(".\(block)__project-link, .\(block)__category-link, .\(block)__open", [
                    ("color", token(.color(.link))),
                ]),
                rule(".\(block)__project > .\(block)__summary", [
                    ("margin", "0 0 \(token(.space(.s)))"),
                    ("color", token(.color(.text_muted))),
                ]),
                rule(".\(block)__category", [
                    ("margin", "\(token(.space(.xs))) 0"),
                ]),
                rule(".\(block)__category .\(block)__summary", [
                    ("display", "block"),
                    ("font-size", token(.size(.s))),
                    ("color", token(.color(.text_muted))),
                ]),
                rule(".\(block)__action", [
                    ("margin", "\(token(.space(.l))) 0 0"),
                    ("font-weight", "600"),
                ]),
            ]
        )
    }
}
