import Constructors
import Foundation
import HTML
import JS
import Primitives

/// A page opened from a link that carries a sealed token (`?data=…`):
/// decrypt the token at an endpoint, fill the page from the decrypted
/// data, gate the submit on the page's checks, submit with the token, and
/// show the outcome. The page's own markup goes inside; it binds to the
/// flow by data attributes (`field`, `show`, `submitButton`, `error`,
/// gates, conditions), so the flow needs no page script.
///
/// States, on the root's `data-state`: `loading`, `ready`, `sending`,
/// `sent`, `failed` (the token could not be read).
public struct LinkFlow:
    ReusableComponent,
    Sendable
{
    public static let block = "wc-link-flow"

    public enum State:
        String,
        Sendable,
        CaseIterable
    {
        case loading
        case ready
        case sending
        case sent
        case failed
    }

    /// A value the submit body takes: the token, the decrypted data (or a
    /// path in it), a static value, or the fields of the flow's form.
    public enum Source:
        Sendable,
        Hashable
    {
        case token
        case data(String? = nil)
        case statics(String)
        case form

        var encoded: String {
            switch self {
            case .token: return "$token"
            case .data(nil): return "$data"
            case .data(let path?): return "$data." + path
            case .statics(let key): return "$static." + key
            case .form: return "$form"
            }
        }
    }

    public struct Decrypt:
        Sendable
    {
        public var url: String
        /// The request field carrying the token.
        public var tokenField: String
        /// Where the decrypted data sits in the response.
        public var dataPath: String

        public init(
            url: String,
            tokenField: String = "encrypted",
            dataPath: String = "data"
        ) {
            self.url = url
            self.tokenField = tokenField
            self.dataPath = dataPath
        }
    }

    public struct Submit:
        Sendable
    {
        public var url: String
        /// Request field → value, in order.
        public var body: [(String, Source)]

        public init(
            url: String,
            body: [(String, Source)]
        ) {
            self.url = url
            self.body = body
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
        /// Put before the server's message in the error element.
        public var submitFailedPrefix: String
        public var submitReportSubject: String
        public var reportIntro: String
        public var reportDetails: String
        public var reportPage: String

        public init(
            missingToken: String,
            loadFailedTitle: String,
            loadFailedMessage: String,
            loadReportSubject: String,
            sending: String,
            submitFailedTitle: String,
            submitFailedPrefix: String,
            submitReportSubject: String,
            reportIntro: String,
            reportDetails: String,
            reportPage: String
        ) {
            self.missingToken = missingToken
            self.loadFailedTitle = loadFailedTitle
            self.loadFailedMessage = loadFailedMessage
            self.loadReportSubject = loadReportSubject
            self.sending = sending
            self.submitFailedTitle = submitFailedTitle
            self.submitFailedPrefix = submitFailedPrefix
            self.submitReportSubject = submitReportSubject
            self.reportIntro = reportIntro
            self.reportDetails = reportDetails
            self.reportPage = reportPage
        }

        public static let english = Self(
            missingToken: "The link carries no data.",
            loadFailedTitle: "This page could not be loaded",
            loadFailedMessage: "Check the link or try again later.",
            loadReportSubject: "Problem loading a page",
            sending: "Sending…",
            submitFailedTitle: "Sending failed",
            submitFailedPrefix: "Something went wrong: ",
            submitReportSubject: "Problem sending a page",
            reportIntro: "Hi, I ran into the following problem.",
            reportDetails: "(Technical details):",
            reportPage: "Page:"
        )

        public static let dutch = Self(
            missingToken: "Geen gegevens in de link.",
            loadFailedTitle: "De pagina kon niet worden geladen",
            loadFailedMessage: "Controleer de link of probeer het later opnieuw.",
            loadReportSubject: "Probleem met pagina laden",
            sending: "Versturen…",
            submitFailedTitle: "Versturen mislukt",
            submitFailedPrefix: "Er is een fout opgetreden: ",
            submitReportSubject: "Probleem met versturen",
            reportIntro: "Hi, ik ervaarde het volgende probleem.",
            reportDetails: "(Technische details):",
            reportPage: "Pagina:"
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
            data: JSONValue,
            delayMS: Int = 150
        ) {
            self.data = data
            self.delayMS = delayMS
        }
    }

    public struct Model:
        Sendable
    {
        public var id: String
        public var tokenParameter: String
        public var decrypt: Decrypt
        public var submit: Submit
        /// Response field that is true on success.
        public var successPath: String
        /// Response field with the server's message.
        public var messagePath: String
        /// The notifier global to report through (`Notifier` when nil).
        public var notifier: String?
        public var copy: Copy
        /// Values known at build time, for `field("static.…")` and the
        /// submit body.
        public var statics: [String: JSONValue]
        public var mock: Mock?

        public init(
            id: String,
            tokenParameter: String = "data",
            decrypt: Decrypt,
            submit: Submit,
            successPath: String = "success",
            messagePath: String = "message",
            notifier: String? = nil,
            copy: Copy = .english,
            statics: [String: JSONValue] = [:],
            mock: Mock? = nil
        ) {
            self.id = id
            self.tokenParameter = tokenParameter
            self.decrypt = decrypt
            self.submit = submit
            self.successPath = successPath
            self.messagePath = messagePath
            self.notifier = notifier
            self.copy = copy
            self.statics = statics
            self.mock = mock
        }
    }

    public let model: Model
    public let content: HTMLFragment
    /// The runtime as an inline script; off when the site ships it as a
    /// file (`LinkFlow.runtime` in a script target).
    public let includeScript: Bool

    public init(
        _ model: Model,
        includeScript: Bool = true,
        @HTMLBuilder content: () -> HTMLFragment
    ) {
        self.model = model
        self.includeScript = includeScript
        self.content = content()
    }

    public var nodes: ReusableComponentNodes {
        .body(
            [
                HTML.div(
                    [
                        "id": model.id,
                        "class": Self.block,
                        "data-wc-flow": "",
                        "data-state": State.loading.rawValue,
                    ]
                ) {
                    HTML.el("script", ["type": "application/json", "data-wc-flow-config": ""]) {
                        HTMLRaw(Self.configJSON(model))
                    }
                    content
                },
            ],
            stylesheets: [Self.stylesheet()],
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
        tag: String = "strong"
    ) -> any HTMLNode {
        var attributes: HTMLAttribute = ["data-wc-field": path]
        if let format { attributes.merge(["data-wc-format": format.attribute]) }
        if let template { attributes.merge(["data-wc-template": template]) }
        return HTML.el(tag, attributes)
    }

    /// Content visible only in `states`.
    public static func show(
        _ states: State...,
        className: String? = nil,
        @HTMLBuilder content: () -> HTMLFragment
    ) -> any HTMLNode {
        var attributes: HTMLAttribute = [
            "data-wc-show": states.map(\.rawValue).joined(separator: " "),
        ]
        if let className { attributes.merge(["class": className]) }
        attributes.merge(.bool("hidden", true))
        return HTML.div(attributes) { content() }
    }

    /// The submit button: enabled when the flow is ready and every gate
    /// (`data-wc-gate` checkbox or form) holds.
    public static func submitButton(
        _ label: String,
        id: String? = nil
    ) -> any HTMLNode {
        var attributes: HTMLAttribute = [
            "class": "\(block)__submit",
            "type": "button",
            "data-wc-submit": "",
        ]
        if let id { attributes.merge(["id": id]) }
        attributes.merge(.bool("disabled", true))
        return HTML.button(attributes) { HTML.text(label) }
    }

    /// Where a submit failure's message appears.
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

    // MARK: - Configuration

    static func configJSON(
        _ model: Model
    ) -> String {
        var config: [String: JSONValue] = [
            "tokenParameter": .string(model.tokenParameter),
            "decrypt": .object([
                "url": .string(model.decrypt.url),
                "tokenField": .string(model.decrypt.tokenField),
                "dataPath": .string(model.decrypt.dataPath),
            ]),
            "submit": .object([
                "url": .string(model.submit.url),
                "body": .array(model.submit.body.map { key, source in
                    .array([.string(key), .string(source.encoded)])
                }),
            ]),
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
                "submitReportSubject": .string(model.copy.submitReportSubject),
                "reportIntro": .string(model.copy.reportIntro),
                "reportDetails": .string(model.copy.reportDetails),
                "reportPage": .string(model.copy.reportPage),
            ]),
            "statics": .object(model.statics),
        ]

        if let notifier = model.notifier {
            config["notifier"] = .string(notifier)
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
