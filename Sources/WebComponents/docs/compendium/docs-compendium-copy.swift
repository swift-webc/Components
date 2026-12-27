import Foundation

public extension DocsCompendium {
    /// The words the derived parts use. `{n}`, `{name}`, `{model}`,
    /// `{title}`, `{date}` are filled in.
    struct Copy: Sendable {
        public var months: [String]
        public var article: String
        public var articleOn: String
        public var aboutRecord: String
        public var aboutRecordSummary: String
        public var relations: String
        public var relationsSummary: String
        public var articlesOnThis: String
        public var articlesOnThisSummary: String
        public var oneArticle: String
        public var manyArticles: String
        public var inTheFeed: String
        public var allOfThem: String
        public var noArticles: String
        public var aboutArticle: String
        public var aboutArticleSummary: String
        public var pins: String
        public var asOf: String
        public var changedSince: String
        public var writtenBy: String
        public var writtenByModel: String
        public var writtenByModelReviewed: String
        public var latest: String
        public var allEntries: String
        public var howRecordsRelate: String
        public var graphHint: String
        public var neighbourhood: String
        public var searchFeed: String
        public var kind: String
        public var subject: String
        public var written: String
        public var byPerson: String
        public var assisted: String
        public var byModel: String
        public var record: String
        public var showEverything: String
        public var entries: String
        public var entriesOf: String
        public var ai: String
        /// "an AI model", where a sentence names no model.
        public var aModel: String
        /// The title of a card for a piece with more than one AI role.
        public var aiAssisted: String
        public var reviewedBy: String
        public var notReviewed: String
        /// The label on the question mark that opens the explanation.
        public var howMade: String
        public var made: String
        public var madeSummary: String
        /// `AIRole` raw values to a short label and a sentence (`{name}`,
        /// `{model}`).
        public var aiRoles: [String: (label: String, sentence: String)]
        /// The name on a post nobody signed.
        public var unsigned: String
        /// Between the last two names: "A and B".
        public var and: String
        /// `Stage` raw values to words.
        public var stages: [String: String]
        /// Who decides, for one name and for more.
        public var decidesOne: String
        public var decidesMany: String
        public var lastRevised: String
        /// `Site.Revision.Kind` raw values to words.
        public var changes: [String: String]
        /// `Level` raw values to words, and the facet's name.
        public var level: String
        public var levels: [String: String]
        /// The words for inquiries and their entries.
        public var inquiries: InquiryCopy = .english
        /// The words for the home's blocks and the graph page.
        public var home: HomeCopy = .english

        public static let english = Copy(
            months: ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"],
            article: "Article",
            articleOn: "Article · {date}",
            aboutRecord: "About this record",
            aboutRecordSummary: "{kind}. Edited in place; its history is at the end of the page.",
            relations: "Relations",
            relationsSummary: "How this record ties to the others.",
            articlesOnThis: "Articles on this",
            articlesOnThisSummary: "Essays and readings that pin this record.",
            oneArticle: "One article: ",
            manyArticles: "{n} articles. Newest: ",
            inTheFeed: "In the feed",
            allOfThem: "All of them",
            noArticles: "No article pins this record yet.",
            aboutArticle: "About this article",
            aboutArticleSummary: "{by}, {date}. Not rewritten: what it pins may have moved on.",
            pins: "Pins",
            asOf: "as of {date}",
            changedSince: "{title} changed since.",
            writtenBy: "Written by {name}",
            writtenByModel: "Written by {model}, not reviewed by a person",
            writtenByModelReviewed: "Written by {model}, reviewed by {name}",
            latest: "Latest",
            allEntries: "All {n} entries, with filters →",
            howRecordsRelate: "How the records relate",
            graphHint: "An arrow runs from the record that declares a relation to its target; hover for which.",
            neighbourhood: "{title} and the records one relation away",
            searchFeed: "Search the feed...",
            kind: "Kind",
            subject: "Subject",
            written: "Written",
            byPerson: "By a person",
            assisted: "Assisted",
            byModel: "By a model",
            record: "Record",
            showEverything: "Show everything",
            entries: "{n} entries",
            entriesOf: "{n} of {total} entries",
            ai: "AI",
            aModel: "an AI model",
            aiAssisted: "Made with AI help",
            reviewedBy: "Reviewed by {name}.",
            notReviewed: "Not reviewed by a person.",
            howMade: "How this was made",
            made: "How this was made",
            madeSummary: "Who wrote it, and what an AI model did in it.",
            aiRoles: [
                "wording": ("Written out with AI", "The ideas and the framework are {name}'s own; {model} wrote them out as text."),
                "editing": ("Edited with AI", "{name} wrote this; {model} edited the text."),
                "sources": ("Sources with AI help", "{name} wrote this; {model} helped find and cite the sources."),
                "summary": ("AI summary", "This summarises someone else's work, made in whole or in part with {model}."),
                "authorship": ("Written by AI", "{model} wrote this, the reasoning as well as the words."),
                "translation": ("Translated with AI", "{model} translated this."),
            ],
            unsigned: "The editors",
            and: "and",
            stages: ["draft": "Draft", "proposed": "Proposed", "decided": "Decided", "superseded": "Superseded", "archived": "Archived", "reference": "Reference", "living": "Living"],
            decidesOne: "{name} decides",
            decidesMany: "{name} decide",
            lastRevised: "Last revised {date}",
            changes: ["published": "published", "revised": "revised", "updated": "updated", "corrected": "corrected", "expanded": "expanded", "commentary": "commentary"],
            level: "Level",
            levels: ["record": "Records", "inquiry": "Inquiries", "article": "Articles"]
        )

