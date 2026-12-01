import Constructors
import Foundation
import HTML
import JS
import Primitives

/// Availability picked on a month calendar: the visitor opens a day,
/// chooses among its slots, and sees the choice grouped by date with
/// spacing advice. Inside a `FormFlow` it reads the flow's data (how many
/// options are needed, weekdays that are closed), gates the submit on the
/// required number, and is the `.component(name)` source: `{ "yyyy-mm-dd":
/// [{from, to}] }`. The draft is kept in the tab (`sessionStorage`) per flow.
public struct AvailabilityCalendar:
    ReusableComponent,
    Sendable
{
    public static let block = "wc-availability"

    public struct Slot:
        Sendable
    {
        public let id: String
        public let label: String
        /// `HH:MM`.
        public let from: String
        public let to: String

        public init(
            id: String,
            label: String,
            from: String,
            to: String
        ) {
            self.id = id
            self.label = label
            self.from = from
            self.to = to
        }
    }

    /// How many options to ask for, from the flow's data.
    public struct Requirement:
        Sendable
    {
        /// The data path holding the number of sessions.
        public var sessionsPath: String
        /// Options asked per session (rounded up).
        public var perSession: Double
        public var maximum: Int

        public init(
            sessionsPath: String,
            perSession: Double = 2,
            maximum: Int = 20
        ) {
            self.sessionsPath = sessionsPath
            self.perSession = perSession
            self.maximum = maximum
        }
    }

    /// Advice on how the chosen dates spread: the whole span at least
    /// `minimumFactor` × the ideal span, no gap over `maximumFactor` × the
    /// ideal gap. Skipped for a single session.
    public struct Spacing:
        Sendable
    {
        public var idealGapDays: Double
        public var minimumFactor: Double
        public var maximumFactor: Double

        public init(
            idealGapDays: Double = 10,
            minimumFactor: Double = 0.5,
            maximumFactor: Double = 1.5
        ) {
            self.idealGapDays = idealGapDays
            self.minimumFactor = minimumFactor
            self.maximumFactor = maximumFactor
        }
    }

    public struct Copy:
        Sendable
    {
        public var previousMonth: String
        public var nextMonth: String
        public var save: String
        public var close: String
        public var summaryTitle: String
        /// `{chosen}`, `{required}`, `{sessions}`.
        public var count: String
        /// `{from}`, `{to}`.
        public var slotLine: String
        /// A remove button's name: `{from}`, `{to}`, `{label}` (the slot's
        /// label), `{date}`, so every button names its own slot.
        public var remove: String
        /// A chosen day's name: `{date}` (its full name), `{count}`.
        public var chosenDay: String
        /// Under the calendar when too few slots are chosen: `{required}`.
        public var invalid: String
        public var reset: String
        public var resetConfirm: String
        public var formatFull: String
        public var formatShort: String
        public var formatISO: String
        public var maximumTitle: String
        /// `{maximum}`.
        public var maximumMessage: String
        public var tightTitle: String
        public var tightAdvice: String
        public var wideTitle: String
        public var wideAdvice: String
        public var selectionLabel: String
        public var distanceLabel: String
        public var minimumLabel: String
        public var maximumLabel: String
        /// `{days}`.
        public var days: String
        public var oneDay: String
        public var adviceLabel: String
        public var adviceNote: String

        public init(
            previousMonth: String,
            nextMonth: String,
            save: String,
            close: String,
            summaryTitle: String,
            count: String,
            slotLine: String,
            remove: String,
            chosenDay: String,
            invalid: String,
            reset: String,
            resetConfirm: String,
            formatFull: String,
            formatShort: String,
            formatISO: String,
            maximumTitle: String,
            maximumMessage: String,
            tightTitle: String,
            tightAdvice: String,
            wideTitle: String,
            wideAdvice: String,
            selectionLabel: String,
            distanceLabel: String,
            minimumLabel: String,
            maximumLabel: String,
            days: String,
            oneDay: String,
            adviceLabel: String,
            adviceNote: String
        ) {
            self.previousMonth = previousMonth
            self.nextMonth = nextMonth
            self.save = save
            self.close = close
            self.summaryTitle = summaryTitle
            self.count = count
            self.slotLine = slotLine
            self.remove = remove
            self.chosenDay = chosenDay
            self.invalid = invalid
            self.reset = reset
            self.resetConfirm = resetConfirm
            self.formatFull = formatFull
            self.formatShort = formatShort
            self.formatISO = formatISO
            self.maximumTitle = maximumTitle
            self.maximumMessage = maximumMessage
            self.tightTitle = tightTitle
            self.tightAdvice = tightAdvice
            self.wideTitle = wideTitle
            self.wideAdvice = wideAdvice
            self.selectionLabel = selectionLabel
            self.distanceLabel = distanceLabel
            self.minimumLabel = minimumLabel
            self.maximumLabel = maximumLabel
            self.days = days
            self.oneDay = oneDay
            self.adviceLabel = adviceLabel
            self.adviceNote = adviceNote
        }

        public static let english = Self(
            previousMonth: "Previous month",
            nextMonth: "Next month",
            save: "Save",
            close: "Close",
            summaryTitle: "My availability",
            count: "Chosen: {chosen} / {required} options (for {sessions} sessions)",
            slotLine: "Between {from}–{to}",
            remove: "Remove {from}–{to} on {date}",
            chosenDay: "{date}, {count} chosen",
            invalid: "Choose at least {required} slots in the calendar.",
            reset: "Reset choices",
            resetConfirm: "Remove every slot you chose?",
            formatFull: "Full",
            formatShort: "Short",
            formatISO: "ISO",
            maximumTitle: "Maximum reached",
            maximumMessage: "You can choose at most {maximum} slots.",
            tightTitle: "The dates are close together",
            tightAdvice: "Choose dates a little further apart.",
            wideTitle: "There is a wide gap between dates",
            wideAdvice: "Choose one or more dates closer together.",
            selectionLabel: "Selection",
            distanceLabel: "Distance",
            minimumLabel: "Minimum",
            maximumLabel: "Maximum",
            days: "{days} days",
            oneDay: "1 day",
            adviceLabel: "Advice",
            adviceNote: "This is advice; you can still send your availability."
        )

        public static let dutch = Self(
            previousMonth: "Vorige maand",
            nextMonth: "Volgende maand",
            save: "Opslaan",
            close: "Sluiten",
            summaryTitle: "Mijn beschikbaarheid",
            count: "Gekozen aantal: {chosen} / {required} opties (voor {sessions} sessies)",
            slotLine: "Tussen {from}–{to}",
            remove: "Verwijder {from}–{to} op {date}",
            chosenDay: "{date}, {count} gekozen",
            invalid: "Kies minstens {required} tijdslots in de kalender.",
            reset: "Reset keuzes",
            resetConfirm: "Weet je zeker dat je al je gekozen tijdslots wil verwijderen?",
            formatFull: "Volledig",
            formatShort: "Kort",
            formatISO: "ISO",
            maximumTitle: "Maximum aantal tijdslots bereikt",
            maximumMessage: "Je kunt maximaal {maximum} tijdslots kiezen.",
            tightTitle: "Tijds-kloof tussen sessies is te krap",
            tightAdvice: "Kies data die iets verder uit elkaar liggen (richtlijn: 7–12 dagen tussen twee sessies).",
            wideTitle: "Tijds-kloof tussen sessies is te wijd",
            wideAdvice: "Kies één of meer data dichter op elkaar (richtlijn: 7–12 dagen tussen twee sessies).",
            selectionLabel: "Selectie",
            distanceLabel: "Afstand",
            minimumLabel: "Minimaal",
            maximumLabel: "Maximaal",
            days: "{days} dagen",
            oneDay: "1 dag",
            adviceLabel: "Aanbeveling",
            adviceNote: "Dit is een advies. Je kunt je beschikbaarheid nog steeds versturen."
        )
    }

    public struct Model:
        Sendable
    {
        /// The component's name: the `.component(name)` source.
        public var name: String
        public var slots: [Slot]
        public var requirement: Requirement
        /// Data path of closed weekdays: `[{weekday: "monday", limit: n|null}]`
        /// (`limit` closes the next n of that weekday; null closes all).
        public var closedWeekdaysPath: String?
        public var spacing: Spacing?
        public var lookaheadDays: Int
        /// 0 is Sunday, 1 Monday.
        public var weekStartsOn: Int
        /// For month and date names (`Intl`).
        public var locale: String
        /// Draft key prefix in the tab's `sessionStorage`; the flow's id
        /// completes it (never the link's token).
        public var storageKey: String
        public var copy: Copy

        public init(
            name: String,
            slots: [Slot],
            requirement: Requirement,
            closedWeekdaysPath: String? = nil,
            spacing: Spacing? = .init(),
            lookaheadDays: Int = 365,
            weekStartsOn: Int = 1,
            locale: String = "en-GB",
            storageKey: String = "wc-availability",
            copy: Copy = .english
        ) {
            self.name = name
            self.slots = slots
            self.requirement = requirement
            self.closedWeekdaysPath = closedWeekdaysPath
            self.spacing = spacing
            self.lookaheadDays = lookaheadDays
            self.weekStartsOn = weekStartsOn
            self.locale = locale
            self.storageKey = storageKey
            self.copy = copy
        }
    }

    public let model: Model
    /// The runtime as an inline script; off when the site ships it as a
    /// file (`AvailabilityCalendar.runtime` in a script target).
    public let includeScript: Bool

    public init(
        _ model: Model,
        includeScript: Bool = true
    ) {
        self.model = model
        self.includeScript = includeScript
    }

    public var nodes: ReusableComponentNodes {
        .body(
            [element],
            stylesheets: [Self.stylesheet()],
            scripts: includeScript ? [Self.runtime] : []
        )
    }

    public var element: any HTMLNode {
        let block = Self.block
        let copy = model.copy
        let dateID = "\(block)-\(model.name)-date"

        return HTML.section(
            [
                "class": block,
                "data-wc-component": "availability",
                "data-wc-name": model.name,
                "data-wc-gate": "",
            ]
        ) {
            HTML.el("script", ["type": "application/json", "data-wc-component-config": ""]) {
                HTMLRaw(Self.configJSON(model))
            }

            HTML.div(["class": "\(block)__calendar"]) {
                HTML.div(["class": "\(block)__header"]) {
                    HTML.button(["class": "\(block)__nav", "type": "button", "data-wc-previous": "", "aria-label": copy.previousMonth]) {
                        HTML.text("←")
                    }
                    HTML.span(["class": "\(block)__month", "data-wc-month": "", "aria-live": "polite"]) {}
                    HTML.button(["class": "\(block)__nav", "type": "button", "data-wc-next": "", "aria-label": copy.nextMonth]) {
                        HTML.text("→")
                    }
                }
                HTML.div(["class": "\(block)__grid", "data-wc-grid": ""]) {}
            }

            HTML.div(HTML.attrs(["class": "\(block)__dialog", "data-wc-dialog": ""], .bool("hidden", true))) {
                HTML.div(["class": "\(block)__panel", "role": "dialog", "aria-modal": "true", "aria-labelledby": dateID]) {
                    HTML.h2(["id": dateID, "class": "\(block)__panel-date", "data-wc-dialog-date": ""]) {}
                    HTML.div(["class": "\(block)__slots", "data-wc-slots": ""]) {}
                    HTML.p(HTML.attrs(["class": "\(block)__panel-message", "role": "alert", "data-wc-panel-message": ""], .bool("hidden", true))) {}
                    HTML.div(["class": "\(block)__panel-actions"]) {
                        HTML.button(["class": "\(block)__save", "type": "button", "data-wc-save": ""]) { HTML.text(copy.save) }
                        HTML.button(["class": "\(block)__close", "type": "button", "data-wc-close": ""]) { HTML.text(copy.close) }
                    }
                }
            }

            HTML.div(["class": "\(block)__summary"]) {
                HTML.p(["class": "\(block)__summary-title"]) { HTML.text(copy.summaryTitle) }
                HTML.p(["class": "\(block)__count", "data-wc-count": "", "tabindex": "-1"]) {}
                HTML.div(["class": "\(block)__chosen", "data-wc-chosen": ""]) {}
                HTML.div(HTML.attrs(["class": "\(block)__advice", "data-wc-advice": "", "role": "status"], .bool("hidden", true))) {}
                HTML.div(["class": "\(block)__summary-actions"]) {
                    HTML.button(["class": "\(block)__reset", "type": "button", "data-wc-reset": ""]) { HTML.text(copy.reset) }
                    HTML.div(["class": "\(block)__formats", "role": "group"]) {
                        HTML.button(["type": "button", "data-wc-date-format": "full", "aria-pressed": "true"]) { HTML.text(copy.formatFull) }
                        HTML.button(["type": "button", "data-wc-date-format": "short", "aria-pressed": "false"]) { HTML.text(copy.formatShort) }
                        HTML.button(["type": "button", "data-wc-date-format": "iso", "aria-pressed": "false"]) { HTML.text(copy.formatISO) }
                    }
                }
            }
        }
    }

    static func configJSON(
        _ model: Model
    ) -> String {
        let copy = model.copy
        var config: [String: JSONValue] = [
            "slots": .array(model.slots.map { slot in
                .object([
                    "id": .string(slot.id),
                    "label": .string(slot.label),
                    "from": .string(slot.from),
                    "to": .string(slot.to),
                ])
            }),
            "requirement": .object([
                "sessionsPath": .string(model.requirement.sessionsPath),
                "perSession": .double(model.requirement.perSession),
                "maximum": .int(model.requirement.maximum),
            ]),
            "lookaheadDays": .int(model.lookaheadDays),
            "weekStartsOn": .int(model.weekStartsOn),
            "locale": .string(model.locale),
            "storageKey": .string(model.storageKey),
            "copy": .object([
                "count": .string(copy.count),
                "slotLine": .string(copy.slotLine),
                "remove": .string(copy.remove),
                "chosenDay": .string(copy.chosenDay),
                "invalid": .string(copy.invalid),
                "resetConfirm": .string(copy.resetConfirm),
                "maximumTitle": .string(copy.maximumTitle),
                "maximumMessage": .string(copy.maximumMessage),
                "tightTitle": .string(copy.tightTitle),
                "tightAdvice": .string(copy.tightAdvice),
                "wideTitle": .string(copy.wideTitle),
                "wideAdvice": .string(copy.wideAdvice),
                "selectionLabel": .string(copy.selectionLabel),
                "distanceLabel": .string(copy.distanceLabel),
                "minimumLabel": .string(copy.minimumLabel),
                "maximumLabel": .string(copy.maximumLabel),
                "days": .string(copy.days),
                "oneDay": .string(copy.oneDay),
                "adviceLabel": .string(copy.adviceLabel),
                "adviceNote": .string(copy.adviceNote),
            ]),
        ]

        if let path = model.closedWeekdaysPath {
            config["closedWeekdaysPath"] = .string(path)
        }
        if let spacing = model.spacing {
            config["spacing"] = .object([
                "idealGapDays": .double(spacing.idealGapDays),
                "minimumFactor": .double(spacing.minimumFactor),
                "maximumFactor": .double(spacing.maximumFactor),
            ])
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]

        guard let data = try? encoder.encode(JSONValue.object(config)),
              let json = String(data: data, encoding: .utf8)
        else {
            return "{}"
        }

        return json.replacingOccurrences(of: "</", with: "<\\/")
    }
}
