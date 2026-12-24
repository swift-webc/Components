import Constructors
import CSS
import HTML
import JS
import References

public struct DocsBibliographyBrowser: ReusableComponent {
    public static let block = "wc-docs-bibliography-browser"

    public let references: [any ReferenceProviding]
    public let sections: [ReferenceTagSection]
    public let tagLabels: [String: String]
    public let title: String
    public let titleLevel: TitleLevel
    public let lead: String?
    public let searchPlaceholder: String
    /// Lineages to mark on the cards of the works they contain.
    public let lineages: [ReferenceLineage]
    public let lineageLinkLabels: [ReferenceLinkKind: String]
    /// Page that holds the lineage figures (`#lineage-<id>`); empty for the same page.
    public let lineagePage: String
    /// Word before the lineage title on a card.
    public let lineageCaption: String
    /// Related works per card (`ReferenceSimilarity`); 0 turns the list off.
    public let relatedLimit: Int
    public let relatedCaption: String
    /// Citations inside the collection (resolved by DOI); nil turns the list off.
    public let citations: ReferenceCitationGraph?
    public let citationsCaption: String
    public let citesCaption: String
    public let citedByCaption: String
    public let includeStyles: Bool
    public let includeScript: Bool
    /// The controls' and counts' words.
    public let words: Words
    public let filter: Filter
    /// A work's own page (cynology.org's source page), shown on its card;
    /// nil, or nil for a work, shows none.
    public let sourcePage: (@Sendable (any ReferenceProviding) -> String?)?
    /// The works in this list: only these have a card to link to.
    private let listed: Set<String>

    /// The title's heading: `page` (h1) when the browser is the page's
    /// content, `section` (h2) under a page title of its own.
    public enum TitleLevel: Sendable, Hashable {
        case page
        case section
    }

    /// The words around the list, in the site's language.
    public struct Words: Sendable {
        public var search: String
        public var selectAll: String
        public var deselectAll: String
        public var reset: String
        public var matchLegend: String
        public var matchAny: String
        public var matchAll: String
        public var presets: String
        public var empty: String
        public var sources: String
        public var moreTags: String
        public var sourcePage: String

        public init(
            search: String,
            selectAll: String,
            deselectAll: String,
            reset: String,
            matchLegend: String,
            matchAny: String,
            matchAll: String,
            presets: String,
            empty: String,
            sources: String,
            moreTags: String,
            sourcePage: String
        ) {
            self.search = search
            self.selectAll = selectAll
            self.deselectAll = deselectAll
            self.reset = reset
            self.matchLegend = matchLegend
            self.matchAny = matchAny
            self.matchAll = matchAll
            self.presets = presets
            self.empty = empty
            self.sources = sources
            self.moreTags = moreTags
            self.sourcePage = sourcePage
        }

        public static let dutch = Words(
            search: "Zoeken",
            selectAll: "Selecteer alle tags",
            deselectAll: "Deselecteer alle tags",
            reset: "Reset",
            matchLegend: "Tagselectie",
            matchAny: "Minstens één tag",
            matchAll: "Alle geselecteerde tags",
            presets: "Snelle selecties",
            empty: "Geen bronnen gevonden voor deze zoekopdracht of tagselectie.",
            sources: "bronnen",
            moreTags: "Meer tags",
            sourcePage: "Bron op cynology.org"
        )

        public static let english = Words(
            search: "Search",
            selectAll: "Select all tags",
            deselectAll: "Deselect all tags",
            reset: "Reset",
            matchLegend: "Tags",
            matchAny: "Any tag",
            matchAll: "All selected tags",
            presets: "Quick selections",
            empty: "No sources match this search or these tags.",
            sources: "sources",
            moreTags: "More tags",
            sourcePage: "Source page"
        )
    }

    /// How much of the tag filter shows.
    public enum Filter: Sendable, Hashable {
        /// Every tag, select and deselect all, any or all.
        case full
        /// The `tags` most used in the list as buttons, the rest under
        /// "More tags"; picking tags narrows (all must match); reset only.
        case compact(tags: Int)
    }

    public init(
        references: [any ReferenceProviding],
        sections: [ReferenceTagSection] = [],
        tagLabels: [String: String] = [:],
        lineages: [ReferenceLineage] = [],
        lineageLinkLabels: [ReferenceLinkKind: String] = [:],
        lineagePage: String = "",
        lineageCaption: String = "Onderzoekslijn",
        relatedLimit: Int = 0,
        relatedCaption: String = "Verwant",
        citations: ReferenceCitationGraph? = nil,
        citationsCaption: String = "Citaties",
        citesCaption: String = "Citeert",
        citedByCaption: String = "Geciteerd door",
        title: String = "Bibliografie",
        titleLevel: TitleLevel = .section,
        lead: String? = nil,
        searchPlaceholder: String = "Zoek op titel, auteur, DOI, tag of bron...",
        includeStyles: Bool = true,
        includeScript: Bool = true,
        words: Words = .dutch,
        filter: Filter = .full,
        sourcePage: (@Sendable (any ReferenceProviding) -> String?)? = nil
    ) {
        self.words = words
        self.filter = filter
        self.sourcePage = sourcePage
        self.references = references
        self.sections = sections
        self.tagLabels = tagLabels
        self.lineages = lineages
        self.lineageLinkLabels = lineageLinkLabels
        self.lineagePage = lineagePage
        self.lineageCaption = lineageCaption
        self.relatedLimit = relatedLimit
        self.relatedCaption = relatedCaption
        self.citations = citations
        self.citationsCaption = citationsCaption
        self.citesCaption = citesCaption
        self.citedByCaption = citedByCaption
        self.title = title
        self.titleLevel = titleLevel
        self.listed = Set(references.map(\.public_name_or_id))
        self.lead = lead
        self.searchPlaceholder = searchPlaceholder
        self.includeStyles = includeStyles
        self.includeScript = includeScript
    }

    private var uniqueReferences: [any ReferenceProviding] {
        var seen: Set<String> = []

        return references.filter { reference in
            seen.insert(reference.public_name_or_id).inserted
        }
    }

    private func tagLabel(
        _ tag: ReferenceTag
    ) -> String {
        tagLabels[tag.id] ?? tag.label
    }

    private func tagSearchText(
        _ tag: ReferenceTag
    ) -> String {
        [
            tag.id,
            tag.label,
            tagLabel(tag)
        ]
        .joined(separator: " ")
        .lowercased()
    }

