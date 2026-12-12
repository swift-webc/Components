import Constructors
import Foundation
import HTML
import JS
import Primitives

/// A form that submits to an endpoint and shows the outcome, optionally
/// opened from a link carrying a sealed token (`?data=…`) that is
/// decrypted first to fill the page. The page's markup goes inside and
/// binds by data attributes (`field`, `show`, `submitButton`, `error`,
/// `success`, gates, conditions, range outputs), so no page script.
///
/// The root is a `<form>`, so put no other form inside it (`FormFields`
/// renders as a group for this reason).
///
/// States, on the root's `data-state`: `loading`, `ready`, `sending`,
/// `waiting` (the submission is held until the back end can take it; the
/// form stays editable and the submission carries what it says when it
/// goes out), `sent`, `failed` (the link could not be read).
///
/// With a `SiteBackend` on the page (`backend`), submissions go through it:
/// held instead of failed while the back end is unavailable, the same
/// `Idempotency-Key` on every attempt (when the capability is declared
/// `idempotent`), and the fields kept as a draft in
/// `sessionStorage` until the form is sent.
public struct FormFlow:
    ReusableComponent,
    Sendable
{
    public static let block = "wc-form-flow"

    public enum State:
        String,
        Sendable,
        CaseIterable
    {
        case loading
        case ready
        case sending
        case waiting
        case sent
        case failed
    }

    /// A value the submit body takes, written into the body template.
    public enum Source:
        Sendable,
        Hashable
    {
        /// The link's token.
        case token
        /// The decrypted data, or a path in it.
        case data(String? = nil)
        /// A value from `statics`.
        case statics(String)
        /// Every field of the flow's form, as an object.
        case form
        /// One field's value.
        case field(String)
        /// One field's value, null when empty.
        case optionalField(String)
        /// A field's value as a number.
        case number(String)
        /// Whether a checkbox is checked.
        case checked(String)
        /// The values of every checked box named so (chips).
        case list(String)
        /// The page: url, path, title, page id (`<body data-page>`),
        /// referrer, user agent, language.
        case session
        /// One value of `session` (`page_url`, `page_id`, …).
        case sessionValue(String)
        /// The time of the submit, ISO 8601.
        case now
        /// The captcha metrics, with a fresh token.
        case captcha
        /// A component's value (`data-wc-name`), such as an
        /// `AvailabilityCalendar`'s chosen slots.
        case component(String)
        /// A value a page script provides, by a path on `window`
        /// (`analytics.attribution`): called when it is a function, null
        /// when it is missing or throws.
        case provider(String)

        public var value: JSONValue {
            switch self {
            case .token: return .string("$token")
            case .data(nil): return .string("$data")
            case .data(let path?): return .string("$data." + path)
            case .statics(let key): return .string("$static." + key)
            case .form: return .string("$form")
            case .field(let name): return .string("$field." + name)
            case .optionalField(let name): return .string("$field." + name + "?")
            case .number(let name): return .string("$number." + name)
            case .checked(let name): return .string("$checked." + name)
            case .list(let name): return .string("$list." + name)
            case .session: return .string("$session")
            case .sessionValue(let key): return .string("$session." + key)
            case .now: return .string("$now")
            case .captcha: return .string("$captcha")
            case .component(let name): return .string("$component." + name)
            case .provider(let path): return .string("$provider." + path)
            }
        }

        /// An object kept only while `source` has a value, else null:
        /// `dog: Source.when(.field("dog"), ["name": ...])`.
        public static func when(
            _ source: Source,
            _ object: [String: JSONValue]
        ) -> JSONValue {
            .object(object.merging(["$when": source.value]) { $1 })
        }
    }

    /// The sealed link: decrypt its token before the form is ready. The
    /// runtime takes the token out of the address bar once read
    /// (`history.replaceState`, other parameters and the hash stay) and
    /// keeps it in `sessionStorage` under the flow's id, so a reload in the
    /// same tab still works; the URL's value wins when both are present.
    public struct Link:
        Sendable
    {
        public var url: String
        public var parameter: String
        /// The request field carrying the token.
        public var tokenField: String
        /// Where the decrypted data sits in the response.
        public var dataPath: String

        public init(
            url: String,
            parameter: String = "data",
            tokenField: String = "encrypted",
            dataPath: String = "data"
        ) {
            self.url = url
            self.parameter = parameter
            self.tokenField = tokenField
            self.dataPath = dataPath
        }
    }

    public struct Submit:
        Sendable
    {
        public var url: String
        /// The JSON body: constants, with `Source` values filled at submit.
        public var body: JSONValue
        public var headers: [String: String]
        /// Fields cleared after a successful submit, which then returns to
        /// `ready` (the form can be sent again); nil stays `sent`.
        public var resetAfterSuccess: [String]?

        public init(
            url: String,
            body: JSONValue,
            headers: [String: String] = [:],
            resetAfterSuccess: [String]? = nil
        ) {
            self.url = url
            self.body = body
            self.headers = headers
            self.resetAfterSuccess = resetAfterSuccess
        }

        /// A flat body of named sources.
        public init(
            url: String,
            fields: [(String, Source)],
            headers: [String: String] = [:]
        ) {
            self.init(
                url: url,
                body: .object(Dictionary(fields.map { ($0.0, $0.1.value) }) { $1 }),
                headers: headers
            )
        }
    }

    public struct Copy:
        Sendable
    {
        public var missingToken: String
        public var loadFailedTitle: String
        public var loadFailedMessage: String
        public var loadReportSubject: String
        public var sending: String
        public var submitFailedTitle: String
        /// Put before the failure's message in the error element.
        public var submitFailedPrefix: String
        /// A failed submit, whatever the server answered: what to do next.
        /// The server's own text goes only into the report.
        public var submitFailedMessage: String
        /// No answer at all (offline, blocked): what to do next.
        public var networkFailed: String
        public var submitReportSubject: String
        public var captchaMissing: String
        public var reportIntro: String
        public var reportDetails: String
        public var reportPage: String
        /// Under a required field left empty.
        public var invalidRequired: String
        /// Under a required choice (radio buttons, a select) with nothing chosen.
        public var invalidChoice: String
        /// Under a checkbox that must be checked.
        public var invalidConsent: String
        /// Under an email field whose value is not an address.
        public var invalidEmail: String
        /// Under any other field whose value does not fit.
        public var invalidValue: String
        /// Under a component (such as a calendar) that is not complete and
        /// has no message of its own.
        public var invalidComponent: String
        /// The submit button while a submission waits.
        public var waiting: String
        /// A held submission: it goes out by itself.
        public var heldMessage: String
        /// A held submission while the visitor is offline.
        public var heldOfflineMessage: String
        /// A submission that waited long: ask before sending it.
        public var confirmResend: String
        public var resendLabel: String
        public var cancelLabel: String
        /// A toast when a held submission went out after all.
        public var sentAfterWaitTitle: String
        public var sentAfterWaitMessage: String
        /// Under a phone field whose value is not a number; empty falls
        /// back to `invalidValue`.
        public var invalidPhone: String

        public init(
            missingToken: String,
            loadFailedTitle: String,
            loadFailedMessage: String,
            loadReportSubject: String,
            sending: String,
            submitFailedTitle: String,
            submitFailedPrefix: String,
            submitFailedMessage: String,
            networkFailed: String,
            submitReportSubject: String,
            captchaMissing: String,
            reportIntro: String,
            reportDetails: String,
            reportPage: String,
            invalidRequired: String,
            invalidChoice: String,
            invalidConsent: String,
            invalidEmail: String,
            invalidValue: String,
            invalidComponent: String,
            waiting: String,
            heldMessage: String,
            heldOfflineMessage: String,
            confirmResend: String,
            resendLabel: String,
            cancelLabel: String,
            sentAfterWaitTitle: String,
            sentAfterWaitMessage: String,
            invalidPhone: String = ""
        ) {
            self.missingToken = missingToken
            self.loadFailedTitle = loadFailedTitle
            self.loadFailedMessage = loadFailedMessage
            self.loadReportSubject = loadReportSubject
            self.sending = sending
            self.submitFailedTitle = submitFailedTitle
            self.submitFailedPrefix = submitFailedPrefix
            self.submitFailedMessage = submitFailedMessage
            self.networkFailed = networkFailed
            self.submitReportSubject = submitReportSubject
            self.captchaMissing = captchaMissing
            self.reportIntro = reportIntro
            self.reportDetails = reportDetails
            self.reportPage = reportPage
            self.invalidRequired = invalidRequired
            self.invalidChoice = invalidChoice
            self.invalidConsent = invalidConsent
            self.invalidEmail = invalidEmail
            self.invalidValue = invalidValue
            self.invalidComponent = invalidComponent
            self.waiting = waiting
            self.heldMessage = heldMessage
            self.heldOfflineMessage = heldOfflineMessage
            self.confirmResend = confirmResend
            self.resendLabel = resendLabel
            self.cancelLabel = cancelLabel
            self.sentAfterWaitTitle = sentAfterWaitTitle
            self.sentAfterWaitMessage = sentAfterWaitMessage
            self.invalidPhone = invalidPhone
        }

        public static let english = Self(
            missingToken: "The link carries no data.",
            loadFailedTitle: "This page could not be loaded",
            loadFailedMessage: "Check the link or try again later.",
            loadReportSubject: "Problem loading a page",
            sending: "Sending…",
            submitFailedTitle: "Sending failed",
            submitFailedPrefix: "Something went wrong: ",
            submitFailedMessage: "Your answers were not sent. Try again; if it keeps failing, contact us.",
            networkFailed: "There is no connection to the server. Check your internet connection and try again.",
            submitReportSubject: "Problem sending a page",
            captchaMissing: "The page's protection could not be loaded; try again in a moment.",
            reportIntro: "Hi, I ran into the following problem.",
            reportDetails: "(Technical details):",
            reportPage: "Page:",
            invalidRequired: "Fill in this field.",
            invalidChoice: "Choose one of the options.",
            invalidConsent: "Check this box to continue.",
            invalidEmail: "Enter a valid email address.",
            invalidValue: "Check what you entered here.",
            invalidComponent: "Make your choice here first.",
            waiting: "Waiting to send…",
            heldMessage: "We can't send this right now. You can keep editing; it goes out by itself as soon as it can, with what the form says then.",
            heldOfflineMessage: "You are offline. You can keep editing; it goes out by itself when you are back online.",
            confirmResend: "This has been waiting for a while. Send it now?",
            resendLabel: "Send now",
            cancelLabel: "Don't send",
            sentAfterWaitTitle: "Sent after all",
            sentAfterWaitMessage: "What you sent earlier has gone out now.",
            invalidPhone: "Enter a valid phone number."
        )

        public static let dutch = Self(
            missingToken: "Geen gegevens in de link.",
            loadFailedTitle: "De pagina kon niet worden geladen",
            loadFailedMessage: "Controleer de link of probeer het later opnieuw.",
            loadReportSubject: "Probleem met pagina laden",
            sending: "Versturen…",
            submitFailedTitle: "Versturen mislukt",
            submitFailedPrefix: "Er is een fout opgetreden: ",
            submitFailedMessage: "Je antwoorden zijn niet verstuurd. Probeer het opnieuw; lukt het dan nog niet, neem contact met ons op.",
            networkFailed: "Er is geen verbinding met de server. Controleer je internetverbinding en probeer het opnieuw.",
            submitReportSubject: "Probleem met versturen",
            captchaMissing: "De beveiliging van de pagina kon niet worden geladen; probeer het zo opnieuw.",
            reportIntro: "Hi, ik ervaarde het volgende probleem.",
            reportDetails: "(Technische details):",
            reportPage: "Pagina:",
            invalidRequired: "Vul dit veld in.",
            invalidChoice: "Kies een van de opties.",
            invalidConsent: "Vink dit aan om verder te gaan.",
            invalidEmail: "Vul een geldig e-mailadres in.",
            invalidValue: "Controleer wat je hier hebt ingevuld.",
            invalidComponent: "Maak hier eerst je keuze.",
            waiting: "Wacht op versturen…",
            heldMessage: "We kunnen dit nu even niet versturen. Je kunt gewoon verder; het gaat vanzelf weg zodra het weer kan, met wat er dan in het formulier staat.",
            heldOfflineMessage: "Je bent offline. Je kunt gewoon verder; het gaat vanzelf weg zodra je weer verbinding hebt.",
            confirmResend: "Dit wacht al een tijdje. Nu versturen?",
            resendLabel: "Nu versturen",
            cancelLabel: "Niet versturen",
            sentAfterWaitTitle: "Alsnog verstuurd",
            sentAfterWaitMessage: "Wat je eerder verstuurde, is nu verzonden.",
            invalidPhone: "Vul een geldig telefoonnummer in."
        )
    }

    /// Answers without a server, for test builds: the decrypted data, and
    /// a submit that succeeds after the delay.
    public struct Mock:
        Sendable
    {
        public var data: JSONValue
        public var delayMS: Int

        public init(
            data: JSONValue = .object([:]),
            delayMS: Int = 150
        ) {
            self.data = data
            self.delayMS = delayMS
        }
    }

    /// A condition on a failed submit's response JSON: the value at
    /// `path` is one of `values`.
    public struct Match:
        Sendable
    {
        public var path: String
        public var values: [String]

        public init(
            _ path: String,
            _ values: [String]
        ) {
            self.path = path
            self.values = values
        }

        var json: JSONValue {
            .object(["path": .string(path), "values": .array(values.map(JSONValue.string))])
        }
    }

    /// A failure the server answers in a known way, shown with its own
    /// toast instead of the generic failure. Every match must hold.
    public struct Outcome:
        Sendable
    {
        public enum Kind:
            String,
            Sendable
        {
            case warning
            case error
        }

        public var matches: [Match]
        public var kind: Kind
        public var title: String
        public var message: String
        /// A report button on the toast with this subject; nil has none.
        public var reportSubject: String?
        /// The analytics event for it (`tracking`); nil tracks a failure.
        public var event: String?

        public init(
            when matches: [Match],
            kind: Kind = .warning,
            title: String,
            message: String,
            reportSubject: String? = nil,
            event: String? = nil
        ) {
            self.matches = matches
            self.kind = kind
            self.title = title
            self.message = message
            self.reportSubject = reportSubject
            self.event = event
        }

        var json: JSONValue {
            var object: [String: JSONValue] = [
                "matches": .array(matches.map(\.json)),
                "kind": .string(kind.rawValue),
                "title": .string(title),
                "message": .string(message),
            ]
            if let reportSubject { object["reportSubject"] = .string(reportSubject) }
            if let event { object["event"] = .string(event) }
            return .object(object)
        }
    }

    /// Analytics events the flow reports through a global with
    /// `track(name, data)` (the site's analytics): `form_submit_attempt`,
    /// `form_validation_blocked`, `form_submit_success`,
    /// `form_submit_failure` (with `reason`), `captcha_init` (with `phase`),
    /// each with `id`. Success also goes to `dataLayer` when asked.
    public struct Tracking:
        Sendable
    {
        public var id: String
        public var global: String
        public var dataLayer: Bool

        public init(
            id: String,
            global: String = "analytics",
            dataLayer: Bool = true
        ) {
            self.id = id
            self.global = global
            self.dataLayer = dataLayer
        }
    }

    public struct Model:
        Sendable
    {
        public var id: String
        /// Nil for a form that needs no link.
        public var link: Link?
        public var submit: Submit
        /// Response field that is true on success.
        public var successPath: String
        /// Response field with the server's message.
        public var messagePath: String
        /// The notifier global to report through (`Notifier` when nil).
        public var notifier: String?
        /// The captcha global (`CaptchaRuntime`) whose token `.captcha`
        /// sends; warmed when the page loads.
        public var captcha: String?
        /// The `SiteBackend` global submissions go through; when the page
        /// has none (or nil) the flow posts by itself and a failure is final.
        public var backend: String?
        public var copy: Copy
        /// Values known at build time, for `field("static.…")` and the body.
        public var statics: [String: JSONValue]
        public var mock: Mock?
        /// A failure matching these asks the captcha for a fresh token and
        /// sends once more (the body built again); empty never retries.
        public var captchaRefresh: [Match]
        public var outcomes: [Outcome]
        public var tracking: Tracking?

        public init(
            id: String,
            link: Link? = nil,
            submit: Submit,
            successPath: String = "success",
            messagePath: String = "message",
            notifier: String? = nil,
            captcha: String? = nil,
            backend: String? = "wcBackend",
            copy: Copy = .english,
            statics: [String: JSONValue] = [:],
            mock: Mock? = nil,
            captchaRefresh: [Match] = [],
            outcomes: [Outcome] = [],
            tracking: Tracking? = nil
        ) {
            self.id = id
            self.link = link
            self.submit = submit
            self.successPath = successPath
            self.messagePath = messagePath
            self.notifier = notifier
            self.captcha = captcha
            self.backend = backend
            self.copy = copy
            self.statics = statics
            self.mock = mock
            self.captchaRefresh = captchaRefresh
            self.outcomes = outcomes
            self.tracking = tracking
        }
    }

    public let model: Model
    public let content: HTMLFragment
    /// The runtime as an inline script; off when the site ships it as a
    /// file (`FormFlow.runtime` in a script target).
    public let includeScript: Bool
    /// Classes the page styles the form by, after the flow's own.
    public let className: String?
    /// More attributes on the form element (a page script's hook); `id`,
    /// `class` and the flow's own are kept.
    public let attributes: HTMLAttribute

    public init(
        _ model: Model,
        includeScript: Bool = true,
        className: String? = nil,
        attributes: HTMLAttribute = [:],
        @HTMLBuilder content: () -> HTMLFragment
    ) {
        self.model = model
        self.includeScript = includeScript
        self.className = className
        self.attributes = attributes
        self.content = content()
    }

    public var nodes: ReusableComponentNodes {
        .body(
            [
                // The flow is the form, so its fields and submit button sit
                // in one `<form>`; the runtime validates (`novalidate`).
                HTML.form(rootAttributes) {
                    HTML.el(.script, ["type": "application/json", "data-wc-flow-config": ""]) {
                        HTMLRaw(Self.configJSON(model))
                    }
                    content
                },
            ],
            stylesheets: [Self.stylesheet(), FormFields.stylesheet()],
            scripts: includeScript ? [Self.runtime] : []
        )
    }

    // MARK: - Markup the page binds with

    public enum Format:
        Sendable
    {
        /// A count: a number, or `{kind: exact|range|text}`.
        case count
        /// A number with this many decimals.
        case fixed(Int)

        var attribute: String {
            switch self {
            case .count: return "count"
            case .fixed(let digits): return "fixed:\(digits)"
            }
        }
    }

    /// Text filled from `path` (`data.…`, `static.…`, `token`). `template`
    /// wraps it: `{}` is the formatted value, `{key}` a key of the raw
    /// value (`"± {fromMinutes}-{toMinutes} min."`).
    public static func field(
        _ path: String,
        format: Format? = nil,
        template: String? = nil,
        tag: HTMLTag = .strong
    ) -> any HTMLNode {
        var attributes: HTMLAttribute = ["data-wc-field": path]
        if let format { attributes.merge(["data-wc-format": format.attribute]) }
        if let template { attributes.merge(["data-wc-template": template]) }
        return HTML.el(tag, attributes)
    }

    /// Content visible only in `states`. A block for `sent` or `failed`
    /// takes focus when the runtime shows it (`tabindex="-1"`), since the
    /// button that had focus is hidden then.
    public static func show(
        _ states: State...,
        className: String? = nil,
        @HTMLBuilder content: () -> HTMLFragment
    ) -> any HTMLNode {
        var attributes: HTMLAttribute = [
            "data-wc-show": states.map(\.rawValue).joined(separator: " "),
        ]
        if let className { attributes.merge(["class": className]) }
        if states.contains(.sent) || states.contains(.failed) { attributes.merge(["tabindex": "-1"]) }
        attributes.merge(.bool("hidden", true))
        return HTML.div(attributes) { content() }
    }

    /// The `loading` state: a labelled indeterminate `<progress>`, shown
    /// while the link's data loads. Not announced (no live region).
    public static func loading(
        _ label: String,
        id: String = "wc-form-flow-loading"
    ) -> any HTMLNode {
        HTML.div(
            HTML.attrs(
                ["class": "\(block)__loading", "data-wc-show": State.loading.rawValue],
                .bool("hidden", true)
            )
        ) {
            HTML.label(["for": id, "class": "\(block)__loading-label"]) { HTML.text(label) }
            HTML.el(.progress, ["id": id, "class": "\(block)__progress"]) {}
        }
    }

    /// The `failed` state (the link could not be read): `title`, and the
    /// runtime's message saying what to do (`missingToken`,
    /// `networkFailed` or `loadFailedMessage`). With it on the page, the
    /// failure shows here only, not as a toast; it takes focus.
    public static func loadFailed(
        title: String,
        id: String? = nil
    ) -> any HTMLNode {
        var attributes: HTMLAttribute = [
            "class": "\(block)__failed",
            "role": "alert",
            "tabindex": "-1",
            "data-wc-show": State.failed.rawValue,
        ]
        if let id { attributes.merge(["id": id]) }
        attributes.merge(.bool("hidden", true))
        return HTML.div(attributes) {
            HTML.p(["class": "\(block)__failed-title"]) { HTML.strong { HTML.text(title) } }
            HTML.p(["class": "\(block)__failed-message", "data-wc-load-error": ""]) {}
        }
    }

    /// The submit button. It stays enabled and is disabled only while
    /// sending; a submit with a gate (`data-wc-gate` checkbox, fields or
    /// component) that does not hold marks the invalid fields
    /// (`aria-invalid`, a message linked by `aria-describedby`) and focuses
    /// the first instead of sending.
    public static func submitButton(
        _ label: String,
        id: String? = nil
    ) -> any HTMLNode {
        var attributes: HTMLAttribute = [
            "class": "\(block)__submit",
            "type": "submit",
            "data-wc-submit": "",
        ]
        if let id { attributes.merge(["id": id]) }
        return HTML.button(attributes) { HTML.text(label) }
    }

    /// Where a submit failure's message appears. With it on the page, a
    /// failed submit shows here only (no toast).
    public static func error(
        id: String? = nil
    ) -> any HTMLNode {
        var attributes: HTMLAttribute = [
            "class": "\(block)__error",
            "role": "alert",
            "data-wc-error": "",
        ]
        if let id { attributes.merge(["id": id]) }
        attributes.merge(.bool("hidden", true))
        return HTML.div(attributes) {}
    }

    /// Shown after a successful submit of a form that can be sent again,
    /// until the next submit.
    public static func success(
        id: String? = nil,
        @HTMLBuilder content: () -> HTMLFragment
    ) -> any HTMLNode {
        var attributes: HTMLAttribute = [
            "class": "\(block)__sent",
            "role": "status",
            "data-wc-success": "",
        ]
        if let id { attributes.merge(["id": id]) }
        attributes.merge(.bool("hidden", true))
        return HTML.div(attributes) { content() }
    }

    var rootAttributes: HTMLAttribute {
        var merged = attributes
        merged.merge(HTML.attrs(
            [
                "id": model.id,
                "class": [Self.block, className].compactMap { $0 }.joined(separator: " "),
                "data-wc-flow": "",
                "data-state": State.loading.rawValue,
            ],
            .bool("novalidate", true)
        ))
        return merged
    }

    // MARK: - Configuration

    static func configJSON(
        _ model: Model
    ) -> String {
        var submit: [String: JSONValue] = [
            "url": .string(model.submit.url),
            "body": model.submit.body,
            "headers": .object(model.submit.headers.mapValues(JSONValue.string)),
        ]
        if let reset = model.submit.resetAfterSuccess {
            submit["resetAfterSuccess"] = .array(reset.map(JSONValue.string))
        }

        var config: [String: JSONValue] = [
            "submit": .object(submit),
            "successPath": .string(model.successPath),
            "messagePath": .string(model.messagePath),
            "copy": .object([
                "missingToken": .string(model.copy.missingToken),
                "loadFailedTitle": .string(model.copy.loadFailedTitle),
                "loadFailedMessage": .string(model.copy.loadFailedMessage),
                "loadReportSubject": .string(model.copy.loadReportSubject),
                "sending": .string(model.copy.sending),
                "submitFailedTitle": .string(model.copy.submitFailedTitle),
                "submitFailedPrefix": .string(model.copy.submitFailedPrefix),
                "submitFailedMessage": .string(model.copy.submitFailedMessage),
                "networkFailed": .string(model.copy.networkFailed),
                "submitReportSubject": .string(model.copy.submitReportSubject),
                "captchaMissing": .string(model.copy.captchaMissing),
                "reportIntro": .string(model.copy.reportIntro),
                "reportDetails": .string(model.copy.reportDetails),
                "reportPage": .string(model.copy.reportPage),
                "invalidRequired": .string(model.copy.invalidRequired),
                "invalidChoice": .string(model.copy.invalidChoice),
                "invalidConsent": .string(model.copy.invalidConsent),
                "invalidEmail": .string(model.copy.invalidEmail),
                "invalidValue": .string(model.copy.invalidValue),
                "invalidComponent": .string(model.copy.invalidComponent),
                "waiting": .string(model.copy.waiting),
                "heldMessage": .string(model.copy.heldMessage),
                "heldOfflineMessage": .string(model.copy.heldOfflineMessage),
                "confirmResend": .string(model.copy.confirmResend),
                "resendLabel": .string(model.copy.resendLabel),
                "cancelLabel": .string(model.copy.cancelLabel),
                "sentAfterWaitTitle": .string(model.copy.sentAfterWaitTitle),
                "sentAfterWaitMessage": .string(model.copy.sentAfterWaitMessage),
                "invalidPhone": .string(model.copy.invalidPhone),
            ]),
            "statics": .object(model.statics),
        ]

        if let link = model.link {
            config["link"] = .object([
                "url": .string(link.url),
                "parameter": .string(link.parameter),
                "tokenField": .string(link.tokenField),
                "dataPath": .string(link.dataPath),
            ])
        }
        if let notifier = model.notifier { config["notifier"] = .string(notifier) }
        if let captcha = model.captcha { config["captcha"] = .string(captcha) }
        if let backend = model.backend { config["backend"] = .string(backend) }
        if !model.captchaRefresh.isEmpty { config["captchaRefresh"] = .array(model.captchaRefresh.map(\.json)) }
        if !model.outcomes.isEmpty { config["outcomes"] = .array(model.outcomes.map(\.json)) }
        if let tracking = model.tracking {
            config["tracking"] = .object([
                "id": .string(tracking.id),
                "global": .string(tracking.global),
                "dataLayer": .bool(tracking.dataLayer),
            ])
        }
        if let mock = model.mock {
            config["mock"] = .object([
                "data": mock.data,
                "delayMS": .int(mock.delayMS),
            ])
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]

        guard let data = try? encoder.encode(JSONValue.object(config)),
              let json = String(data: data, encoding: .utf8)
        else {
            return "{}"
        }

        // `</script>` inside the JSON would end the element.
        return json.replacingOccurrences(of: "</", with: "<\\/")
    }
}
