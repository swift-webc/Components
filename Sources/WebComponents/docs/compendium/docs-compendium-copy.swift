import Foundation
import Provenance

public extension DocsCompendium {
    /// The words the derived parts use. `{n}`, `{name}`, `{model}`,
    /// `{title}`, `{date}` are filled in.
    struct Copy: Sendable {
        /// The language `Authorship` writes its lines in.
        public var language: Provenance.Language
        public var months: [String]
        public var article: String
        public var articleOn: String
        /// After `articleOn` once the article has an update.
        public var articleUpdated: String
        /// The updates' section, and one update's heading by kind.
        public var updates: String
        public var updatesSummary: String
        public var update: String
        public var correction: String
        /// At the top, when an update changes the conclusion.
        public var concludesOtherwise: String
        public var toUpdate: String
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
        /// The label on the question mark that opens the card, and the
        /// card's title.
        public var howMade: String
        /// The card's link to the page that explains the labels.
        public var whatThisMeans: String
        /// The explainer's counts: pages of a kind (`{n}`), one, and none;
        /// pages of which AI's part is unknown.
        public var pagesOfKind: String
        public var onePageOfKind: String
        public var noPagesOfKind: String
        public var unknownHelp: String
        public var unknownHelpOne: String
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
        public var claims: ClaimCopy = .english
        public var studies: StudyCopy = .english
        /// The words for the home's blocks and the graph page.
        public var home: HomeCopy = .english
        public var index: IndexCopy = .english

        public static let english = Copy(
            language: .english,
            months: ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"],
            article: "Article",
            articleOn: "Article · {date}",
            articleUpdated: " · updated {date}",
            updates: "Updates",
            updatesSummary: "Added after publication; the text above is as it was published, corrections aside.",
            update: "Update, {date}",
            correction: "Correction, {date}",
            concludesOtherwise: "The conclusion changed on {date}.",
            toUpdate: "Read the update",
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
            aboutArticleSummary: "{by}, {date}. Not rewritten: later additions are dated, and what it pins may have moved on.",
            pins: "Pins",
            asOf: "as of {date}",
            changedSince: "{title} changed since.",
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
            howMade: "How this was made",
            whatThisMeans: "What this means",
            pagesOfKind: "{n} pages: ",
            onePageOfKind: "One page: ",
            noPagesOfKind: "No page now.",
            unknownHelp: "Of {n} pages it is not recorded whether AI helped.",
            unknownHelpOne: "Of one page it is not recorded whether AI helped.",
            unsigned: "The editors",
            and: "and",
            stages: ["draft": "Draft", "proposed": "Proposed", "decided": "Decided", "superseded": "Superseded", "archived": "Archived", "reference": "Reference", "living": "Living"],
            decidesOne: "{name} decides",
            decidesMany: "{name} decide",
            lastRevised: "Last revised {date}",
            changes: ["published": "published", "revised": "revised", "updated": "updated", "corrected": "corrected", "expanded": "expanded", "commentary": "commentary"],
            level: "Level",
            levels: ["record": "Records", "inquiry": "Inquiries", "claim": "Claims", "study": "Studies", "article": "Articles"]
        )

        public static let dutch = Copy(
            language: .dutch,
            months: ["jan", "feb", "mrt", "apr", "mei", "jun", "jul", "aug", "sep", "okt", "nov", "dec"],
            article: "Artikel",
            articleOn: "Artikel · {date}",
            articleUpdated: " · bijgewerkt {date}",
            updates: "Updates",
            updatesSummary: "Toegevoegd na publicatie; de tekst hierboven is zoals die verscheen, op correcties na.",
            update: "Update, {date}",
            correction: "Correctie, {date}",
            concludesOtherwise: "De conclusie is veranderd op {date}.",
            toUpdate: "Lees de update",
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
            aboutArticleSummary: "{by}, {date}. Wordt niet herschreven: latere toevoegingen staan er met datum bij, en waar het naar verwijst kan zijn veranderd.",
            pins: "Verwijst naar",
            asOf: "stand van {date}",
            changedSince: "{title} is sindsdien veranderd.",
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
            howMade: "Hoe dit is gemaakt",
            whatThisMeans: "Wat dit betekent",
            pagesOfKind: "{n} pagina's: ",
            onePageOfKind: "Eén pagina: ",
            noPagesOfKind: "Nu geen pagina.",
            unknownHelp: "Van {n} pagina's is niet vastgelegd of AI hielp.",
            unknownHelpOne: "Van één pagina is niet vastgelegd of AI hielp.",
            unsigned: "De redactie",
            and: "en",
            stages: ["draft": "Concept", "proposed": "Voorgesteld", "decided": "Besloten", "superseded": "Vervangen", "archived": "Gearchiveerd", "reference": "Naslag", "living": "Bijgehouden"],
            decidesOne: "{name} beslist",
            decidesMany: "{name} beslissen",
            lastRevised: "Laatst herzien {date}",
            changes: ["published": "gepubliceerd", "revised": "herzien", "updated": "bijgewerkt", "corrected": "gecorrigeerd", "expanded": "aangevuld", "commentary": "commentaar"],
            level: "Niveau",
            levels: ["record": "Pagina's", "inquiry": "Onderzoeksvragen", "claim": "Stellingen", "study": "Onderzoeken", "article": "Artikelen"],
            inquiries: .dutch,
            claims: .dutch,
            studies: .dutch,
            home: .dutch,
            index: .dutch
        )

        func filled(
            _ template: String,
            _ values: [String: String]
        ) -> String {
            values.reduce(template) { $0.replacingOccurrences(of: "{\($1.key)}", with: $1.value) }
        }
    }
}
