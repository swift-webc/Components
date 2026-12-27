public extension DocsCompendium {
    /// The words the home's blocks and the graph page add. `{n}`,
    /// `{total}`, `{ties}` are filled in.
    struct HomeCopy: Sendable {
        /// The way to all of a kind.
        public var all: String
        public var open: String
        public var recent: String
        public var closed: String
        public var nothingOpen: String
        public var nothingRecent: String
        public var nothingClosed: String
        public var oneEarlier: String
        public var manyEarlier: String
        /// A matrix's mark and its absence, for a screen reader.
        public var present: String
        public var absent: String
        /// What an article pins: "On {title}".
        public var on: String
        public var newest: String

        // the graph page
        public var graphSize: String
        public var show: String
        public var focus: String
        public var everything: String
        public var openPage: String
        public var shown: String
        public var graphUse: String

        public static let english = HomeCopy(
            all: "All {n}",
            open: "Open",
            recent: "Recent",
            closed: "Closed",
            nothingOpen: "Nothing is open.",
            nothingRecent: "Nothing yet.",
            nothingClosed: "Nothing has been closed yet.",
            oneEarlier: "1 earlier entry",
            manyEarlier: "{n} earlier entries",
            present: "Covered",
            absent: "Nothing recorded",
            on: "on {title}",
            newest: "newest",
            graphSize: "{n} pages, {ties} ties",
            show: "Show",
            focus: "Focus on",
            everything: "Everything",
            openPage: "Open the page",
            shown: "{n} of {total} pages",
            graphUse: "Point at a page to follow its ties; focus on one to see only what it is tied to. An arrow runs from the page that declares a tie."
        )

        public static let dutch = HomeCopy(
            all: "Alle {n}",
            open: "Open",
            recent: "Recent",
            closed: "Gesloten",
            nothingOpen: "Er staat niets open.",
            nothingRecent: "Nog niets.",
            nothingClosed: "Er is nog niets gesloten.",
            oneEarlier: "1 eerdere bijdrage",
            manyEarlier: "{n} eerdere bijdragen",
            present: "Behandeld",
            absent: "Niets vastgelegd",
            on: "over {title}",
            newest: "nieuwste",
            graphSize: "{n} pagina's, {ties} verbanden",
            show: "Toon",
            focus: "Richt op",
            everything: "Alles",
            openPage: "Open de pagina",
            shown: "{n} van {total} pagina's",
            graphUse: "Wijs een pagina aan om haar verbanden te volgen; richt op één pagina om alleen te zien waar die mee samenhangt. Een pijl loopt vanaf de pagina die het verband noemt."
        )
    }
}