    private var allTags: [ReferenceTag] {
        var seen: Set<String> = []
        var tags: [ReferenceTag] = []

        for reference in uniqueReferences {
            for tag in reference.tags.values {
                if seen.insert(tag.id).inserted {
                    tags.append(tag)
                }
            }
        }

        return tags.sorted {
            tagLabel($0).localizedCaseInsensitiveCompare(tagLabel($1)) == .orderedAscending
        }
    }

    private var tagCounts: [String: Int] {
        var counts: [String: Int] = [:]

        for reference in uniqueReferences {
            for tag in reference.tags.values {
                counts[tag.id, default: 0] += 1
            }
        }

        return counts
    }

    public var nodes: ReusableComponentNodes {
        let items = uniqueReferences
        let tags = allTags
        let counts = tagCounts
        let memberships = lineageMemberships
        let similarity = relatedLimit > 0 ? ReferenceSimilarity(items) : nil

        guard !items.isEmpty else {
            return .init()
        }

        return .body(
            [
                HTML.section(
                    [
                        "class": Self.block,
                        "data-docs-bibliography-browser": "",
                        "data-reference-match-default": filter == .full ? "any" : "all"
                    ]
                ) {
                    header(
                        count: items.count
                    )

                    controls(
                        tags: tags,
                        counts: counts
                    )

                    if !sections.isEmpty {
                        presets()
                    }

                    HTML.ol(["class": "refs-list \(Self.block)__list"]) {
                        for pair in Array(items.enumerated()) {
                            Reference(
                                pair.element,
                                pointers: [pair.offset + 1],
                                annotations: lineageNodes(
                                    memberships[pair.element.public_name_or_id] ?? []
                                ) + relatedNodes(
                                    pair.element,
                                    similarity: similarity,
                                    excluding: linkedIDs(
                                        memberships[pair.element.public_name_or_id] ?? []
                                    )
                                ) + citationNodes(
                                    pair.element
                                ) + sourcePageNodes(
                                    pair.element
                                ),
                                label: pair.element.data.shortCitation,
                                linksBack: false
                            )
                        }
                    }

                    HTML.p(
                        [
                            "class": "\(Self.block)__empty",
                            "data-reference-empty": "",
                            "hidden": ""
                        ]
                    ) {
                        HTML.text(words.empty)
                    }
                }
            ],
            stylesheets: includeStyles ? [Self.stylesheet(), ReferenceReviewNotes.stylesheet()] : [],
            scripts: includeScript ? DocsBibliographyBrowserScript().nodes.scripts : []
        )
    }

    // MARK: - Lineages

    private struct LineageMembership {
        let lineage: ReferenceLineage
        /// Links in which this work is the later one ("toetst X").
        let outgoing: [ReferenceLink]
        /// Links in which this work is the earlier one ("Y toetst").
        let incoming: [ReferenceLink]
    }

    private var lineageMemberships: [String: [LineageMembership]] {
        var result: [String: [LineageMembership]] = [:]

        for lineage in lineages {
            for reference in lineage.references {
                let id = reference.public_name_or_id

                result[id, default: []].append(
                    LineageMembership(
                        lineage: lineage,
                        outgoing: lineage.links.filter { $0.later.public_name_or_id == id },
                        incoming: lineage.links.filter { $0.earlier.public_name_or_id == id }
                    )
                )
            }
        }

        return result
    }

    private func lineageLabel(
        _ kind: ReferenceLinkKind
    ) -> String {
        lineageLinkLabels[kind] ?? kind.label
    }

    private func lineageNodes(
        _ memberships: [LineageMembership]
    ) -> [any HTMLNode] {
        memberships.map { membership in
            var children: [any HTMLNode] = [
                HTMLElement(
                    .span,
                    attrs: ["class": "\(Self.block)__lineage-caption"],
                    children: [HTMLText(lineageCaption)]
                ),
                HTMLElement(
                    .a,
                    attrs: [
                        "class": "\(Self.block)__lineage-name",
                        "href": "\(lineagePage)#lineage-\(membership.lineage.id)",
                    ],
                    children: [HTMLText(membership.lineage.title)]
                ),
            ]

            children += membership.outgoing.map { link in
                lineageChip(
                    link,
                    text: "\(lineageLabel(link.kind)) \(link.earlier.data.shortCitation)",
                    target: link.earlier,
                    direction: "out"
                )
            }

            children += membership.incoming.map { link in
                lineageChip(
                    link,
                    text: "\(link.later.data.shortCitation) \(lineageLabel(link.kind))",
                    target: link.later,
                    direction: "in"
                )
            }

            return HTMLElement(
                .div,
                attrs: [
                    "class": "\(Self.block)__lineage",
                    "data-lineage-id": membership.lineage.id,
                ],
                children: children
            )
        }
    }

    private func lineageChip(
        _ link: ReferenceLink,
        text: String,
        target: any ReferenceProviding,
        direction: String
    ) -> any HTMLNode {
        var attrs: HTMLAttribute = [
            "class": "\(Self.block)__lineage-link \(Self.block)__lineage-link--\(link.kind.rawValue) \(Self.block)__lineage-link--\(direction) \(Self.block)__lineage-link--\(DocsReferenceLineage.basisClass(link.basis))",
        ]
        let href = location(of: target)
        if let href {
            attrs.merge(["href": href])
        }

        if let title = DocsReferenceLineage.linkTitle(link) {
            attrs.merge(["title": title])
        }

        return HTMLElement(
            href == nil ? .span : .a,
            attrs: attrs,
            children: [HTMLText(text)]
        )
    }

    /// Where a work named on a card is: its card in this list, else its own
    /// page; nil when it has neither (a citation outside this list).
    private func location(
        of work: any ReferenceProviding
    ) -> String? {
        let id = work.public_name_or_id
        return listed.contains(id) ? "#ref-\(id)" : sourcePage?(work)
    }

    // MARK: - Source page

    private func sourcePageNodes(
        _ reference: any ReferenceProviding
    ) -> [any HTMLNode] {
        guard let href = sourcePage?(reference) else {
            return []
        }
        return [
            HTMLElement(
                .p,
                attrs: ["class": "\(Self.block)__source-page"],
                children: [
                    HTMLElement(.a, attrs: ["href": href], children: [HTMLText(words.sourcePage + " →")]),
                ]
            ),
        ]
    }

    // MARK: - Citations

