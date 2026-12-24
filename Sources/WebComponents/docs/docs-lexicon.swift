public enum DocsThemeToggleLabelStyle: String, Sendable {
    case symbols
    case words
}

public struct DocsLexicon: Sendable {
    public let docs: String
    public let allDocs: String
    public let projectHome: String
    public let projects: String

    public let docsContextAriaLabel: String
    /// The mobile navigation drawer's close button.
    public let closeNavigationLabel: String
    public let categoryNavAriaLabel: String
    public let tocTitle: String
    public let contentKicker: String

    public let referencesTitle: String
    public let footnotesTitle: String

    public let searchProjectsPlaceholder: String
    public let searchProjectsLabel: String
    public let searchKnowledgeBasePlaceholder: String
    public let searchKnowledgeBaseLabel: String
    public let searchButton: String
    /// Under a search with no match: says what to do.
    public let searchNoResults: String
    public let searchOneResult: String
    /// `{count}`.
    public let searchResults: String
    /// The skip link before the header.
    public let skipToContent: String

    public let lightModeLabel: String
    public let darkModeLabel: String
    public let lightModeSymbol: String
    public let darkModeSymbol: String
    public let themeToggleLabelStyle: DocsThemeToggleLabelStyle
    /// The theme toggle's one name; `aria-pressed` says whether dark mode is on.
    public let themeToggleLabel: String

    public let categorySingularLabel: String
    public let categoryPluralLabel: String
    public let entrySingularLabel: String
    public let entryPluralLabel: String
    public let definitionSingularLabel: String
    public let definitionPluralLabel: String
    public let definitionRelatedLinksLabel: String
    public let aiContentNoticeTitle: String
    public let aiContentNoticeMessage: String
    /// The chapter's reading facts and the bar's "minutes left".
    public let reading: Reading
    /// The row under the header (`Wayfinding`).
    public let wayfinding: Wayfinding.Copy

    /// Words for reading a chapter: the hero's facts and the header's
    /// "Kern · nog 4 min" (`{n}` is the minutes).
    public struct Reading: Sendable {
        public let readingTime: String
        public let topics: String
        public let sources: String
        public let minutes: String
        public let minutesLeft: String
        public let previous: String
        public let next: String
        public let updated: String
        /// The contents rail's place in the chapter ("4 van 16"):
        /// `{n}` and `{total}`.
        public let position: String
        /// The Revisies list: its title, the kinds of change, "Onderdelen".
        public let revisions: DocsRevisionList.Words

        public init(
            readingTime: String,
            topics: String,
            sources: String,
            minutes: String,
            minutesLeft: String,
            previous: String = "Previous",
            next: String = "Next",
            updated: String = "Updated",
            revisions: DocsRevisionList.Words = .english,
            position: String = "{n} of {total}"
        ) {
            self.position = position
            self.updated = updated
            self.revisions = revisions
            self.previous = previous
            self.next = next
            self.readingTime = readingTime
            self.topics = topics
            self.sources = sources
            self.minutes = minutes
            self.minutesLeft = minutesLeft
        }

        public static let english = Reading(readingTime: "Reading time", topics: "Topics", sources: "Sources", minutes: "{n} min", minutesLeft: "{n} min left")
        public static let dutch = Reading(readingTime: "Leestijd", topics: "Onderwerpen", sources: "Bronnen", minutes: "{n} min", minutesLeft: "nog {n} min", previous: "Vorige", next: "Volgende", updated: "Bijgewerkt", revisions: .dutch, position: "{n} van {total}")

        /// `minutes` with `n` in it.
        public func minutes(
            _ n: Int
        ) -> String {
            minutes.replacing("{n}", with: String(n))
        }
    }

