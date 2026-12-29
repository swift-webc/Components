public extension DocsCompendium {
    /// The words of the overviews (`Index`). `{n}` and `{total}` are filled in.
    struct IndexCopy: Sendable {
        public var all: String
        public var order: String
        public var shown: String
        public var nothing: String

        // claims
        public var claims: String
        public var searchClaims: String
        public var verdict: String
        /// What a verdict means, over its claims.
        public var verdicts: [String: String]
        /// More on one side than the row shows.
        public var more: String
        public var lastActivity: String

        // works
        public var works: String
        public var searchWorks: String
        public var kind: String
        /// By `ReferenceKind`; one not named here is `otherWork`.
        public var kinds: [String: String]
        public var otherWork: String
        public var newest: String
        public var oldest: String
        public var byAuthor: String
        public var mostUsed: String
        public var undated: String
        public var retracted: String
        public var usedOnOne: String
        public var usedOnMany: String
        public var unused: String

        public static let english = IndexCopy(
            all: "All",
            order: "Order",
            shown: "{n} of {total}",
            nothing: "Nothing matches.",
            claims: "Claims by verdict",
            searchClaims: "Search claims",
            verdict: "Verdict",
            verdicts: [
                "contested": "The evidence points both ways, and nobody has reconciled it yet.",
                "undetermined": "Nobody has weighed the evidence yet, and it does not disagree.",
                "supported": "Weighed, and it holds.",
                "refuted": "Weighed, and it does not hold.",
            ],
            more: "{n} more",
            lastActivity: "Last activity {date}",
            works: "Sources",
            searchWorks: "Search title, author or year",
            kind: "Kind",
            kinds: [
                "article": "Paper", "preprint": "Paper", "book": "Book", "book_chapter": "Book", "thesis": "Thesis", "dissertation": "Thesis",
                "report": "Report", "guideline": "Report", "position_statement": "Report", "webpage": "Web page", "video": "Video",
            ],
            otherWork: "Other",
            newest: "Newest",
            oldest: "Oldest",
            byAuthor: "Author",
            mostUsed: "Most used",
            undated: "undated",
            retracted: "Retracted",
            usedOnOne: "Used on 1 page",
            usedOnMany: "Used on {n} pages",
            unused: "Not used on a page yet"
        )

        public static let dutch = IndexCopy(
            all: "Alles",
            order: "Volgorde",
            shown: "{n} van {total}",
            nothing: "Niets gevonden.",
            claims: "Stellingen naar oordeel",
            searchClaims: "Zoek in stellingen",
            verdict: "Oordeel",
            verdicts: [
                "contested": "Het bewijs wijst beide kanten op, en nog niemand heeft het gewogen.",
                "undetermined": "Nog niemand heeft het bewijs gewogen, en het spreekt elkaar niet tegen.",
                "supported": "Gewogen, en ze houdt stand.",
                "refuted": "Gewogen, en ze houdt geen stand.",
            ],
            more: "nog {n}",
            lastActivity: "Laatste activiteit {date}",
            works: "Bronnen",
            searchWorks: "Zoek op titel, auteur of jaar",
            kind: "Soort",
            kinds: [
                "article": "Artikel", "preprint": "Artikel", "book": "Boek", "book_chapter": "Boek", "thesis": "Proefschrift", "dissertation": "Proefschrift",
                "report": "Rapport", "guideline": "Rapport", "position_statement": "Rapport", "webpage": "Webpagina", "video": "Video",
            ],
            otherWork: "Overig",
            newest: "Nieuwste",
            oldest: "Oudste",
            byAuthor: "Auteur",
            mostUsed: "Meest gebruikt",
            undated: "zonder datum",
            retracted: "Teruggetrokken",
            usedOnOne: "Gebruikt op 1 pagina",
            usedOnMany: "Gebruikt op {n} pagina's",
            unused: "Nog op geen pagina gebruikt"
        )
    }
}