    private func citationNodes(
        _ reference: any ReferenceProviding
    ) -> [any HTMLNode] {
        guard let citations else {
            return []
        }

        let cites = citations.cites(reference)
        let citedBy = citations.citedBy(reference)

        guard !cites.isEmpty || !citedBy.isEmpty else {
            return []
        }

        func group(
            _ caption: String,
            _ works: [any ReferenceProviding],
            _ modifier: String
        ) -> [any HTMLNode] {
            guard !works.isEmpty else {
                return []
            }

            return [
                HTMLElement(
                    .p,
                    attrs: ["class": "\(Self.block)__citations-caption"],
                    children: [HTMLText(caption)]
                ),
                HTMLElement(
                    .ol,
                    attrs: ["class": "\(Self.block)__related-list \(Self.block)__citations-list--\(modifier)"],
                    children: works.map(workRow)
                ),
            ]
        }

        let counts = [
            cites.isEmpty ? nil : "\(citesCaption.lowercased()) \(cites.count)",
            citedBy.isEmpty ? nil : "\(citedByCaption.lowercased()) \(citedBy.count)",
        ]
        .compactMap { $0 }
        .joined(separator: " · ")

        return [
            HTMLElement(
                .details,
                attrs: ["class": "\(Self.block)__related \(Self.block)__citations"],
                children: [
                    HTMLElement(
                        .summary,
                        attrs: ["class": "\(Self.block)__related-summary"],
                        children: [HTMLText("\(citationsCaption) (\(counts))")]
                    ),
                ]
                    + group(citesCaption, cites, "cites")
                    + group(citedByCaption, citedBy, "cited-by")
            ),
        ]
    }

    private func workRow(
        _ target: any ReferenceProviding
    ) -> any HTMLNode {
        let href = location(of: target)
        var attrs: HTMLAttribute = ["class": "\(Self.block)__related-link"]
        if let href {
            attrs.merge(["href": href])
        }
        return HTMLElement(
            .li,
            attrs: ["class": "\(Self.block)__related-item"],
            children: [
                HTMLElement(
                    href == nil ? .span : .a,
                    attrs: attrs,
                    children: [
                        HTMLElement(
                            .span,
                            attrs: ["class": "\(Self.block)__related-cite"],
                            children: [HTMLText(target.data.shortCitation)]
                        ),
                        HTMLText(" "),
                        HTMLElement(
                            .span,
                            attrs: ["class": "\(Self.block)__related-title"],
                            children: [HTMLText(target.data.title)]
                        ),
                    ]
                ),
            ]
        )
    }

    // MARK: - Related

    /// Works this card already links to through a lineage; not repeated under related.
    private func linkedIDs(
        _ memberships: [LineageMembership]
    ) -> Set<String> {
        Set(
            memberships.flatMap { membership in
                membership.outgoing.map(\.earlier.public_name_or_id)
                    + membership.incoming.map(\.later.public_name_or_id)
            }
        )
    }

    private func relatedNodes(
        _ reference: any ReferenceProviding,
        similarity: ReferenceSimilarity?,
        excluding linked: Set<String>
    ) -> [any HTMLNode] {
        guard let similarity else {
            return []
        }

        let matches = similarity
            .related(
                to: reference,
                limit: relatedLimit + linked.count
            )
            .filter { !linked.contains($0.reference.public_name_or_id) }
            .prefix(relatedLimit)

        guard !matches.isEmpty else {
            return []
        }

        let tagsByID = Dictionary(
            reference.tags.values.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )

        let rows: [any HTMLNode] = matches.map { match in
            let target = match.reference
            let shared = match.sharedTagIDs
                .prefix(3)
                .compactMap { tagsByID[$0].map(tagLabel) }
                .joined(separator: " · ")

            return HTMLElement(
                .li,
                attrs: ["class": "\(Self.block)__related-item"],
                children: [
                    HTMLElement(
                        .a,
                        attrs: [
                            "class": "\(Self.block)__related-link",
                            "href": "#ref-\(target.public_name_or_id)",
                        ],
                        children: [
                            HTMLElement(
                                .span,
                                attrs: ["class": "\(Self.block)__related-cite"],
                                children: [HTMLText(target.data.shortCitation)]
                            ),
                            HTMLText(" "),
                            HTMLElement(
                                .span,
                                attrs: ["class": "\(Self.block)__related-title"],
                                children: [HTMLText(target.data.title)]
                            ),
                        ]
                    ),
                    HTMLElement(
                        .span,
                        attrs: ["class": "\(Self.block)__related-why"],
                        children: [HTMLText(shared)]
                    ),
                ]
            )
        }

        return [
            HTMLElement(
                .details,
                attrs: ["class": "\(Self.block)__related"],
                children: [
                    HTMLElement(
                        .summary,
                        attrs: ["class": "\(Self.block)__related-summary"],
                        children: [HTMLText("\(relatedCaption) (\(matches.count))")]
                    ),
                    HTMLElement(
                        .ol,
                        attrs: ["class": "\(Self.block)__related-list"],
                        children: rows
                    ),
                ]
            ),
        ]
    }

    private func header(
        count: Int
    ) -> any HTMLNode {
        HTML.div(["class": "\(Self.block)__header"]) {
            HTML.div(["class": "\(Self.block)__title-group"]) {
                HTML.el(titleLevel == .page ? .h1 : .h2, ["class": "\(Self.block)__title"]) {
                    HTML.text(title)
                }

                if let lead, !lead.isEmpty {
                    HTML.p(["class": "\(Self.block)__lead"]) {
                        HTML.text(lead)
                    }
                }
            }

            HTML.div(["class": "\(Self.block)__count"]) {
                HTML.span(["data-reference-visible-count": ""]) {
                    HTML.text("\(count)")
                }

                HTML.span(["aria-hidden": "true"]) {
                    HTML.text("/")
                }

                HTML.span(["data-reference-total-count": "\(count)"]) {
                    HTML.text("\(count)")
                }

                HTML.span {
                    HTML.text(words.sources)
                }
            }
        }
    }

