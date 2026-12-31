import Research

public extension DocsCompendium {
    /// The words for studies. `{n}`, `{name}`, `{date}`, `{text}` are filled
    /// in. Every table is by raw value.
    struct StudyCopy: Sendable {
        public var study: String
        public var phases: [String: String]
        /// What each phase means, for the one the study is in.
        public var phaseNotes: [String: String]
        public var progress: String
        public var designs: [String: String]
        /// What a design shows and leaves open is written in English, on the
        /// type; off where the page is in another language.
        public var explainsDesign: Bool
        public var origins: [String: String]
        public var instruments: [String: String]
        public var particulars: [String: String]

        // the feed
        public var planned: String
        public var froze: String
        public var reported: String
        public var closed: String
        public var stopped: String

        // the profile
        public var profile: String
        public var phase: String
        public var design: String
        public var data: String
        public var instrument: String
        public var by: String
        public var frozen: String
        public var frozenBy: String
        public var notFrozen: String
        public var interest: String

        // the page
        public var serves: String
        public var servesSummary: String
        public var known: String
        public var shows: String
        public var cannotShow: String
        public var plan: String
        public var planSummary: String
        public var planOpen: String
        public var question: String
        public var measures: String
        public var primary: String
        public var units: String
        public var target: String
        public var exclusions: String
        public var analysis: String
        public var stops: String
        public var outcomes: String
        public var outcomesSummary: String
        public var outcomeWhen: String
        public var outcomeMeans: String
        public var outcomeBears: String
        public var deviations: String
        public var gathered: String
        public var gatheredSpan: String
        public var gatheredSince: String
        public var gatheredCount: String
        public var lost: String
        public var result: String
        public var resultOn: String
        public var estimate: String
        public var cases: String
        public var range: String
        public var exploratory: String
        public var gaps: String
        public var gapsSummary: String
        public var became: String
        public var materials: String
        public var appraised: String
        public var appraisedSummary: String
        public var work: String
        public var compared: String
        public var direction: String
        /// By direction of an appraisal's outcome.
        public var directions: [String: String]
        public var quoted: String
        public var limits: String
        public var funding: String
        public var followed: String
        public var closedBy: String
        public var stoppedBy: String
        public var enteredAs: String
        public var weighedIn: String
        public var practice: String
        public var revised: String
        public var opened: String
        public var nothing: String

        // under an inquiry or a claim
        public var onThis: String
        public var onThisSummary: String

