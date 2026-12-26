import Foundation
import Constructors
import HTML
import Primitives

// Questions and notes: a log beside the canon and the articles.
//
// A record states what we hold; an article argues at a date; a question is
// something we do not know yet. Its page is a log of notes, each dated and
// signed, each a draft until a person has assessed it. A note may hang on
// several questions; a question may come out of another question or out of
// a note on one. An article names the questions it answers, and may only
// rest on assessed notes.

public extension DocsCompendium {
    /// The feed's facet values for questions and notes.
    static let questionKind = "question"
    static let noteKind = "note"

    struct Question: Sendable {
        public enum State: String, CaseIterable, Sendable {
            case open
            /// An article answers it, or `closing` says how it ended.
            case answered
            /// Not pursued; `closing` says why.
            case dropped
            /// Replaced by the questions that came out of it.
            case split
        }

        public let id: String
        /// The question itself is the page's title.
        public let page: Site.Page
        public let why: String?
        public let opened: Day
        public let by: Provenance
        public let state: State
        /// How it ended, in a sentence, for a state other than open.
        public let closing: String?
        public let subjects: [Subject]
        /// The records it is about, by id.
        public let about: [String]
        /// What it came out of: ids of questions, or of notes.
        public let from: [String]
        /// The builds it exists in; its notes may be narrower still.
        public let visibility: Set<BuildEnvironment>

        public init(
            id: String,
            page: Site.Page,
            why: String? = nil,
            opened: Day,
            by: Provenance,
            state: State = .open,
            closing: String? = nil,
            subjects: [Subject] = [],
            about: [String] = [],
            from: [String] = [],
            visibility: Set<BuildEnvironment> = DocsVisibility.live
        ) {
            self.id = id
            self.page = page
            self.why = why
            self.opened = opened
            self.by = by
            self.state = state
            self.closing = closing
            self.subjects = subjects
            self.about = about
            self.from = from
            self.visibility = visibility
        }

        public var title: String {
            page.title
        }
    }

    /// A person's verdict on a note: that they read it against what it
    /// rests on and it stands.
    struct Assessment: Sendable {
        public let by: String
        public let day: Day

        public init(
            by: String,
            _ day: Day
        ) {
            self.by = by
            self.day = day
        }
    }

    struct Note: Sendable {
        public enum Kind: String, CaseIterable, Sendable {
            /// What a source says.
            case reading
            /// What we make of it.
            case interpretation
            /// Seen in practice.
            case observation
            case objection
            /// A proposed answer.
            case answer
        }

        public let id: String
        public let day: Day
        public let kind: Kind
        public let provenance: Provenance
        /// Paragraphs.
        public let text: [String]
        /// The questions it hangs on, by id; the first is where its feed
        /// post leads.
        public let questions: [String]
        /// The records (sources, topics) it rests on.
        public let rests: [Pin]
        /// Nil until a person has assessed it: a draft.
        public let assessed: Assessment?
        public let visibility: Set<BuildEnvironment>

        public init(
            id: String,
            _ day: Day,
            _ kind: Kind,
            by provenance: Provenance,
            on questions: [String],
            rests: [Pin] = [],
            assessed: Assessment? = nil,
            visibility: Set<BuildEnvironment> = DocsVisibility.live,
            _ text: [String]
        ) {
            self.id = id
            self.day = day
            self.kind = kind
            self.provenance = provenance
            self.text = text
            self.questions = questions
            self.rests = rests
            self.assessed = assessed
            self.visibility = visibility
        }
    }

    /// The words for questions and notes. `{n}`, `{name}`, `{date}` are
    /// filled in.
    struct QuestionCopy: Sendable {
        public var question: String
        public var note: String
        public var states: [String: String]
        public var kinds: [String: String]
        public var asked: String
        public var noted: String
        public var opened: String
        public var oneNote: String
        public var manyNotes: String
        public var unassessed: String
        public var about: String
        public var aboutSummary: String
        public var cameFrom: String
        public var viaNote: String
        public var concerns: String
        public var notes: String
        public var notesSummary: String
        public var noNotes: String
        public var noNotesSummary: String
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
        public var linkPins: String
        public var linkAnswers: String
        public var linkConcerns: String
        public var linkFrom: String
        public var linkFromNote: String
        public var answersQuestion: String