    private func controls(
        tags: [ReferenceTag],
        counts: [String: Int]
    ) -> any HTMLNode {
        HTML.div(["class": "\(Self.block)__controls"]) {
            HTML.div(["class": "\(Self.block)__search-wrap"]) {
                HTML.label(
                    [
                        "class": "\(Self.block)__label",
                        "for": "bibliography-search"
                    ]
                ) {
                    HTML.text(words.search)
                }

                HTML.input(
                    [
                        "id": "bibliography-search",
                        "class": "\(Self.block)__search",
                        "type": "search",
                        "placeholder": searchPlaceholder,
                        "autocomplete": "off",
                        "data-reference-search-input": ""
                    ]
                )
            }

            if filter == .full {
                HTML.div(["class": "\(Self.block)__toolbar"]) {
                    HTML.button(
                        [
                            "type": "button",
                            "class": "\(Self.block)__button",
                            "data-reference-action": "select-all"
                        ]
                    ) {
                        HTML.text(words.selectAll)
                    }

                    HTML.button(
                        [
                            "type": "button",
                            "class": "\(Self.block)__button",
                            "data-reference-action": "deselect-all"
                        ]
                    ) {
                        HTML.text(words.deselectAll)
                    }

                    HTML.button(
                        [
                            "type": "button",
                            "class": "\(Self.block)__button",
                            "data-reference-action": "reset"
                        ]
                    ) {
                        HTML.text(words.reset)
                    }
                }

                HTML.fieldset(["class": "\(Self.block)__match"]) {
                    HTML.legend(["class": "\(Self.block)__label"]) {
                        HTML.text(words.matchLegend)
                    }

                    HTML.label(["class": "\(Self.block)__radio"]) {
                        HTML.input(
                            [
                                "type": "radio",
                                "name": "bibliography-match-mode",
                                "value": "any",
                                "checked": "",
                                "data-reference-match-mode": ""
                            ]
                        )

                        HTML.span {
                            HTML.text(words.matchAny)
                        }
                    }

                    HTML.label(["class": "\(Self.block)__radio"]) {
                        HTML.input(
                            [
                                "type": "radio",
                                "name": "bibliography-match-mode",
                                "value": "all",
                                "data-reference-match-mode": ""
                            ]
                        )

                        HTML.span {
                            HTML.text(words.matchAll)
                        }
                    }
                }
            }

            switch filter {
            case .full:
                HTML.div(["class": "\(Self.block)__tags"]) {
                    for tag in tags {
                        tagButton(
                            tag: tag,
                            count: counts[tag.id] ?? 0
                        )
                    }
                }
            case .compact(let shown):
                let ranked = tags.enumerated().sorted { (counts[$0.element.id] ?? 0, -$0.offset) > (counts[$1.element.id] ?? 0, -$1.offset) }.map(\.element)
                let first = Array(ranked.prefix(shown))
                let rest = Array(ranked.dropFirst(shown))
                HTML.div(["class": "\(Self.block)__tags"]) {
                    for tag in first {
                        tagButton(
                            tag: tag,
                            count: counts[tag.id] ?? 0
                        )
                    }
                    HTML.button(
                        [
                            "type": "button",
                            "class": "\(Self.block)__button \(Self.block)__reset",
                            "data-reference-action": "reset"
                        ]
                    ) {
                        HTML.text(words.reset)
                    }
                }
                if !rest.isEmpty {
                    HTML.details(["class": "\(Self.block)__more"]) {
                        HTML.summary(["class": "\(Self.block)__more-summary"]) {
                            HTML.text("\(words.moreTags) (\(rest.count))")
                        }
                        HTML.div(["class": "\(Self.block)__tags"]) {
                            for tag in rest {
                                tagButton(
                                    tag: tag,
                                    count: counts[tag.id] ?? 0
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    private func tagButton(
        tag: ReferenceTag,
        count: Int
    ) -> any HTMLNode {
        HTML.button(
            [
                "type": "button",
                "class": "\(Self.block)__tag",
                "aria-pressed": "false",
                "data-reference-filter-tag": tag.id,
                "data-reference-filter-search": tagSearchText(tag)
            ]
        ) {
            HTML.span(["class": "\(Self.block)__tag-label"]) {
                HTML.text(tagLabel(tag))
            }

            HTML.span(["class": "\(Self.block)__tag-count"]) {
                HTML.text("\(count)")
            }
        }
    }

    private func presets() -> any HTMLNode {
        HTML.div(["class": "\(Self.block)__presets"]) {
            HTML.div(["class": "\(Self.block)__presets-title"]) {
                HTML.text(words.presets)
            }

            HTML.div(["class": "\(Self.block)__preset-list"]) {
                for section in sections {
                    presetButton(section)
                }
            }
        }
    }

    private func presetButton(
        _ section: ReferenceTagSection
    ) -> any HTMLNode {
        HTML.button(
            [
                "type": "button",
                "class": "\(Self.block)__preset",
                "data-reference-preset-tags": section.include.values.map(\.id).joined(separator: " "),
                "data-reference-preset-match": section.match.rawValue
            ]
        ) {
            if let eyebrow = section.eyebrow, !eyebrow.isEmpty {
                HTML.span(["class": "\(Self.block)__preset-eyebrow"]) {
                    HTML.text(eyebrow)
                }
            }

            HTML.span(["class": "\(Self.block)__preset-title"]) {
                HTML.text(section.title)
            }
        }
    }

    public static func stylesheet() -> CSSStyleSheet {
        CSSStyleSheet(
            rules: [
                CSS.rule(
                    ".\(block)",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "24px"),
                    CSS.decl("margin-top", "24px")
                ),

                CSS.rule(
                    ".\(block)__header",
                    CSS.decl("display", "flex"),
                    CSS.decl("justify-content", "space-between"),
                    CSS.decl("align-items", "end"),
                    CSS.decl("gap", "18px"),
                    CSS.decl("flex-wrap", "wrap")
                ),

                CSS.rule(
                    ".\(block)__title",
                    CSS.decl("margin", "0"),
                    CSS.decl("font-size", "1.35rem"),
                    CSS.decl("letter-spacing", "-.02em")
                ),

                CSS.rule(
                    ".\(block)__lead",
                    CSS.decl("margin", "8px 0 0"),
                    CSS.decl("max-width", "760px"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))"),
                    CSS.decl("line-height", "1.55")
                ),

                CSS.rule(
                    ".\(block)__count",
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "5px"),
                    CSS.decl("min-height", "34px"),
                    CSS.decl("padding", "0 12px"),
                    CSS.decl("border", "1px solid var(--wc-color-border-subtle, var(--border-color))"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("font-family", "var(--wc-font-mono, \"DM Mono\", ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace)"),
                    CSS.decl("font-size", ".78rem"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))")
                ),

                CSS.rule(
                    ".\(block)__controls",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "14px"),
                    CSS.decl("padding", "16px"),
                    CSS.decl("border", "1px solid var(--wc-color-border-subtle, var(--border-color))"),
                    CSS.decl("border-radius", "18px"),
                    CSS.decl("background", "color-mix(in srgb, var(--wc-color-surface-raised, var(--surface-color, var(--background-color))) 94%, var(--wc-color-text, var(--text-color)) 6%)")
                ),

                CSS.rule(
                    ".\(block)__label",
                    CSS.decl("display", "block"),
                    CSS.decl("margin", "0 0 6px"),
                    CSS.decl("font-size", ".72rem"),
                    CSS.decl("font-weight", "760"),
                    CSS.decl("letter-spacing", ".06em"),
                    CSS.decl("text-transform", "uppercase"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))")
                ),

                CSS.rule(
                    ".\(block)__search",
                    CSS.decl("box-sizing", "border-box"),
                    CSS.decl("width", "100%"),
                    CSS.decl("min-height", "42px"),
                    CSS.decl("padding", "0 12px"),
                    CSS.decl("border", "1px solid var(--wc-color-border-subtle, var(--border-color))"),
                    CSS.decl("border-radius", "12px"),
                    CSS.decl("background", "var(--wc-color-surface-raised, var(--surface-color, var(--background-color)))"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                    CSS.decl("font", "inherit")
                ),

                CSS.rule(
                    ".\(block)__toolbar, .\(block)__tags, .\(block)__preset-list",
                    CSS.decl("display", "flex"),
                    CSS.decl("flex-wrap", "wrap"),
                    CSS.decl("gap", "8px")
                ),

                CSS.rule(
                    ".\(block)__button, .\(block)__tag, .\(block)__preset",
                    CSS.decl("appearance", "none"),
                    CSS.decl("border", "1px solid var(--wc-color-border-subtle, var(--border-color))"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("background", "var(--wc-color-surface-raised, var(--surface-color, var(--background-color)))"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                    CSS.decl("cursor", "pointer"),
                    CSS.decl("font", "inherit")
                ),

                CSS.rule(
                    ".\(block)__more",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "8px")
                ),

                CSS.rule(
                    ".\(block)__more-summary",
                    CSS.decl("width", "fit-content"),
                    CSS.decl("color", "var(--wc-color-link, var(--link-color))"),
                    CSS.decl("font-size", ".88rem"),
                    CSS.decl("cursor", "pointer")
                ),

                CSS.rule(
                    ".\(block)__reset",
                    CSS.decl("border-style", "dashed")
                ),

                CSS.rule(
                    ".\(block)__source-page",
                    CSS.decl("margin", "6px 0 0"),
                    CSS.decl("font-size", ".88rem")
                ),

                CSS.rule(
                    ".\(block)__source-page a",
                    CSS.decl("color", "var(--wc-color-link, var(--link-color))"),
                    CSS.decl("font-weight", "var(--wc-weight-strong, 600)")
                ),

                CSS.rule(
                    ".\(block)__button",
                    CSS.decl("padding", "7px 11px"),
                    CSS.decl("font-size", ".82rem")
                ),

                CSS.rule(
                    ".\(block)__tag",
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "7px"),
                    CSS.decl("padding", "6px 9px"),
                    CSS.decl("font-size", ".78rem")
                ),

                CSS.rule(
                    ".\(block)__tag[aria-pressed=\"true\"]",
                    CSS.decl("border-color", "color-mix(in srgb, var(--wc-color-link, var(--link-color)) 58%, var(--wc-color-border-subtle, var(--border-color)))"),
                    CSS.decl("background", "color-mix(in srgb, var(--wc-color-link, var(--link-color)) 14%, var(--wc-color-surface-raised, var(--surface-color, var(--background-color))))"),
                    CSS.decl("color", "var(--wc-color-link, var(--link-color))")
                ),

                CSS.rule(
                    ".\(block)__tag-count",
                    CSS.decl("display", "inline-grid"),
                    CSS.decl("place-items", "center"),
                    CSS.decl("min-width", "22px"),
                    CSS.decl("height", "20px"),
                    CSS.decl("padding", "0 5px"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("background", "color-mix(in srgb, currentColor 10%, transparent)"),
                    CSS.decl("font-family", "var(--wc-font-mono, \"DM Mono\", ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace)"),
                    CSS.decl("font-size", ".68rem")
                ),

                CSS.rule(
                    ".\(block)__match",
                    CSS.decl("display", "flex"),
                    CSS.decl("flex-wrap", "wrap"),
                    CSS.decl("gap", "10px"),
                    CSS.decl("margin", "0"),
                    CSS.decl("padding", "0"),
                    CSS.decl("border", "0")
                ),

                CSS.rule(
                    ".\(block)__radio",
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "6px"),
                    CSS.decl("font-size", ".84rem"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))")
                ),

                CSS.rule(
                    ".\(block)__presets",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "8px")
                ),

                CSS.rule(
                    ".\(block)__presets-title",
                    CSS.decl("font-size", ".78rem"),
                    CSS.decl("font-weight", "760"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))")
                ),

                CSS.rule(
                    ".\(block)__preset",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "1px"),
                    CSS.decl("padding", "8px 12px"),
                    CSS.decl("border-radius", "14px"),
                    CSS.decl("text-align", "left")
                ),

                CSS.rule(
                    ".\(block)__preset-eyebrow",
                    CSS.decl("font-size", ".62rem"),
                    CSS.decl("font-weight", "760"),
                    CSS.decl("letter-spacing", ".06em"),
                    CSS.decl("text-transform", "uppercase"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))")
                ),

                CSS.rule(
                    ".\(block)__preset-title",
                    CSS.decl("font-size", ".84rem"),
                    CSS.decl("font-weight", "680")
                ),

                CSS.rule(
                    ".\(block)__list",
                    CSS.decl("list-style", "none"),
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "12px"),
                    CSS.decl("margin", "0"),
                    CSS.decl("padding", "0")
                ),

                CSS.rule(
                    ".\(block) .ref-item",
                    CSS.decl("margin", "0"),
                    CSS.decl("padding", "12px 14px"),
                    CSS.decl("border", "1px solid var(--wc-color-border-subtle, var(--border-color))"),
                    CSS.decl("border-radius", "12px"),
                    CSS.decl("background", "var(--wc-color-surface-raised, var(--surface-color, var(--background-color)))")
                ),

                CSS.rule(
                    ".\(block) .ref-label",
                    CSS.decl("margin-bottom", "4px"),
                    CSS.decl("font-size", "0.8rem"),
                    CSS.decl("font-weight", "650"),
                    CSS.decl("letter-spacing", "0.01em"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))")
                ),

