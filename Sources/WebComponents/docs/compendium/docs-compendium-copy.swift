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
        public var writtenWith: String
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
        /// The name on a post nobody signed.
        public var unsigned: String
        /// Between the last two names: "A and B".
        public var and: String
        /// `DocsArticleHistoryKind` raw values to words.
        public var changes: [String: String]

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
            writtenWith: "Written by {name} with {model}",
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
            unsigned: "The editors",
            and: "and",
            changes: ["published": "published", "revised": "revised", "updated": "updated", "corrected": "corrected", "expanded": "expanded", "commentary": "commentary"]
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
            writtenWith: "Geschreven door {name} met {model}",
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
            unsigned: "De redactie",
            and: "en",
            changes: ["published": "gepubliceerd", "revised": "herzien", "updated": "bijgewerkt", "corrected": "gecorrigeerd", "expanded": "aangevuld", "commentary": "commentaar"]
        )

        func filled(
            _ template: String,
            _ values: [String: String]
        ) -> String {
            values.reduce(template) { $0.replacingOccurrences(of: "{\($1.key)}", with: $1.value) }
        }
    }
}