        public static let dutch = Copy(
            months: ["jan", "feb", "mrt", "apr", "mei", "jun", "jul", "aug", "sep", "okt", "nov", "dec"],
            article: "Artikel",
            articleOn: "Artikel · {date}",
            aboutRecord: "Over deze pagina",
            aboutRecordSummary: "{kind}. Wordt ter plekke bijgewerkt; de geschiedenis staat onderaan.",
            relations: "Relaties",
            relationsSummary: "Hoe deze pagina samenhangt met de andere.",
            articlesOnThis: "Artikelen hierover",
            articlesOnThisSummary: "Essays en lezingen die naar deze pagina verwijzen.",
            oneArticle: "Eén artikel: ",
            manyArticles: "{n} artikelen. Nieuwste: ",
            inTheFeed: "In het overzicht",
            allOfThem: "Allemaal",
            noArticles: "Nog geen artikel verwijst naar deze pagina.",
            aboutArticle: "Over dit artikel",
            aboutArticleSummary: "{by}, {date}. Wordt niet herschreven: waar het naar verwijst kan zijn veranderd.",
            pins: "Verwijst naar",
            asOf: "stand van {date}",
            changedSince: "{title} is sindsdien veranderd.",
            writtenBy: "Geschreven door {name}",
            writtenByModel: "Geschreven door {model}, niet door een mens nagekeken",
            writtenByModelReviewed: "Geschreven door {model}, nagekeken door {name}",
            latest: "Nieuw",
            allEntries: "Alle {n} wijzigingen, met filters →",
            howRecordsRelate: "Hoe de pagina's samenhangen",
            graphHint: "Een pijl loopt van de pagina die de relatie noemt naar het doel; beweeg erover voor welke.",
            neighbourhood: "{title} en de pagina's op één relatie afstand",
            searchFeed: "Zoek in het overzicht...",
            kind: "Soort",
            subject: "Onderwerp",
            written: "Geschreven",
            byPerson: "Door een mens",
            assisted: "Met hulp",
            byModel: "Door een model",
            record: "Pagina",
            showEverything: "Toon alles",
            entries: "{n} wijzigingen",
            entriesOf: "{n} van {total} wijzigingen",
            ai: "AI",
            aModel: "een AI-model",
            aiAssisted: "Met hulp van AI gemaakt",
            reviewedBy: "Nagekeken door {name}.",
            notReviewed: "Niet door een mens nagekeken.",
            howMade: "Hoe dit is gemaakt",
            made: "Totstandkoming",
            madeSummary: "Wie het schreef, en wat een AI-model erin heeft gedaan.",
            aiRoles: [
                "wording": ("Uitgeschreven met AI", "De ideeën en het kader zijn van {name} zelf; {model} heeft ze uitgeschreven tot tekst."),
                "editing": ("Geredigeerd met AI", "{name} schreef dit; {model} heeft de tekst geredigeerd."),
                "sources": ("Bronnen met hulp van AI", "{name} schreef dit; {model} hielp bij het zoeken en aanhalen van bronnen."),
                "summary": ("AI-samenvatting", "Dit vat het werk van een ander samen, geheel of gedeeltelijk gemaakt met {model}."),
                "authorship": ("Geschreven door AI", "{model} schreef dit, de redenering én de woorden."),
                "translation": ("Vertaald met AI", "{model} heeft dit vertaald."),
            ],
            unsigned: "De redactie",
            and: "en",
            stages: ["draft": "Concept", "proposed": "Voorgesteld", "decided": "Besloten", "superseded": "Vervangen", "archived": "Gearchiveerd", "reference": "Naslag", "living": "Bijgehouden"],
            decidesOne: "{name} beslist",
            decidesMany: "{name} beslissen",
            lastRevised: "Laatst herzien {date}",
            changes: ["published": "gepubliceerd", "revised": "herzien", "updated": "bijgewerkt", "corrected": "gecorrigeerd", "expanded": "aangevuld", "commentary": "commentaar"],
            level: "Niveau",
            levels: ["record": "Pagina's", "inquiry": "Onderzoeksvragen", "article": "Artikelen"],
            inquiries: .dutch,
            home: .dutch
        )

        func filled(
            _ template: String,
            _ values: [String: String]
        ) -> String {
            values.reduce(template) { $0.replacingOccurrences(of: "{\($1.key)}", with: $1.value) }
        }
    }
}