                CSS.rule(
                    ".\(block) .ref-item",
                    CSS.decl("scroll-margin-top", "var(--wc-docs-bibliography-scroll-offset, 150px)")
                ),

                CSS.rule(
                    ".\(block) .ref-item:target",
                    CSS.decl("border-color", "var(--wc-color-link, var(--link-color))"),
                    CSS.decl("box-shadow", "0 0 0 2px var(--wc-color-link, var(--link-color))"),
                    CSS.decl("background", "color-mix(in srgb, var(--wc-color-link, var(--link-color)) 6%, var(--wc-color-surface-raised, var(--surface-color, var(--background-color))))")
                ),

                CSS.rule(
                    ".\(block) .ref-item:target .ref-label",
                    CSS.decl("color", "var(--wc-color-link, var(--link-color))")
                ),

                CSS.rule(
                    ".\(block) .ref-title",
                    CSS.decl("font-weight", "700"),
                    CSS.decl("line-height", "1.3")
                ),

                CSS.rule(
                    ".\(block) .ref-title a",
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                    CSS.decl("text-decoration", "none")
                ),

                CSS.rule(
                    ".\(block) .ref-title a:hover",
                    CSS.decl("color", "var(--wc-color-link, var(--link-color))")
                ),

                CSS.rule(
                    ".\(block)__lineage",
                    CSS.decl("display", "flex"),
                    CSS.decl("flex-wrap", "wrap"),
                    CSS.decl("gap", "4px 6px"),
                    CSS.decl("align-items", "baseline"),
                    CSS.decl("margin-top", "8px"),
                    CSS.decl("font-size", "0.8rem")
                ),