        public static let english = StudyCopy(
            study: "Study",
            phases: ["question": "Question", "planned": "Plan", "frozen": "Frozen", "collecting": "Collecting", "analysed": "Analysed", "reviewed": "Reviewed", "closed": "Closed", "stopped": "Stopped"],
            phaseNotes: [
                "question": "It has a question and no plan yet.",
                "planned": "The plan is a draft and can still change. No data have been gathered.",
                "frozen": "The plan is fixed. What is done differently from here on is listed as a deviation.",
                "collecting": "The data are being gathered by the plan.",
                "analysed": "There is a result. No person has agreed with it yet, or a doubt about it is open.",
                "reviewed": "A person has agreed with the result. It still has to be entered as evidence and weighed.",
                "closed": "The result stands as evidence, and what follows from it is below.",
                "stopped": "It was given up. The reason is below.",
            ],
            progress: "Where the study stands",
            designs: Dictionary(uniqueKeysWithValues: StudyDesign.allCases.map { ($0.rawValue, $0.title) }),
            explainsDesign: true,
            origins: ["published": "Published works", "existing": "An existing dataset", "collected": "Gathered for this study"],
            instruments: ["search": "Search", "questionnaire": "Questionnaire", "interview": "Interview", "videoScoring": "Scoring video", "textCoding": "Coding text", "measurement": "Measurement", "records": "Existing records"],
            particulars: ["search": "Search", "inclusion": "What is taken in", "judging": "How studies are judged", "base": "The review it combines", "pooling": "How results are combined", "recruitment": "How participants are found", "comparison": "What is compared", "assignment": "Who gets what", "washout": "Between treatments", "moments": "When is measured", "stagger": "How the starts are spread", "coding": "Coding rules"],
            planned: "planned a study",
            froze: "froze a study's plan",
            reported: "reported a study's result",
            closed: "closed a study",
            stopped: "stopped a study",
            profile: "Study profile",
            phase: "Phase",
            design: "Design",
            data: "Data",
            instrument: "Gathered with",
            by: "By",
            frozen: "Plan frozen",
            frozenBy: "by {name}",
            notFrozen: "Not yet",
            interest: "Our interest",
            serves: "What it is for",
            servesSummary: "The inquiries and claims it serves, and what was known already.",
            known: "Known beforehand",
            shows: "What this design shows",
            cannotShow: "What it leaves open",
            plan: "The plan",
            planSummary: "Written before the data. It does not change once it is frozen.",
            planOpen: "A draft: it can still change until it is frozen.",
            question: "Question",
            measures: "Measures",
            primary: "Decides",
            units: "What is studied",
            target: "{n} planned",
            exclusions: "Left out",
            analysis: "Analysis",
            stops: "When it stops",
            outcomes: "What could come out",
            outcomesSummary: "Each possible result and what it would mean, set down before anyone knows which it is.",
            outcomeWhen: "When",
            outcomeMeans: "Meaning",
            outcomeBears: "For the claim",
            deviations: "Done differently",
            gathered: "The data",
            gatheredSpan: "Gathered from {date} to {text}.",
            gatheredSince: "Being gathered since {date}.",
            gatheredCount: "{n} in the data.",
            lost: "Not in the data",
            result: "Result",
            resultOn: "Reported {date}.",
            estimate: "Measure",
            cases: "Cases",
            range: "Range",
            exploratory: "Seen, but not planned",
            gaps: "Gaps",
            gapsSummary: "What nobody has studied, as far as this study could find.",
            became: "Now an inquiry",
            materials: "Data and analysis",
            appraised: "The studies it rests on",
            appraisedSummary: "Each as we read it: in whom, what came out, and what that cannot carry.",
            work: "Study",
            compared: "Compared",
            direction: "Came out",
            directions: ["higher": "Higher", "lower": "Lower", "noneShown": "No difference shown", "mixed": "Mixed", "described": "Described, not compared"],
            quoted: "In its own words",
            limits: "Limits",
            funding: "Paid for by",
            followed: "What followed",
            closedBy: "Closed by {name}, {date}.",
            stoppedBy: "Stopped by {name}, {date}: {text}",
            enteredAs: "Entered as",
            weighedIn: "Weighed again",
            practice: "Changed in practice",
            revised: "Page revised",
            opened: "Inquiry opened",
            nothing: "Nothing changes",
            onThis: "Studies on this",
            onThisSummary: "How we try to find out."
        )

