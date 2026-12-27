public extension DocsCompendium {
    /// The words for inquiries and their entries. `{n}`, `{name}`,
    /// `{date}` are filled in.
    struct InquiryCopy: Sendable {
        public var inquiry: String
        public var entry: String
        /// `Inquiry.Status.id` and `Inquiry.Ending.id` to words.
        public var statuses: [String: String]
        public var endings: [String: String]
        public var kinds: [String: String]
        public var impacts: [String: String]

        // the feed
        public var opened: String
        public var added: String
        public var closed: String

        // the answer at the top
        public var answer: String
        public var whyDropped: String
        public var whySplit: String
        public var toEntry: String
        public var toArticle: String
        public var closedBy: String

        // the profile
        public var profile: String
        public var status: String
        public var category: String
        public var subjects: String
        public var impact: String
        public var impactUnknown: String
        public var openedOn: String
        public var closedOn: String
        public var signed: String
        public var log: String
        public var noEntries: String
        public var oneEntry: String
        public var manyEntries: String
        public var unassessed: String

        // the page
        public var why: String
        public var whySummary: String
        public var prompted: String
        public var cameFrom: String
        public var viaEntry: String
        public var concerns: String
        public var entries: String
        public var entriesSummary: String
        public var entriesEmpty: String
        public var assessed: String
        public var notAssessed: String
        public var restsOn: String
        public var alsoOn: String
        public var outcome: String
        public var outcomeSummary: String
        public var ledTo: String
        public var usedIn: String
        public var nothingYet: String
        public var onThis: String
        public var onThisSummary: String

        // the graph
        public var linkPins: String
        public var linkAnswers: String
        public var linkConcerns: String
        public var linkFrom: String
        public var linkFromEntry: String

        public static let english = InquiryCopy(
            inquiry: "Inquiry",
            entry: "Entry",
            statuses: ["open": "Open", "closed": "Closed"],
            endings: ["answered": "Answered", "dropped": "Dropped", "split": "Split"],
            kinds: ["reading": "Reading of a source", "finding": "Finding", "interpretation": "Interpretation", "observation": "Observation", "objection": "Objection", "answer": "Proposed answer"],
            impacts: ["low": "Low", "moderate": "Moderate", "high": "High"],
            opened: "opened an inquiry",
            added: "added an entry",
            closed: "closed an inquiry",
            answer: "Answer",
            whyDropped: "Why it was dropped",
            whySplit: "Why it was split",
            toEntry: "Read the entry that answers it ↓",
            toArticle: "Read the article that answers it →",
            closedBy: "{name}, {date}",
            profile: "Inquiry profile",
            status: "Status",
            category: "Category",
            subjects: "Subjects",
            impact: "Impact",
            impactUnknown: "Not known yet",
            openedOn: "Opened",
            closedOn: "Closed",
            signed: "Opened by",
            log: "Log",
            noEntries: "No entries",
            oneEntry: "One entry",
            manyEntries: "{n} entries",
            unassessed: "{n} not assessed",
            why: "Why we ask",
            whySummary: "What raised it, and what it is about.",
            prompted: "Raised by",
            cameFrom: "Came out of",
            viaEntry: "an entry on",
            concerns: "Concerns",
            entries: "Log",
            entriesSummary: "Oldest first. An entry is a draft until a person has assessed it.",
            entriesEmpty: "Nothing has been added yet.",
            assessed: "Assessed by {name}, {date}",
            notAssessed: "Not assessed",
            restsOn: "Rests on",
            alsoOn: "Also on",
            outcome: "Where it went",
            outcomeSummary: "What came out of this inquiry, and where it was used.",
            ledTo: "Led to",
            usedIn: "Used in",
            nothingYet: "Nothing has come of it yet.",
            onThis: "Inquiries on this",
            onThisSummary: "What we are asking, or have asked, about this.",
            linkPins: "pins",
            linkAnswers: "answers",
            linkConcerns: "concerns",
            linkFrom: "came out of",
            linkFromEntry: "came out of an entry on"
        )

        public static let dutch = InquiryCopy(
            inquiry: "Onderzoeksvraag",
            entry: "Bijdrage",
            statuses: ["open": "Open", "closed": "Gesloten"],
            endings: ["answered": "Beantwoord", "dropped": "Losgelaten", "split": "Gesplitst"],
            kinds: ["reading": "Lezing van een bron", "finding": "Bevinding", "interpretation": "Interpretatie", "observation": "Waarneming", "objection": "Tegenwerping", "answer": "Voorgesteld antwoord"],
            impacts: ["low": "Laag", "moderate": "Gemiddeld", "high": "Hoog"],
            opened: "opende een onderzoeksvraag",
            added: "voegde een bijdrage toe",
            closed: "sloot een onderzoeksvraag",
            answer: "Antwoord",
            whyDropped: "Waarom losgelaten",
            whySplit: "Waarom gesplitst",
            toEntry: "Lees de bijdrage die haar beantwoordt ↓",
            toArticle: "Lees het artikel dat haar beantwoordt →",
            closedBy: "{name}, {date}",
            profile: "Profiel van de onderzoeksvraag",
            status: "Status",
            category: "Categorie",
            subjects: "Onderwerpen",
            impact: "Belang",
            impactUnknown: "Nog niet bekend",
            openedOn: "Geopend",
            closedOn: "Gesloten",
            signed: "Geopend door",
            log: "Logboek",
            noEntries: "Geen bijdragen",
            oneEntry: "Eén bijdrage",
            manyEntries: "{n} bijdragen",
            unassessed: "{n} niet beoordeeld",
            why: "Waarom we dit vragen",
            whySummary: "Wat de vraag opriep, en waar ze over gaat.",
            prompted: "Opgeroepen door",
            cameFrom: "Komt voort uit",
            viaEntry: "een bijdrage bij",
            concerns: "Gaat over",
            entries: "Logboek",
            entriesSummary: "Oudste eerst. Een bijdrage is een concept tot iemand haar heeft beoordeeld.",
            entriesEmpty: "Er is nog niets toegevoegd.",
            assessed: "Beoordeeld door {name}, {date}",
            notAssessed: "Niet beoordeeld",
            restsOn: "Rust op",
            alsoOn: "Ook bij",
            outcome: "Waar het heen ging",
            outcomeSummary: "Wat uit deze vraag voortkwam, en waar ze is gebruikt.",
            ledTo: "Leidde tot",
            usedIn: "Gebruikt in",
            nothingYet: "Er is nog niets uit voortgekomen.",
            onThis: "Onderzoeksvragen hierover",
            onThisSummary: "Wat we hierover onderzoeken of hebben onderzocht.",
            linkPins: "rust op",
            linkAnswers: "beantwoordt",
            linkConcerns: "gaat over",
            linkFrom: "komt voort uit",
            linkFromEntry: "komt voort uit een bijdrage bij"
        )
    }
}