                CSS.rule(
                    ".\(block)__lineage-name",
                    CSS.decl("font-weight", "650"),
                    CSS.decl("color", "var(--wc-color-link, var(--link-color))"),
                    CSS.decl("text-decoration", "none"),
                    CSS.decl("margin-right", "2px")
                ),

                CSS.rule(
                    ".\(block)__lineage-caption",
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))")
                ),

                CSS.rule(
                    ".\(block)__lineage-link",
                    CSS.decl("padding", "1px 8px"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                    CSS.decl("text-decoration", "none"),
                    CSS.decl("background", "color-mix(in srgb, var(--wc-color-text, var(--text-color)) 8%, transparent)")
                ),

                CSS.rule(
                    ".\(block)__lineage-link--in",
                    CSS.decl("background", "transparent"),
                    CSS.decl("box-shadow", "inset 0 0 0 1px var(--wc-color-border-subtle, var(--border-color))")
                ),

                CSS.rule(
                    ".\(block)__lineage-link--challenges, .\(block)__lineage-link--fails_to_replicate",
                    CSS.decl("background", "color-mix(in srgb, var(--wc-docs-lineage-contrary, #c2410c) 16%, transparent)")
                ),

                CSS.rule(
                    ".\(block)__lineage-name:hover, .\(block)__lineage-link:hover",
                    CSS.decl("text-decoration", "underline")
                ),

                CSS.rule(
                    ".\(block)__related",
                    CSS.decl("margin-top", "8px"),
                    CSS.decl("font-size", "0.85rem")
                ),

                CSS.rule(
                    ".\(block)__citations-caption",
                    CSS.decl("margin", "8px 0 0"),
                    CSS.decl("font-size", "0.75rem"),
                    CSS.decl("font-weight", "650"),
                    CSS.decl("text-transform", "uppercase"),
                    CSS.decl("letter-spacing", "0.04em"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))")
                ),

                CSS.rule(
                    ".\(block)__lineage-link--conceptual",
                    CSS.decl("background", "transparent"),
                    CSS.decl("font-style", "italic"),
                    CSS.decl("box-shadow", "inset 0 0 0 1px var(--wc-color-border-subtle, var(--border-color))")
                ),

                CSS.rule(
                    ".\(block)__lineage-link--unverified::after",
                    CSS.decl("content", "\" ?\""),
                    CSS.decl("opacity", ".6")
                ),

                CSS.rule(
                    ".\(block)__related-summary",
                    CSS.decl("cursor", "pointer"),
                    CSS.decl("width", "fit-content"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))"),
                    CSS.decl("font-weight", "600")
                ),

                CSS.rule(
                    ".\(block)__related-summary:hover",
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))")
                ),

                CSS.rule(
                    ".\(block)__related-list",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "6px"),
                    CSS.decl("margin", "6px 0 0"),
                    CSS.decl("padding", "0 0 0 10px"),
                    CSS.decl("list-style", "none"),
                    CSS.decl("border-left", "2px solid var(--wc-color-border-subtle, var(--border-color))")
                ),

                CSS.rule(
                    ".\(block)__related-item",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "1px"),
                    CSS.decl("min-width", "0")
                ),

                CSS.rule(
                    ".\(block)__related-link",
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                    CSS.decl("text-decoration", "none"),
                    CSS.decl("overflow", "hidden"),
                    CSS.decl("text-overflow", "ellipsis"),
                    CSS.decl("white-space", "nowrap")
                ),

                CSS.rule(
                    ".\(block)__related-link:hover .\(block)__related-title",
                    CSS.decl("text-decoration", "underline")
                ),

                CSS.rule(
                    ".\(block)__related-cite",
                    CSS.decl("font-weight", "650")
                ),

                CSS.rule(
                    ".\(block)__related-title",
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))")
                ),

                CSS.rule(
                    ".\(block)__related-why",
                    CSS.decl("font-size", "0.75rem"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))"),
                    CSS.decl("opacity", "0.8")
                ),

                CSS.rule(
                    ".\(block) .ref-meta",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "3px"),
                    CSS.decl("margin-top", "8px"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))"),
                    CSS.decl("font-size", ".88rem"),
                    CSS.decl("line-height", "1.35")
                ),

                CSS.rule(
                    ".\(block) .ref-comment",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "8px"),
                    CSS.decl("margin-top", "10px"),
                    CSS.decl("padding", "10px 12px"),
                    CSS.decl("border", "1px solid var(--wc-color-border-subtle, var(--border-color))"),
                    CSS.decl("border-radius", "10px"),
                    CSS.decl("background", "color-mix(in srgb, var(--wc-color-surface-raised, var(--surface-color, var(--background-color))) 92%, var(--wc-color-text, var(--text-color)) 8%)"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))"),
                    CSS.decl("font-size", ".88rem"),
                    CSS.decl("line-height", "1.45")
                ),

                CSS.rule(
                    ".\(block) .ref-comment-sep",
                    CSS.decl("height", "1px"),
                    CSS.decl("background", "var(--wc-color-border-subtle, var(--border-color))")
                ),

                CSS.rule(
                    ".\(block) .ref-comment-locator",
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("width", "fit-content"),
                    CSS.decl("max-width", "100%"),
                    CSS.decl("padding", "2px 7px"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("background", "color-mix(in srgb, var(--wc-color-link, var(--link-color)) 11%, transparent)"),
                    CSS.decl("color", "var(--wc-color-link, var(--link-color))"),
                    CSS.decl("font-size", ".76rem"),
                    CSS.decl("font-weight", "720"),
                    CSS.decl("line-height", "1.25")
                ),

                CSS.rule(
                    ".\(block) .ref-reviews",
                    CSS.decl("max-width", "min(82ch, 100%)"),
                    CSS.decl("margin-top", "14px"),
                    CSS.decl("padding-top", "10px"),
                    CSS.decl("border-top", "1px solid var(--wc-color-border-subtle, var(--border-color))")
                ),

                CSS.rule(
                    ".\(block) .ref-reviews__summary",
                    CSS.decl("cursor", "pointer"),
                    CSS.decl("padding", "0 0 8px"),
                    CSS.decl("font-size", ".86rem"),
                    CSS.decl("font-weight", "760"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))")
                ),

                CSS.rule(
                    ".\(block) .ref-reviews__body",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "14px"),
                    CSS.decl("padding", "0")
                ),

                CSS.rule(
                    ".\(block) .ref-review",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "9px"),
                    CSS.decl("padding", "2px 0 0")
                ),

                CSS.rule(
                    ".\(block) .ref-review + .ref-review",
                    CSS.decl("padding-top", "14px"),
                    CSS.decl("border-top", "1px solid var(--wc-color-border-subtle, var(--border-color))")
                ),

                CSS.rule(
                    ".\(block) .ref-review__header",
                    CSS.decl("display", "flex"),
                    CSS.decl("flex-wrap", "wrap"),
                    CSS.decl("align-items", "baseline"),
                    CSS.decl("gap", "8px")
                ),

                CSS.rule(
                    ".\(block) .ref-review__title",
                    CSS.decl("font-size", ".9rem"),
                    CSS.decl("line-height", "1.3")
                ),

                CSS.rule(
                    ".\(block) .ref-review__date",
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))"),
                    CSS.decl("font-size", ".78rem")
                ),

                CSS.rule(
                    ".\(block) .ref-review__summary",
                    CSS.decl("max-width", "76ch"),
                    CSS.decl("margin", "0"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))"),
                    CSS.decl("font-size", ".86rem"),
                    CSS.decl("line-height", "1.5")
                ),

                CSS.rule(
                    ".\(block) .ref-review__entries",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "0"),
                    CSS.decl("margin", "2px 0 0"),
                    CSS.decl("padding", "0"),
                    CSS.decl("list-style", "none")
                ),

                CSS.rule(
                    ".\(block) .ref-review__entry",
                    CSS.decl("--ref-review-accent", "var(--wc-color-text-muted, var(--muted-text-color))"),
                    CSS.decl("display", "grid"),
                    CSS.decl("grid-template-columns", "minmax(96px, max-content) minmax(0, 1fr)"),
                    CSS.decl("column-gap", "14px"),
                    CSS.decl("row-gap", "4px"),
                    CSS.decl("padding", "9px 0 9px 12px"),
                    CSS.decl("border-left", "3px solid var(--ref-review-accent)")
                ),

                CSS.rule(
                    ".\(block) .ref-review__entry + .ref-review__entry",
                    CSS.decl("border-top", "1px solid color-mix(in srgb, var(--wc-color-border-subtle, var(--border-color)) 72%, transparent)")
                ),

                CSS.rule(
                    ".\(block) .ref-review__entry[data-ref-review-kind=\"overview\"]",
                    CSS.decl("--ref-review-accent", "var(--wc-color-text-muted, var(--muted-text-color))")
                ),

                CSS.rule(
                    ".\(block) .ref-review__entry[data-ref-review-kind=\"method\"]",
                    CSS.decl("--ref-review-accent", "var(--wc-color-link, var(--link-color))")
                ),

                CSS.rule(
                    ".\(block) .ref-review__entry[data-ref-review-kind=\"finding\"]",
                    CSS.decl("--ref-review-accent", "var(--wc-color-success, var(--success, #2E8B57))")
                ),

                CSS.rule(
                    ".\(block) .ref-review__entry[data-ref-review-kind=\"limitation\"]",
                    CSS.decl("--ref-review-accent", "var(--wc-color-warning, var(--warning, #E7A94E))")
                ),

                CSS.rule(
                    ".\(block) .ref-review__entry[data-ref-review-kind=\"takeaway\"]",
                    CSS.decl("--ref-review-accent", "var(--wc-color-success, var(--success, #2E8B57))")
                ),

                CSS.rule(
                    ".\(block) .ref-review__entry[data-ref-review-kind=\"interpretation\"]",
                    CSS.decl("--ref-review-accent", "var(--wc-color-link, var(--link-color))")
                ),

                CSS.rule(
                    ".\(block) .ref-review__entry[data-ref-review-kind=\"caution\"]",
                    CSS.decl("--ref-review-accent", "var(--wc-color-danger, var(--danger, #D64545))")
                ),

                CSS.rule(
                    ".\(block) .ref-review__entry[data-ref-review-kind=\"relevance\"]",
                    CSS.decl("--ref-review-accent", "var(--wc-color-success, var(--success, #2E8B57))")
                ),

                CSS.rule(
                    ".\(block) .ref-review__entry-kind",
                    CSS.decl("align-self", "start"),
                    CSS.decl("padding-top", "1px"),
                    CSS.decl("color", "var(--ref-review-accent)"),
                    CSS.decl("font-size", ".68rem"),
                    CSS.decl("font-weight", "800"),
                    CSS.decl("letter-spacing", ".045em"),
                    CSS.decl("line-height", "1.25"),
                    CSS.decl("text-transform", "uppercase")
                ),

                CSS.rule(
                    ".\(block) .ref-review__entry-title",
                    CSS.decl("font-size", ".84rem"),
                    CSS.decl("line-height", "1.35")
                ),

                CSS.rule(
                    ".\(block) .ref-review__entry-body",
                    CSS.decl("max-width", "74ch"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))"),
                    CSS.decl("font-size", ".84rem"),
                    CSS.decl("line-height", "1.5")
                ),

                CSS.rule(
                    ".\(block)__empty",
                    CSS.decl("margin", "0"),
                    CSS.decl("padding", "16px"),
                    CSS.decl("border", "1px dashed var(--wc-color-border-subtle, var(--border-color))"),
                    CSS.decl("border-radius", "14px"),
                    CSS.decl("color", "var(--wc-color-text-muted, var(--muted-text-color))")
                )
            ],
            media: [
                CSS.media(
                    "(max-width: 720px)",
                    CSS.rule(
                        ".\(block)__header",
                        CSS.decl("align-items", "start")
                    )
                )
            ]
        )
    }
}

