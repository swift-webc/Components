import Constructors
import CSS
import Foundation
import HTML
import Provenance

// Who made a page, as a line under its title with the stages in a card
// behind the question mark, and the page that explains those labels. The
// words all come from `Authorship`.

public extension Authorship {
    /// The feed's filter: `person` (no model on record), `assisted` (a
    /// person's, a model in some part of it), `agent` (a model's own).
    var facet: String {
        guard person != nil else { return usesAI == true ? "agent" : "person" }
        return usesAI == true ? "assisted" : "person"
    }
}

public extension DocsCompendium {
    /// The line under a record's title; nil where nothing is on record.
    func byline(
        of record: Record,
        _ presentation: Presentation = .init()
    ) -> (any HTMLNode)? {
        record.authorship.map { byline($0, presentation) }
    }

    /// Who made it, with each name that has a page linked to it, and the
    /// three stages in a card. Whose work it renders is said in the open.
    func byline(
        _ authorship: Authorship,
        _ presentation: Presentation = .init()
    ) -> any HTMLNode {
        let copy = presentation.copy
        let language = copy.language
        let person = authorship.person.flatMap { page(of: $0) }
        let notes = [authorship.unknown(language), authorship.note].compactMap { $0 }

        return HTML.div(["class": "wc-docs-byline"]) {
            if let portrait = person?.portrait {
                HTML.img(src: portrait, alt: "", ["class": "wc-docs-byline__portrait", "width": "32", "height": "32"])
            }
            HTML.span(["class": "wc-docs-byline__who"]) {
                named(authorship.line(language), in: authorship)
            }
            HoverFacts(
                id: "authorship-card",
                label: [
                    HTML.span(["aria-hidden": "true"]) { HTML.text("?") },
                    HTML.span(["class": "wc-docs-byline__ask"]) { HTML.text(copy.howMade) },
                ],
                title: copy.howMade,
                facts: authorship.rows(language).map { .init($0.label, $0.value) },
                note: notes.isEmpty ? nil : notes.joined(separator: " "),
                link: presentation.authorshipHref.map { .init(copy.whatThisMeans, href: "\($0)#\(authorship.kind.id)") }
            ).node()
            if let rendering = authorship.rendering(language) {
                HTML.p(["class": "wc-docs-byline__rendering"]) {
                    named(rendering, in: authorship, once: true)
                }
            }
        }
    }

    /// The page with a person's name as its title, when there is one.
    private func page(
        of person: ProvenancePerson
    ) -> Record? {
        records.first { $0.title == person.rawValue }
    }

    /// `text` with the names of those in `authorship` linked to their
    /// pages; `once` links only the first mention. Inline, so that no
    /// space gets between a link and the comma after it.
    private func named(
        _ text: String,
        in authorship: Authorship,
        once: Bool = false
    ) -> any HTMLNode {
        var people = (authorship.idea?.people ?? []) + (authorship.text?.people ?? [])
        for check in authorship.checks ?? [] {
            if case .person(let person) = check.by { people.append(person) }
        }
        if let renders = authorship.renders { people.append(renders.of) }
        let pages = people.compactMap { page(of: $0) }

        var nodes: HTMLFragment = []
        var rest = Substring(text)
        while let next = pages
            .compactMap({ page in rest.range(of: page.title).map { (range: $0, page: page) } })
            .min(by: { $0.range.lowerBound < $1.range.lowerBound })
        {
            nodes.append(HTML.text(String(rest[..<next.range.lowerBound])))
            nodes.append(HTML.a(next.page.page.href) { HTML.text(next.page.title) })
            rest = rest[next.range.upperBound...]
            if once { break }
        }
        nodes.append(HTML.text(String(rest)))
        return HTML.inline { for node in nodes { node } }
    }

    /// A part of the explainer page a site writes itself: what it does and
    /// doesn't use AI for, who answers for the text, where to report a
    /// mistake.
    struct Policy: Sendable {
        public let id: String
        public let title: String
        public let body: @Sendable () -> HTMLFragment

        public init(
            id: String,
            title: String,
            body: @escaping @Sendable () -> HTMLFragment
        ) {
            self.id = id
            self.title = title
            self.body = body
        }
    }

    /// What the labels mean: the site's own policy, then every stage, kind,
    /// sort of help and check with its explanation, and under each kind the
    /// pages it is true of. `expected` are the pages that ought to say who
    /// made them: those that don't count as not recorded. A `<main
    /// id="content">` for the docs app's shell.
    func authorshipPage(
        title: String,
        lead: String,
        policy: [Policy] = [],
        expected: (Record) -> Bool = { _ in false },
        _ presentation: Presentation = .init()
    ) -> ReusableComponentNodes {
        let copy = presentation.copy
        let signed = records.compactMap { record in record.authorship.map { (page: record.page, authorship: $0) } }
            + articles.map { (page: $0.page, authorship: $0.authorship) }
        let silent = records.filter { $0.authorship == nil && expected($0) }.map(\.page)
        let pages = Dictionary(grouping: signed, by: \.authorship.kind).mapValues { $0.map(\.page) }
            .merging([.unrecorded: silent]) { $0 + $1 }
        let unknown = signed.filter { $0.authorship.usesAI == nil }.count + silent.count

        return .body(
            [
                HTML.main(["id": "content", "class": "wc-docs-latest wc-docs-authorship"]) {
                    HTML.h1 { HTML.text(title) }
                    HTML.p(["class": "wc-docs-latest__lead"]) { HTML.text(lead) }
                    for part in policy {
                        HTML.section {
                            HTML.h2(["id": part.id]) { HTML.text(part.title) }
                            for node in part.body() { node }
                        }
                    }
                    for section in Authorship.glossary(copy.language) {
                        HTML.section {
                            HTML.h2(["id": section.id]) { HTML.text(section.title) }
                            HTML.p { HTML.text(section.lead) }
                            if section.id == "stages", unknown > 0 {
                                HTML.p { HTML.text(unknown == 1 ? copy.unknownHelpOne : copy.filled(copy.unknownHelp, ["n": "\(unknown)"])) }
                            }
                            HTML.dl {
                                for term in section.terms {
                                    HTML.dt(["id": term.id]) { HTML.text(term.title(copy.language)) }
                                    HTML.dd {
                                        HTML.text(term.explanation(copy.language))
                                        if let kind = term as? Authorship.Kind {
                                            Self.listed(pages[kind] ?? [], copy)
                                        }
                                    }
                                }
                            }
                        }
                    }
                },
            ],
            stylesheets: [Self.stylesheet()]
        )
    }

    private static func listed(
        _ pages: [Site.Page],
        _ copy: Copy
    ) -> any HTMLNode {
        HTML.p {
            switch pages.count {
            case 0: HTML.text(copy.noPagesOfKind)
            case 1: HTML.text(copy.onePageOfKind)
            default: HTML.text(copy.filled(copy.pagesOfKind, ["n": "\(pages.count)"]))
            }
            HTML.inline {
                for (index, page) in pages.enumerated() {
                    HTML.a(page.href) { HTML.text(page.title) }
                    HTML.text(index == pages.count - 1 ? "." : ", ")
                }
            }
        }
    }
}