        public static let english = QuestionCopy(
            question: "Question",
            note: "Note",
            states: ["open": "Open", "answered": "Answered", "dropped": "Dropped", "split": "Split"],
            kinds: ["reading": "Reading of a source", "interpretation": "Interpretation", "observation": "Observation", "objection": "Objection", "answer": "Proposed answer"],
            asked: "asked",
            noted: "added a note",
            opened: "Opened {date} by {name}",
            oneNote: "One note",
            manyNotes: "{n} notes",
            unassessed: "{n} not assessed",
            about: "About this question",
            aboutSummary: "A question is a log, not a write-up: notes in order, each signed. A write-up may rest only on notes a person has assessed.",
            cameFrom: "Came out of",
            viaNote: "a note on",
            concerns: "Concerns",
            notes: "Notes",
            notesSummary: "Oldest first.",
            noNotes: "No notes yet",
            noNotesSummary: "Nothing has been added to this question.",
            assessed: "Assessed by {name}, {date}",
            notAssessed: "Not assessed",
            restsOn: "Rests on",
            alsoOn: "Also on",
            outcome: "Where it went",
            outcomeSummary: "What came out of this question, and where it was used.",
            ledTo: "Led to",
            usedIn: "Used in",
            nothingYet: "Nothing has come of it yet.",
            onThis: "Questions on this",
            onThisSummary: "What we are still asking about this.",
            linkPins: "pins",
            linkAnswers: "answers",
            linkConcerns: "concerns",
            linkFrom: "came out of",
            linkFromNote: "came out of a note on",
            answersQuestion: "Answers"
        )

        public static let dutch = QuestionCopy(
            question: "Vraag",
            note: "Notitie",
            states: ["open": "Open", "answered": "Beantwoord", "dropped": "Losgelaten", "split": "Gesplitst"],
            kinds: ["reading": "Lezing van een bron", "interpretation": "Interpretatie", "observation": "Waarneming", "objection": "Tegenwerping", "answer": "Voorgesteld antwoord"],
            asked: "stelde een vraag",
            noted: "voegde een notitie toe",
            opened: "Gesteld op {date} door {name}",
            oneNote: "Eén notitie",
            manyNotes: "{n} notities",
            unassessed: "{n} niet beoordeeld",
            about: "Over deze vraag",
            aboutSummary: "Een vraag is een logboek, geen uitwerking: notities op volgorde, elk ondertekend. Een uitwerking mag alleen rusten op notities die iemand heeft beoordeeld.",
            cameFrom: "Komt voort uit",
            viaNote: "een notitie bij",
            concerns: "Gaat over",
            notes: "Notities",
            notesSummary: "Oudste eerst.",
            noNotes: "Nog geen notities",
            noNotesSummary: "Er is nog niets aan deze vraag toegevoegd.",
            assessed: "Beoordeeld door {name}, {date}",
            notAssessed: "Niet beoordeeld",
            restsOn: "Rust op",
            alsoOn: "Ook bij",
            outcome: "Waar het heen ging",
            outcomeSummary: "Wat uit deze vraag voortkwam, en waar ze is gebruikt.",
            ledTo: "Leidde tot",
            usedIn: "Gebruikt in",
            nothingYet: "Er is nog niets uit voortgekomen.",
            onThis: "Vragen hierover",
            onThisSummary: "Wat we hierover nog uitzoeken.",
            linkPins: "rust op",
            linkAnswers: "beantwoordt",
            linkConcerns: "gaat over",
            linkFrom: "komt voort uit",
            linkFromNote: "komt voort uit een notitie bij",
            answersQuestion: "Beantwoordt"
        )
    }
}

// MARK: - Derived

public extension DocsCompendium {
    func question(
        _ id: String
    ) -> Question? {
        questions.first { $0.id == id }
    }

    func note(
        _ id: String
    ) -> Note? {
        notes.first { $0.id == id }
    }

    /// A question's notes, oldest first.
    func notes(
        on id: String
    ) -> [Note] {
        notes.enumerated().filter { $0.element.questions.contains(id) }
            .sorted { $0.element.day != $1.element.day ? $0.element.day < $1.element.day : $0.offset < $1.offset }
            .map(\.element)
    }

    /// The questions about a record, open ones first.
    func questions(
        about id: String
    ) -> [Question] {
        let asked = questions.filter { $0.about.contains(id) }
        return asked.filter { $0.state == .open } + asked.filter { $0.state != .open }
    }

    /// The questions that came out of this one or out of a note on it.
    func followUps(
        of question: Question
    ) -> [Question] {
        let notes = Set(notes(on: question.id).map(\.id))
        return questions.filter { other in
            other.id != question.id && other.from.contains { $0 == question.id || notes.contains($0) }
        }
    }

    /// The articles that answer a question, newest first.
    func articles(
        answering id: String
    ) -> [Article] {
        articles.filter { $0.answers.contains(id) }.sorted { $0.day > $1.day }
    }