        public static let dutch = StudyCopy(
            study: "Onderzoek",
            phases: ["question": "Vraag", "planned": "Plan", "frozen": "Vastgelegd", "collecting": "Verzamelen", "analysed": "Geanalyseerd", "reviewed": "Beoordeeld", "closed": "Afgesloten", "stopped": "Gestopt"],
            phaseNotes: [
                "question": "Er is een vraag en nog geen plan.",
                "planned": "Het plan is een concept en kan nog veranderen. Er zijn nog geen gegevens verzameld.",
                "frozen": "Het plan ligt vast. Wat vanaf nu anders gaat, staat erbij als afwijking.",
                "collecting": "De gegevens worden volgens het plan verzameld.",
                "analysed": "Er is een resultaat. Nog niemand heeft ermee ingestemd, of er staat een twijfel open.",
                "reviewed": "Iemand heeft met het resultaat ingestemd. Het moet nog als bewijs worden vastgelegd en gewogen.",
                "closed": "Het resultaat staat als bewijs vast; wat eruit volgt staat hieronder.",
                "stopped": "Het is opgegeven. De reden staat hieronder.",
            ],
            progress: "Hoe ver het onderzoek is",
            designs: [
                "narrativeReview": "Verhalend literatuuroverzicht", "scopingReview": "Verkennend literatuuroverzicht", "systematicReview": "Systematisch literatuuroverzicht", "metaAnalysis": "Meta-analyse", "claimTrace": "Herkomst van een bewering",
                "caseReport": "Casusbeschrijving", "crossSectional": "Dwarsdoorsnedeonderzoek", "caseControl": "Patiënt-controleonderzoek", "cohort": "Cohortonderzoek", "qualitative": "Kwalitatief onderzoek",
                "beforeAfter": "Voor- en nameting zonder controlegroep", "singleCase": "Experiment met enkele gevallen", "nonRandomisedComparison": "Vergelijking zonder loting", "randomisedTrial": "Gerandomiseerd onderzoek", "crossover": "Gerandomiseerd kruisonderzoek",
                "validation": "Onderzoek naar betrouwbaarheid of validiteit", "contentAnalysis": "Inhoudsanalyse",
            ],
            explainsDesign: false,
            origins: ["published": "Gepubliceerd werk", "existing": "Een bestaande dataset", "collected": "Verzameld voor dit onderzoek"],
            instruments: ["search": "Zoekactie", "questionnaire": "Vragenlijst", "interview": "Interview", "videoScoring": "Video scoren", "textCoding": "Tekst coderen", "measurement": "Meting", "records": "Bestaande administratie"],
            particulars: ["search": "Zoekactie", "inclusion": "Wat meetelt", "judging": "Hoe studies worden beoordeeld", "base": "Het overzicht dat wordt samengevoegd", "pooling": "Hoe resultaten worden samengevoegd", "recruitment": "Hoe deelnemers worden gevonden", "comparison": "Wat wordt vergeleken", "assignment": "Wie wat krijgt", "washout": "Tussen de behandelingen", "moments": "Wanneer er wordt gemeten", "stagger": "Hoe de startmomenten zijn gespreid", "coding": "Codeerregels"],
            planned: "maakte een onderzoeksplan",
            froze: "legde een onderzoeksplan vast",
            reported: "meldde een onderzoeksresultaat",
            closed: "sloot een onderzoek af",
            stopped: "stopte een onderzoek",
            profile: "Profiel van het onderzoek",
            phase: "Fase",
            design: "Opzet",
            data: "Gegevens",
            instrument: "Verzameld met",
            by: "Door",
            frozen: "Plan vastgelegd",
            frozenBy: "door {name}",
            notFrozen: "Nog niet",
            interest: "Ons belang",
            serves: "Waar het voor is",
            servesSummary: "De vragen en stellingen waarvoor het dient, en wat al bekend was.",
            known: "Vooraf bekend",
            shows: "Wat deze opzet laat zien",
            cannotShow: "Wat ze openlaat",
            plan: "Het plan",
            planSummary: "Geschreven vóór de gegevens. Het verandert niet meer zodra het vastligt.",
            planOpen: "Een concept: het kan nog veranderen tot het vastligt.",
            question: "Vraag",
            measures: "Maten",
            primary: "Beslist",
            units: "Wat wordt onderzocht",
            target: "{n} gepland",
            exclusions: "Telt niet mee",
            analysis: "Analyse",
            stops: "Wanneer het stopt",
            outcomes: "Wat eruit kan komen",
            outcomesSummary: "Elk mogelijk resultaat en wat het zou betekenen, vastgelegd voordat iemand weet welk het wordt.",
            outcomeWhen: "Wanneer",
            outcomeMeans: "Betekenis",
            outcomeBears: "Voor de stelling",
            deviations: "Anders gedaan",
            gathered: "De gegevens",
            gatheredSpan: "Verzameld van {date} tot {text}.",
            gatheredSince: "Wordt verzameld sinds {date}.",
            gatheredCount: "{n} in de gegevens.",
            lost: "Niet in de gegevens",
            result: "Resultaat",
            resultOn: "Gemeld op {date}.",
            estimate: "Maat",
            cases: "Gevallen",
            range: "Marge",
            exploratory: "Gezien, maar niet gepland",
            gaps: "Hiaten",
            gapsSummary: "Wat niemand heeft onderzocht, voor zover dit onderzoek kon vinden.",
            became: "Nu een onderzoeksvraag",
            materials: "Gegevens en analyse",
            appraised: "De studies waarop het rust",
            appraisedSummary: "Elk zoals wij die lazen: bij wie, wat eruit kwam en wat dat niet kan dragen.",
            work: "Studie",
            compared: "Vergeleken",
            direction: "Uitkomst",
            directions: ["higher": "Hoger", "lower": "Lager", "noneShown": "Geen verschil aangetoond", "mixed": "Wisselend", "described": "Beschreven, niet vergeleken"],
            quoted: "In de eigen woorden",
            limits: "Beperkingen",
            funding: "Betaald door",
            followed: "Wat eruit volgde",
            closedBy: "Afgesloten door {name}, {date}.",
            stoppedBy: "Gestopt door {name}, {date}: {text}",
            enteredAs: "Vastgelegd als",
            weighedIn: "Opnieuw gewogen",
            practice: "Veranderd in de praktijk",
            revised: "Pagina herzien",
            opened: "Onderzoeksvraag geopend",
            nothing: "Er verandert niets",
            onThis: "Onderzoek hiernaar",
            onThisSummary: "Hoe we erachter proberen te komen."
        )
    }
}