    public init(
        docs: String,
        allDocs: String,
        projectHome: String,
        projects: String,
        docsContextAriaLabel: String,
        closeNavigationLabel: String = "Close navigation",
        categoryNavAriaLabel: String,
        tocTitle: String,
        contentKicker: String,
        referencesTitle: String,
        footnotesTitle: String,
        searchProjectsPlaceholder: String,
        searchProjectsLabel: String,
        searchKnowledgeBasePlaceholder: String,
        searchKnowledgeBaseLabel: String,
        searchButton: String,
        searchNoResults: String = "No results. Try another word.",
        searchOneResult: String = "1 result",
        searchResults: String = "{count} results",
        skipToContent: String = "Skip to content",
        lightModeLabel: String,
        darkModeLabel: String,
        lightModeSymbol: String = "☀︎",
        darkModeSymbol: String = "☾",
        themeToggleLabelStyle: DocsThemeToggleLabelStyle = .symbols,
        themeToggleLabel: String = "Dark mode",
        categorySingularLabel: String,
        categoryPluralLabel: String,
        entrySingularLabel: String,
        entryPluralLabel: String,
        definitionSingularLabel: String,
        definitionPluralLabel: String,
        definitionRelatedLinksLabel: String,
        aiContentNoticeTitle: String = "AI-assisted content",
        aiContentNoticeMessage: String = "This section was created in whole or in part with the assistance of artificial intelligence and may therefore contain errors. This notice applies only to the content on which it is displayed and does not apply to other parts of this documentation.",
        reading: Reading = .english,
        wayfinding: Wayfinding.Copy = .english
    ) {
        self.wayfinding = wayfinding
        self.docs = docs
        self.allDocs = allDocs
        self.projectHome = projectHome
        self.projects = projects
        self.docsContextAriaLabel = docsContextAriaLabel
        self.closeNavigationLabel = closeNavigationLabel
        self.categoryNavAriaLabel = categoryNavAriaLabel
        self.tocTitle = tocTitle
        self.contentKicker = contentKicker
        self.referencesTitle = referencesTitle
        self.footnotesTitle = footnotesTitle
        self.searchProjectsPlaceholder = searchProjectsPlaceholder
        self.searchProjectsLabel = searchProjectsLabel
        self.searchKnowledgeBasePlaceholder = searchKnowledgeBasePlaceholder
        self.searchKnowledgeBaseLabel = searchKnowledgeBaseLabel
        self.searchButton = searchButton
        self.searchNoResults = searchNoResults
        self.searchOneResult = searchOneResult
        self.searchResults = searchResults
        self.skipToContent = skipToContent
        self.lightModeLabel = lightModeLabel
        self.darkModeLabel = darkModeLabel
        self.lightModeSymbol = lightModeSymbol
        self.darkModeSymbol = darkModeSymbol
        self.themeToggleLabelStyle = themeToggleLabelStyle
        self.themeToggleLabel = themeToggleLabel
        self.categorySingularLabel = categorySingularLabel
        self.categoryPluralLabel = categoryPluralLabel
        self.entrySingularLabel = entrySingularLabel
        self.entryPluralLabel = entryPluralLabel
        self.definitionSingularLabel = definitionSingularLabel
        self.definitionPluralLabel = definitionPluralLabel
        self.definitionRelatedLinksLabel = definitionRelatedLinksLabel
        self.aiContentNoticeTitle = aiContentNoticeTitle
        self.aiContentNoticeMessage = aiContentNoticeMessage
        self.reading = reading
    }

    public func lightModeDisplayLabel(
        style: DocsThemeToggleLabelStyle? = nil
    ) -> String {
        switch style ?? themeToggleLabelStyle {
        case .symbols:
            return lightModeSymbol
        case .words:
            return lightModeLabel
        }
    }

    public func darkModeDisplayLabel(
        style: DocsThemeToggleLabelStyle? = nil
    ) -> String {
        switch style ?? themeToggleLabelStyle {
        case .symbols:
            return darkModeSymbol
        case .words:
            return darkModeLabel
        }
    }

    public func categoryCountLabel(
        _ count: Int
    ) -> String {
        countLabel(
            count,
            singular: categorySingularLabel,
            plural: categoryPluralLabel
        )
    }

    public func entryCountLabel(
        _ count: Int
    ) -> String {
        countLabel(
            count,
            singular: entrySingularLabel,
            plural: entryPluralLabel
        )
    }