    /// What exists in a build: questions and notes outside it are gone,
    /// and so is every mention of them.
    func visible(
        in environment: BuildEnvironment
    ) -> DocsCompendium {
        let kept = questions.filter { $0.visibility.contains(environment) }
        let ids = Set(kept.map(\.id))
        let notes = notes.filter { note in
            note.visibility.contains(environment) && note.questions.contains { ids.contains($0) }
        }.map { note in
            Note(
                id: note.id,
                note.day,
                note.kind,
                by: note.provenance,
                on: note.questions.filter { ids.contains($0) },
                rests: note.rests,
                assessed: note.assessed,
                visibility: note.visibility,
                note.text
            )
        }
        let origins = ids.union(notes.map(\.id))
        return DocsCompendium(
            records: records,
            articles: articles.map { article in
                Article(
                    id: article.id,
                    page: article.page,
                    day: article.day,
                    provenance: article.provenance,
                    subjects: article.subjects,
                    pins: article.pins,
                    answers: article.answers.filter { ids.contains($0) },
                    comment: article.comment,
                    sections: article.sections
                )
            },
            notices: notices,
            questions: kept.map { question in
                Question(
                    id: question.id,
                    page: question.page,
                    why: question.why,
                    opened: question.opened,
                    by: question.by,
                    state: question.state,
                    closing: question.closing,
                    subjects: question.subjects,
                    about: question.about,
                    from: question.from.filter { origins.contains($0) },
                    visibility: question.visibility
                )
            },
            notes: notes
        )
    }

    /// A post per question asked and per note added.
    internal var questionEntries: [FeedEntry] {
        var entries: [FeedEntry] = []
        for question in questions {
            entries.append(
                FeedEntry(
                    day: question.opened,
                    change: .published,
                    kind: Self.questionKind,
                    recordKind: nil,
                    title: question.title,
                    href: question.page.href,
                    text: question.why ?? question.page.summary ?? "",
                    comment: nil,
                    summary: nil,
                    by: [question.by.author],
                    release: nil,
                    subjects: question.subjects,
                    records: [question.id] + question.about,
                    provenance: question.by.id
                )
            )
        }
        for note in notes {
            guard let question = note.questions.compactMap({ self.question($0) }).first else { continue }
            entries.append(
                FeedEntry(
                    day: note.day,
                    change: .commentary,
                    kind: Self.noteKind,
                    recordKind: nil,
                    title: question.title,
                    href: "\(question.page.href)#\(note.id)",
                    text: note.text.first ?? "",
                    comment: nil,
                    summary: nil,
                    by: [note.provenance.author],
                    release: nil,
                    subjects: question.subjects,
                    records: note.questions + note.rests.map(\.record),
                    provenance: note.provenance.id,
                    draft: note.assessed == nil
                )
            )
        }
        return entries
    }

    internal var questionDiagnostics: [String] {
        var problems: [String] = []
        var seen: Set<String> = Set(records.map(\.id) + articles.map(\.id) + questions.map(\.id))
        for note in notes where !seen.insert(note.id).inserted {
            problems.append("duplicate id \(note.id)")
        }
        for question in questions {
            for record in question.about where self.record(record) == nil {
                problems.append("\(question.id): about unknown record \(record)")
            }
            for origin in question.from {
                if origin == question.id {
                    problems.append("\(question.id): came out of itself")
                } else if self.question(origin) == nil, note(origin) == nil {
                    problems.append("\(question.id): came out of unknown \(origin)")
                }
            }
            if question.state != .open, question.closing == nil, articles(answering: question.id).isEmpty {
                problems.append("\(question.id): \(question.state.rawValue) without a closing sentence or an article that answers it")
            }
            if question.state == .split, followUps(of: question).isEmpty {
                problems.append("\(question.id): split, but no question came out of it")
            }
        }
        // a line of inquiry never leads back to where it started (a note
        // may hang on the question it gave rise to as well: that is not
        // the question coming out of itself)
        func parents(
            _ question: Question
        ) -> [String] {
            question.from.flatMap { origin in
                self.question(origin) != nil ? [origin] : (note(origin)?.questions.filter { $0 != question.id } ?? [])
            }
        }
        for question in questions {
            var reached: Set<String> = []
            var next = parents(question)
            while let id = next.popLast() {
                guard reached.insert(id).inserted else { continue }
                if id == question.id {
                    problems.append("\(question.id): its line of inquiry leads back to itself")
                    break
                }
                next += self.question(id).map(parents) ?? []
            }
        }
        for note in notes {
            if note.questions.isEmpty {
                problems.append("\(note.id): on no question")
            }
            if note.text.isEmpty {
                problems.append("\(note.id): no text")
            }
            for id in note.questions where self.question(id) == nil {
                problems.append("\(note.id): on unknown question \(id)")
            }
            for pin in note.rests {
                guard let record = self.record(pin.record) else {
                    problems.append("\(note.id): rests on unknown record \(pin.record)")
                    continue
                }
                if let day = pin.at, !record.revisions.contains(where: { $0.day == day }) {
                    problems.append("\(note.id): rests on \(pin.record) at \(day.iso), which is not one of its revisions")
                }
            }
            if let assessed = note.assessed {
                if assessed.day < note.day {
                    problems.append("\(note.id): assessed before it was written")
                }
                if note.provenance.person == nil, assessed.by.isEmpty {
                    problems.append("\(note.id): assessed by nobody")
                }
            }
        }
        for article in articles {
            for id in article.answers {
                guard self.question(id) != nil else {
                    problems.append("\(article.id): answers unknown question \(id)")
                    continue
                }
                if !notes(on: id).contains(where: { $0.assessed != nil }) {
                    problems.append("\(article.id): answers \(id), which has no assessed note to rest on")
                }
            }
        }
        return problems
    }
}

