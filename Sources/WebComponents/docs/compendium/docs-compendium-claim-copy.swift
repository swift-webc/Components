public extension DocsCompendium {
    /// The words for claims. `{n}`, `{name}`, `{date}`, `{text}` are filled in.
    struct ClaimCopy: Sendable {
        public var claim: String
        /// By `Verdict`, `Expectation`, `Reconciliation.Outcome.id` and
        /// `Bearing`.
        public var verdicts: [String: String]
        public var expectations: [String: String]
        public var outcomes: [String: String]
        /// As a heading over the evidence.
        public var sides: [String: String]
        /// As a chip or label on one entry.
        public var bearings: [String: String]
        public var emptySides: [String: String]

        // the feed
        public var stated: String
        public var weighed: String

        // the top
        public var verdict: String
        public var notWeighed: String
        public var disagrees: String
        public var outdated: String
        public var toReconciliation: String
        public var settledBy: String
        public var earlier: String

        // the profile
        public var profile: String
        public var expected: String
        public var expectedUnknown: String
        public var refutedBy: String
        public var statedOn: String
        public var statedBy: String
        public var evidence: String

        // the page
        public var why: String
        public var whySummary: String
        public var answers: String
        public var reconciliation: String
        public var reconciliationSummary: String
        public var weighs: String
        public var board: String
        public var boardSummary: String
        public var log: String
        public var logSummary: String
        public var onThis: String
        public var onThisSummary: String
        public var expectedAnswers: String
        public var expectedAnswersSummary: String
        public var toClaim: String

        // the home and the graph
        public var settled: String
        public var nothingSettled: String
        public var linkProposes: String

        public static let english = ClaimCopy(
            claim: "Claim",
            verdicts: ["undetermined": "Undetermined", "contested": "Contested", "supported": "Supported", "refuted": "Refuted"],
            expectations: ["plausible": "Plausible", "implausible": "Implausible"],
            outcomes: ["supported": "Supported", "refuted": "Refuted", "narrowed": "Supported, in a narrower form", "unresolved": "Unresolved"],
            sides: ["supports": "For", "contradicts": "Against", "qualifies": "Nuances", "context": "Context"],
            bearings: ["supports": "Supports", "contradicts": "Contradicts", "qualifies": "Qualifies", "context": "Context for"],
            emptySides: ["supports": "Nothing recorded for it.", "contradicts": "Nothing recorded against it."],
            stated: "stated a claim",
            weighed: "weighed a claim",
            verdict: "Verdict",
            notWeighed: "Nobody has weighed the evidence yet.",
            disagrees: "The evidence points both ways, and nobody has reconciled it yet.",
            outdated: "Out of date: {n} newer, not weighed.",
            toReconciliation: "Read how it was weighed ↓",
            settledBy: "What would settle it: {text}",
            earlier: "It used to say: {text}",
            profile: "Claim profile",
            expected: "Expected",
            expectedUnknown: "No expectation recorded",
            refutedBy: "Refuted if",
            statedOn: "Stated",
            statedBy: "Stated by",
            evidence: "Evidence",
            why: "Why it matters",
            whySummary: "What depends on it, and what it is about.",
            answers: "Expected answer to",
            reconciliation: "Reconciliation",
            reconciliationSummary: "The evidence weighed together, newest first. It gives the verdict once a person has assessed it.",
            weighs: "Weighs",
            board: "For and against",
            boardSummary: "How each piece bears on the claim. The number on a side decides nothing; what each rests on does.",
            log: "Evidence in full",
            logSummary: "Oldest first. An entry is a draft until a person has assessed it.",
            onThis: "Claims on this",
            onThisSummary: "What we hold to be so about this, and how it stands.",
            expectedAnswers: "Expected answers",
            expectedAnswersSummary: "Claims that would answer this, each with its own evidence.",
            toClaim: "Read the claim that answers it →",
            settled: "Settled",
            nothingSettled: "Nothing has been settled yet.",
            linkProposes: "expected answer to"
        )

        public static let dutch = ClaimCopy(
            claim: "Stelling",
            verdicts: ["undetermined": "Onbeslist", "contested": "Betwist", "supported": "Ondersteund", "refuted": "Weerlegd"],
            expectations: ["plausible": "Aannemelijk", "implausible": "Onaannemelijk"],
            outcomes: ["supported": "Ondersteund", "refuted": "Weerlegd", "narrowed": "Ondersteund, in beperktere vorm", "unresolved": "Niet opgelost"],
            sides: ["supports": "Voor", "contradicts": "Tegen", "qualifies": "Nuances", "context": "Context"],
            bearings: ["supports": "Ondersteunt", "contradicts": "Spreekt tegen", "qualifies": "Nuanceert", "context": "Context bij"],
            emptySides: ["supports": "Nog niets voor vastgelegd.", "contradicts": "Nog niets tegen vastgelegd."],
            stated: "legde een stelling voor",
            weighed: "woog een stelling",
            verdict: "Oordeel",
            notWeighed: "Nog niemand heeft het bewijs gewogen.",
            disagrees: "Het bewijs wijst beide kanten op, en nog niemand heeft het gewogen.",
            outdated: "Verouderd: {n} nieuwer, niet meegewogen.",
            toReconciliation: "Lees hoe het is gewogen ↓",
            settledBy: "Wat het zou beslissen: {text}",
            earlier: "Eerder stond er: {text}",
            profile: "Profiel van de stelling",
            expected: "Verwacht",
            expectedUnknown: "Geen verwachting vastgelegd",
            refutedBy: "Weerlegd als",
            statedOn: "Voorgelegd",
            statedBy: "Voorgelegd door",
            evidence: "Bewijs",
            why: "Waarom het uitmaakt",
            whySummary: "Wat ervan afhangt, en waar ze over gaat.",
            answers: "Verwacht antwoord op",
            reconciliation: "Weging",
            reconciliationSummary: "Het bewijs samen gewogen, nieuwste eerst. Ze geeft het oordeel zodra iemand haar heeft beoordeeld.",
            weighs: "Weegt",
            board: "Voor en tegen",
            boardSummary: "Hoe elk stuk zich tot de stelling verhoudt. Het aantal aan een kant beslist niets; waar elk stuk op rust wel.",
            log: "Het bewijs voluit",
            logSummary: "Oudste eerst. Een bijdrage is een concept tot iemand haar heeft beoordeeld.",
            onThis: "Stellingen hierover",
            onThisSummary: "Wat we hierover voor waar houden, en hoe het ervoor staat.",
            expectedAnswers: "Verwachte antwoorden",
            expectedAnswersSummary: "Stellingen die dit zouden beantwoorden, elk met eigen bewijs.",
            toClaim: "Lees de stelling die haar beantwoordt →",
            settled: "Beslist",
            nothingSettled: "Er is nog niets beslist.",
            linkProposes: "verwacht antwoord op"
        )
    }
}