    private func countLabel(
        _ count: Int,
        singular: String,
        plural: String
    ) -> String {
        "\(count) \(count == 1 ? singular : plural)"
    }

    public static let english = DocsLexicon(
        docs: "Docs",
        allDocs: "~",
        projectHome: "Project home",
        projects: "Projects",
        docsContextAriaLabel: "Docs context",
        closeNavigationLabel: "Close navigation",
        categoryNavAriaLabel: "Knowledge base sections",
        tocTitle: "Contents",
        contentKicker: "Knowledge base",
        referencesTitle: "References",
        footnotesTitle: "Footnotes",
        searchProjectsPlaceholder: "Search projects...",
        searchProjectsLabel: "Search docs projects",
        searchKnowledgeBasePlaceholder: "Search knowledge base...",
        searchKnowledgeBaseLabel: "Search knowledge base",
        searchButton: "Search",
        searchNoResults: "No results. Try another word.",
        searchOneResult: "1 result",
        searchResults: "{count} results",
        skipToContent: "Skip to content",
        lightModeLabel: "Light",
        darkModeLabel: "Dark",
        lightModeSymbol: "☀︎",
        darkModeSymbol: "☾",
        themeToggleLabelStyle: .symbols,
        themeToggleLabel: "Dark mode",
        categorySingularLabel: "category",
        categoryPluralLabel: "categories",
        entrySingularLabel: "entry",
        entryPluralLabel: "entries",
        definitionSingularLabel: "Definition",
        definitionPluralLabel: "Definitions",
        definitionRelatedLinksLabel: "See also",
        aiContentNoticeTitle: "AI-assisted content",
        aiContentNoticeMessage: "This section was created in whole or in part with the assistance of artificial intelligence and may therefore contain errors. This notice applies only to the content on which it is displayed and does not apply to other parts of this documentation."
    )

    public static let dutch = DocsLexicon(
        docs: "Documentatie",
        allDocs: "~",
        projectHome: "Projectoverzicht",
        projects: "Onderdelen",
        docsContextAriaLabel: "Documentatiecontext",
        closeNavigationLabel: "Sluit navigatie",
        categoryNavAriaLabel: "Kennisbankonderdelen",
        tocTitle: "Inhoud",
        contentKicker: "Kennisbank",
        referencesTitle: "Referenties",
        footnotesTitle: "Voetnoten",
        searchProjectsPlaceholder: "Zoek onderdelen...",
        searchProjectsLabel: "Zoek in documentatieonderdelen",
        searchKnowledgeBasePlaceholder: "Zoek in de kennisbank...",
        searchKnowledgeBaseLabel: "Zoek in de kennisbank",
        searchButton: "Zoeken",
        searchNoResults: "Geen resultaten. Probeer een ander zoekwoord.",
        searchOneResult: "1 resultaat",
        searchResults: "{count} resultaten",
        skipToContent: "Naar de inhoud",
        lightModeLabel: "licht",
        darkModeLabel: "donker",
        lightModeSymbol: "☀︎",
        darkModeSymbol: "☾",
        themeToggleLabelStyle: .symbols,
        themeToggleLabel: "Donkere modus",
        categorySingularLabel: "categorie",
        categoryPluralLabel: "categorieën",
        entrySingularLabel: "onderdeel",
        entryPluralLabel: "onderdelen",
        definitionSingularLabel: "Definitie",
        definitionPluralLabel: "Definities",
        definitionRelatedLinksLabel: "Raadpleeg ook",
        aiContentNoticeTitle: "Bevat AI-gegenereerde inhoud",
        aiContentNoticeMessage: "Dit onderdeel is geheel of gedeeltelijk tot stand gekomen met behulp van kunstmatige intelligentie en kan daarom fouten bevatten. Deze melding geldt uitsluitend voor de inhoud waarbij zij wordt weergegeven en zegt niets over andere onderdelen van deze documentatie.",
        reading: .dutch,
        wayfinding: .dutch
    )
}