// MARK: - Pages

public extension DocsCompendium {
    /// A question as a chapter: where it stands, why it is asked, its
    /// notes in order, and where it went.
    func chapter(
        _ question: Question,
        _ presentation: Presentation = .init()
    ) -> DocsCategory {
        let copy = presentation.copy
        let words = copy.questions
        let notes = notes(on: question.id)
        return DocsCategory(
            id: question.id,
            label: question.title,
            subtitle: "\(words.question) · \(words.states[question.state.rawValue] ?? question.state.rawValue)",
            description: question.page.summary ?? question.why ?? "",
            href: question.page.href,
            notice: { [Self.standing(question, notes: notes, copy)] },
            sections: [
                about(question, presentation),
                DocsSection(
                    id: "notes",
                    title: words.notes,
                    summary: words.notesSummary,
                    items: notes.isEmpty
                        ? [DocsItem(id: "no-notes", title: words.noNotes, summary: words.noNotesSummary)]
                        : notes.map { item($0, on: question, copy) }
                ),
                outcome(question, presentation),
            ],
            visibility: question.visibility
        )
    }

    /// Where the question stands, on one line.
    static func standing(
        _ question: Question,
        notes: [Note],
        _ copy: Copy = .english
    ) -> any HTMLNode {
        let words = copy.questions
        let drafts = notes.filter { $0.assessed == nil }.count
        return HTML.p(["class": "wc-docs-standing"]) {
            HTML.span(["class": "wc-docs-tag wc-docs-tag--question-\(question.state.rawValue)"]) { HTML.text(words.states[question.state.rawValue] ?? question.state.rawValue) }
            HTML.span { HTML.text(copy.filled(words.opened, ["date": question.opened.label(copy), "name": question.by.author])) }
            if !notes.isEmpty {
                HTML.span { HTML.text(notes.count == 1 ? words.oneNote : copy.filled(words.manyNotes, ["n": "\(notes.count)"])) }
            }
            if drafts > 0 {
                HTML.span(["class": "wc-docs-tag wc-docs-tag--draft"]) { HTML.text(copy.filled(words.unassessed, ["n": "\(drafts)"])) }
            }
        }
    }

    internal static func linked(
        _ label: String,
        _ title: String,
        _ href: String,
        tag: String? = nil,
        note: String? = nil
    ) -> any HTMLNode {
        HTML.li {
            HTML.span(["class": "wc-docs-meta__label"]) { HTML.text(label + " ") }
            HTML.a(href) { HTML.text(title) }
            if let tag {
                HTML.text(" ")
                HTML.span(["class": "wc-docs-tag"]) { HTML.text(tag) }
            }
            if let note {
                HTML.span(["class": "wc-docs-note"]) { HTML.text(" " + note) }
            }
        }
    }

    internal func about(
        _ question: Question,
        _ presentation: Presentation
    ) -> DocsSection {
        let compendium = self
        let copy = presentation.copy
        let words = copy.questions
        let why = question.why
        let by = question.by
        let from = question.from
        let about = question.about
        let id = question.id
        return DocsSection.structural(
            id: "about-this-question",
            items: [
                DocsItem(
                    id: "asked",
                    title: words.about,
                    summary: words.aboutSummary,
                    body: {
                        (why.map { why in [HTML.p { HTML.text(why) }] } ?? []) + [
                            Self.made(by, copy),
                            HTML.ul(["class": "wc-docs-meta"]) {
                                for origin in from {
                                    if let parent = compendium.question(origin) {
                                        Self.linked(words.cameFrom, parent.title, parent.page.href, tag: words.states[parent.state.rawValue])
                                    } else if let note = compendium.note(origin) {
                                        for parent in note.questions.filter({ $0 != id }).compactMap({ compendium.question($0) }) {
                                            Self.linked("\(words.cameFrom) \(words.viaNote)", parent.title, "\(parent.page.href)#\(note.id)", note: "\(note.provenance.author), \(note.day.label(copy))")
                                        }
                                    }
                                }
                                for record in about.compactMap({ compendium.record($0) }) {
                                    Self.linked(words.concerns, record.title, record.page.href, tag: record.kind.label)
                                }
                            },
                        ]
                    }
                ),
            ]
        )
    }