public struct DocsBibliographyBrowserScript: ReusableComponent {
    public init() {}

    public var nodes: ReusableComponentNodes {
        .init(
            scripts: [
                JSSource(Self.source).as_inline_script()
            ]
        )
    }

    private static let source = #"""
    (() => {
        if (window.wcDocsBibliographyBrowser?.initialized) return;

        const rootSelector = '[data-docs-bibliography-browser]';
        const itemSelector = '[data-reference-item]';
        const tagSelector = '[data-reference-filter-tag]';

        function split(value) {
            return String(value || '')
                .split(/\s+/)
                .map((item) => item.trim())
                .filter(Boolean);
        }

        function selectedTags(root) {
            return Array.from(root.querySelectorAll(tagSelector))
                .filter((button) => button.getAttribute('aria-pressed') === 'true')
                .map((button) => button.getAttribute('data-reference-filter-tag'))
                .filter(Boolean);
        }

        function matchMode(root) {
            const checked = root.querySelector('[data-reference-match-mode]:checked');
            const value = checked ? checked.value : root.getAttribute('data-reference-match-default');
            return value === 'all' ? 'all' : 'any';
        }

        function itemMatchesTags(item, selected, mode) {
            if (!selected.length) return true;

            const tags = split(item.getAttribute('data-reference-tags'));

            if (mode === 'all') {
                return selected.every((tag) => tags.includes(tag));
            }

            return selected.some((tag) => tags.includes(tag));
        }

        function tagSearchMap(root) {
            const map = new Map();

            root.querySelectorAll(tagSelector).forEach((button) => {
                const id = button.getAttribute('data-reference-filter-tag');
                const search = button.getAttribute('data-reference-filter-search');

                if (id && search) {
                    map.set(id, search);
                }
            });

            return map;
        }

        function itemMatchesSearch(item, query, tagSearch) {
            if (!query) return true;

            const base = String(item.getAttribute('data-reference-search') || '').toLowerCase();
            const tags = split(item.getAttribute('data-reference-tags'));

            const localizedTags = tags
                .map((tag) => tagSearch.get(tag) || '')
                .join(' ')
                .toLowerCase();

            return `${base} ${localizedTags}`.includes(query);
        }

        function update(root) {
            const query = String(
                root.querySelector('[data-reference-search-input]')?.value || ''
            )
                .trim()
                .toLowerCase();

            const selected = selectedTags(root);
            const mode = matchMode(root);
            const tagSearch = tagSearchMap(root);

            let visible = 0;

            root.querySelectorAll(itemSelector).forEach((item) => {
                const isVisible = itemMatchesSearch(item, query, tagSearch)
                    && itemMatchesTags(item, selected, mode);

                item.hidden = !isVisible;

                if (isVisible) {
                    visible += 1;
                }
            });

            const visibleNode = root.querySelector('[data-reference-visible-count]');
            if (visibleNode) {
                visibleNode.textContent = String(visible);
            }

            const empty = root.querySelector('[data-reference-empty]');
            if (empty) {
                empty.hidden = visible !== 0;
            }
        }

        function setAll(root, value) {
            root.querySelectorAll(tagSelector).forEach((button) => {
                button.setAttribute('aria-pressed', value ? 'true' : 'false');
            });
        }

        function setMatch(root, value) {
            root.querySelectorAll('[data-reference-match-mode]').forEach((input) => {
                input.checked = input.value === value;
            });
        }

        function setPreset(root, button) {
            const tags = split(button.getAttribute('data-reference-preset-tags'));
            const selected = new Set(tags);

            root.querySelectorAll(tagSelector).forEach((tagButton) => {
                const id = tagButton.getAttribute('data-reference-filter-tag');
                tagButton.setAttribute(
                    'aria-pressed',
                    selected.has(id) ? 'true' : 'false'
                );
            });

            setMatch(
                root,
                button.getAttribute('data-reference-preset-match') === 'all'
                    ? 'all'
                    : 'any'
            );
        }

        function reset(root) {
            const input = root.querySelector('[data-reference-search-input]');
            if (input) {
                input.value = '';
            }

            setAll(root, false);
            setMatch(root, 'any');
            update(root);
        }

        function init(root) {
            if (!root || root.dataset.referenceBrowserReady === 'true') return;

            root.dataset.referenceBrowserReady = 'true';

            root.addEventListener('input', (event) => {
                if (event.target?.closest?.('[data-reference-search-input]')) {
                    update(root);
                }

                if (event.target?.closest?.('[data-reference-match-mode]')) {
                    update(root);
                }
            });

            root.addEventListener('change', (event) => {
                if (event.target?.closest?.('[data-reference-match-mode]')) {
                    update(root);
                }
            });

            root.addEventListener('click', (event) => {
                const tag = event.target?.closest?.(tagSelector);
                if (tag) {
                    const pressed = tag.getAttribute('aria-pressed') === 'true';
                    tag.setAttribute('aria-pressed', pressed ? 'false' : 'true');
                    update(root);
                    return;
                }

                const preset = event.target?.closest?.('[data-reference-preset-tags]');
                if (preset) {
                    setPreset(root, preset);
                    update(root);
                    return;
                }

                const action = event.target
                    ?.closest?.('[data-reference-action]')
                    ?.getAttribute('data-reference-action');

                if (action === 'select-all') {
                    setAll(root, true);
                    update(root);
                    return;
                }

                if (action === 'deselect-all') {
                    setAll(root, false);
                    update(root);
                    return;
                }

                if (action === 'reset') {
                    reset(root);
                }
            });

            update(root);
        }

        // A link to #ref-<id> may point at a card the current filter hides: clear the
        // filter, then scroll to it (the card is highlighted with :target).
        function revealHash() {
            const hash = window.location.hash;
            if (!hash || !hash.startsWith('#ref-')) return;

            const item = document.getElementById(decodeURIComponent(hash.slice(1)));
            const root = item?.closest?.(rootSelector);
            if (!item || !root) return;

            if (item.hidden) {
                reset(root);
            }

            item.scrollIntoView({ block: 'start' });
        }

        function initAll(scope = document) {
            const roots = scope.matches?.(rootSelector)
                ? [scope]
                : Array.from(scope.querySelectorAll?.(rootSelector) || []);

            roots.forEach(init);
        }

        window.addEventListener('hashchange', revealHash);

        if (document.readyState === 'loading') {
            document.addEventListener('DOMContentLoaded', () => {
                initAll();
                revealHash();
            });
        } else {
            initAll();
            revealHash();
        }

        window.wcDocsBibliographyBrowser = {
            initialized: true,
            init,
            initAll,
            update,
            reset
        };
    })();
    """#
}