    /// A note as an item of its question's page: its own anchor, who
    /// wrote it and whether it was assessed, its text, what it rests on.
    internal func item(
        _ note: Note,
        on question: Question,
        _ copy: Copy
    ) -> DocsItem {
        let compendium = self
        let words = copy.questions
        let verdict = note.assessed.map { copy.filled(words.assessed, ["name": $0.by, "date": $0.day.label(copy)]) } ?? words.notAssessed
        let others = note.questions.filter { $0 != question.id }.compactMap { self.question($0) }
        let provenance = note.provenance
        let text = note.text
        let rests = note.rests
        let draft = note.assessed == nil
        return DocsItem(
            id: note.id,
            title: "\(words.kinds[note.kind.rawValue] ?? note.kind.rawValue) · \(note.day.label(copy))",
            summary: "\(note.provenance.label(copy)). \(verdict).",
            visibility: note.visibility,
            notice: {
                draft ? [HTML.p(["class": "wc-docs-standing"]) { HTML.span(["class": "wc-docs-tag wc-docs-tag--draft"]) { HTML.text(words.notAssessed) } }] : []
            },
            body: {
                text.map { paragraph in HTML.p { HTML.text(paragraph) } } + [
                    Self.made(provenance, copy),
                    HTML.ul(["class": "wc-docs-meta"]) {
                        for pin in rests {
                            if let record = compendium.record(pin.record) {
                                Self.linked(words.restsOn, record.title, record.page.href, tag: record.kind.label, note: pin.at.map { copy.filled(copy.asOf, ["date": $0.label(copy)]) })
                            }
                        }
                        for other in others {
                            Self.linked(words.alsoOn, other.title, other.page.href, tag: words.states[other.state.rawValue])
                        }
                    },
                ]
            }
        )
    }

    internal func outcome(
        _ question: Question,
        _ presentation: Presentation
    ) -> DocsSection {
        let compendium = self
        let copy = presentation.copy
        let words = copy.questions
        let followUps = followUps(of: question)
        let used = articles(answering: question.id)
        let closing = question.closing
        let id = question.id
        let title = question.title
        return DocsSection.structural(
            id: "where-it-went",
            items: [
                DocsItem(
                    id: "outcome",
                    title: words.outcome,
                    summary: words.outcomeSummary,
                    body: {
                        (closing.map { closing in [HTML.p { HTML.text(closing) }] } ?? [])
                            + (closing == nil && followUps.isEmpty && used.isEmpty ? [HTML.p { HTML.text(words.nothingYet) }] : [])
                            + [
                                HTML.ul(["class": "wc-docs-meta"]) {
                                    for other in followUps {
                                        Self.linked(words.ledTo, other.title, other.page.href, tag: words.states[other.state.rawValue])
                                    }
                                    for article in used {
                                        Self.linked(words.usedIn, article.page.title, article.page.href, tag: copy.article, note: article.day.label(copy))
                                    }
                                },
                                compendium.neighbourhood(of: id).flatMap {
                                    GraphFigure.figure($0, kinds: compendium.kinds, focus: id, label: copy.filled(copy.neighbourhood, ["title": title]), copy: copy)
                                } ?? HTML.blank(),
                            ]
                    }
                ),
            ]
        )
    }

    /// For a record's derived section: the questions about it, one line
    /// each. Nil when there are none.
    internal func questionsItem(
        about record: Record,
        _ copy: Copy
    ) -> DocsItem? {
        let asked = questions(about: record.id)
        guard !asked.isEmpty else { return nil }
        let words = copy.questions
        return DocsItem(
            id: "questions-on-this",
            title: words.onThis,
            summary: words.onThisSummary,
            body: {
                [
                    HTML.ul(["class": "wc-docs-meta"]) {
                        for question in asked {
                            Self.linked(words.question, question.title, question.page.href, tag: words.states[question.state.rawValue])
                        }
                    },
                ]
            }
        )
    }
}
