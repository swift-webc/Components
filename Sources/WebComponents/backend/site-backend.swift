import Constructors
import Foundation
import HTML
import JS
import Primitives

/// The one place a site's pages talk to its back end. Components that send,
/// fetch or report (`FormFlow`, `CaptchaRuntime`, analytics) go through its
/// global (`wcBackend`) instead of calling `fetch` themselves, so the site
/// can degrade in one way when the back end is unavailable:
///
/// - It knows a state: `normal`, `readonly` (writes refused for a while),
///   `maintenance`, `unavailable` (the back end did not answer) and
///   `offline` (the visitor's connection). The state comes from the edge's
///   status document (`statusPath`, same origin, never cached) and from the
///   answers of real calls.
/// - It asks the status only when it matters: once when a visitor first
///   touches a back-end feature, right before a submission, and then again
///   while the state is not normal (with backoff, only while the tab is
///   visible). Reading a page costs nothing.
/// - A submission that cannot go out now is held, not failed: the caller
///   keeps its form editable, the body is built again when it is released,
///   and it goes out by itself when the back end is back. After a long
///   wait (`confirmAfterSeconds`) the caller is asked first. A submission
///   to a capability declared `idempotent` carries an `Idempotency-Key`,
///   the same one on every attempt (only those: the header must be in the
///   service's CORS allowed headers, or the preflight fails).
/// - Beacons (analytics) are dropped while the state is not normal, and
///   tagged with the environment (`environments`) so test and staging
///   builds stay apart from live data.
///
/// Ship it once per page before the components that use it (a site script
/// file, like the other runtimes).
public struct SiteBackend:
    ReusableComponent,
    Sendable
{
    public enum State:
        String,
        Sendable,
        CaseIterable
    {
        case normal
        case readonly
        case maintenance
        case unavailable
        case offline
    }

    /// What a back-end touchpoint does, which decides how it degrades.
    public enum Kind:
        String,
        Sendable,
        CaseIterable
    {
        /// Sends something the visitor made (a form): held while the back
        /// end is not available, released when it is back.
        case submission
        /// Fetches a short-lived token (captcha): retried when needed.
        case token
        /// Fetches data to show (availability, a lookup): reads pass in
        /// read-only; a failure shows the last result or an offline note.
        case read
        /// Fire and forget (analytics): dropped when not normal.
        case beacon
    }

    /// A declared touchpoint: what the site's pages call, and how.
    public struct Capability:
        Sendable,
        Hashable
    {
        public var id: String
        public var kind: Kind
        public var url: String
        /// The service checks an `Idempotency-Key` and allows the header
        /// in CORS; submissions to it carry one.
        public var idempotent: Bool

        public init(
            _ id: String,
            kind: Kind,
            url: String,
            idempotent: Bool = false
        ) {
            self.id = id
            self.kind = kind
            self.url = url
            self.idempotent = idempotent
        }

        public static func submission(
            _ id: String,
            url: String,
            idempotent: Bool = false
        ) -> Self {
            .init(id, kind: .submission, url: url, idempotent: idempotent)
        }

        public static func token(
            _ id: String,
            url: String
        ) -> Self {
            .init(id, kind: .token, url: url)
        }

        public static func read(
            _ id: String,
            url: String
        ) -> Self {
            .init(id, kind: .read, url: url)
        }

        public static func beacon(
            _ id: String,
            url: String
        ) -> Self {
            .init(id, kind: .beacon, url: url)
        }
    }

    /// Which environment a page runs in, from its host: the first rule
    /// whose suffix the host ends with; none matching is `live`.
    public struct Environment:
        Sendable,
        Hashable
    {
        public var hostSuffix: String
        public var name: String

        public init(
            hostSuffix: String,
            name: String
        ) {
            self.hostSuffix = hostSuffix
            self.name = name
        }
    }

    public struct Copy:
        Sendable
    {
        /// The banner while writes are refused for a while.
        public var readonlyTitle: String
        public var readonlyMessage: String
        /// The banner while the site is in maintenance (a page that was
        /// already open).
        public var maintenanceTitle: String
        public var maintenanceMessage: String
        /// The banner while the back end does not answer.
        public var unavailableTitle: String
        public var unavailableMessage: String
        /// The banner while the visitor has no connection.
        public var offlineTitle: String
        public var offlineMessage: String
        /// A short note when the back end is back and the banner clears.
        public var restoredTitle: String
        public var restoredMessage: String

        public init(
            readonlyTitle: String,
            readonlyMessage: String,
            maintenanceTitle: String,
            maintenanceMessage: String,
            unavailableTitle: String,
            unavailableMessage: String,
            offlineTitle: String,
            offlineMessage: String,
            restoredTitle: String,
            restoredMessage: String
        ) {
            self.readonlyTitle = readonlyTitle
            self.readonlyMessage = readonlyMessage
            self.maintenanceTitle = maintenanceTitle
            self.maintenanceMessage = maintenanceMessage
            self.unavailableTitle = unavailableTitle
            self.unavailableMessage = unavailableMessage
            self.offlineTitle = offlineTitle
            self.offlineMessage = offlineMessage
            self.restoredTitle = restoredTitle
            self.restoredMessage = restoredMessage
        }

        public static let english = Self(
            readonlyTitle: "Sending is paused for a moment",
            readonlyMessage: "You can keep filling in forms. Anything you send waits and goes out by itself as soon as it can.",
            maintenanceTitle: "We are doing maintenance",
            maintenanceMessage: "You can keep filling in forms. Anything you send waits and goes out by itself when we are done.",
            unavailableTitle: "Our server is not answering right now",
            unavailableMessage: "You can keep filling in forms. Anything you send waits and goes out by itself as soon as the server answers again.",
            offlineTitle: "No connection",
            offlineMessage: "You can keep filling in forms. Anything you send waits and goes out by itself when you are back online.",
            restoredTitle: "Back to normal",
            restoredMessage: "Everything works again."
        )

        public static let dutch = Self(
            readonlyTitle: "Versturen staat even stil",
            readonlyMessage: "Je kunt formulieren gewoon verder invullen. Wat je verstuurt, wacht even en gaat vanzelf weg zodra het weer kan.",
            maintenanceTitle: "We zijn bezig met onderhoud",
            maintenanceMessage: "Je kunt formulieren gewoon verder invullen. Wat je verstuurt, wacht even en gaat vanzelf weg als we klaar zijn.",
            unavailableTitle: "Onze server reageert even niet",
            unavailableMessage: "Je kunt formulieren gewoon verder invullen. Wat je verstuurt, wacht even en gaat vanzelf weg zodra de server weer reageert.",
            offlineTitle: "Geen verbinding",
            offlineMessage: "Je kunt formulieren gewoon verder invullen. Wat je verstuurt, wacht even en gaat vanzelf weg zodra je weer online bent.",
            restoredTitle: "Alles werkt weer",
            restoredMessage: "Je kunt weer gewoon versturen."
        )
    }

    public struct Model:
        Sendable
    {
        public var capabilities: [Capability]
        /// The edge's status document, same origin; nil when the site has
        /// none (then only real calls change the state). A host without it
        /// (a 404, such as an internal build) counts as normal.
        public var statusPath: String?
        public var environments: [Environment]
        /// The global the runtime installs.
        public var globalName: String
        /// The notifier global the banner goes through (`SiteNotifier`);
        /// nil shows no banner.
        public var notifier: String?
        public var copy: Copy
        /// First wait between status checks while degraded; doubles up to
        /// `pollMaxSeconds`. A `Retry-After` longer than the wait wins.
        public var pollSeconds: Int
        public var pollMaxSeconds: Int
        /// A held submission that waited longer than this asks before it
        /// goes out.
        public var confirmAfterSeconds: Int
        /// `sessionStorage` prefix for drafts.
        public var draftPrefix: String
        /// A call without an answer after this long is aborted and counts
        /// as the back end being unreachable (held, retried), instead of
        /// waiting for a proxy to give up. 0 leaves calls unbounded.
        public var requestTimeoutSeconds: Int

        public init(
            capabilities: [Capability],
            statusPath: String? = "/_status",
            environments: [Environment] = [.init(hostSuffix: ".lan", name: "staging")],
            globalName: String = "wcBackend",
            notifier: String? = nil,
            copy: Copy = .english,
            pollSeconds: Int = 30,
            pollMaxSeconds: Int = 120,
            confirmAfterSeconds: Int = 600,
            draftPrefix: String = "wc-draft:",
            requestTimeoutSeconds: Int = 20
        ) {
            self.capabilities = capabilities
            self.statusPath = statusPath
            self.environments = environments
            self.globalName = globalName
            self.notifier = notifier
            self.copy = copy
            self.pollSeconds = pollSeconds
            self.pollMaxSeconds = pollMaxSeconds
            self.confirmAfterSeconds = confirmAfterSeconds
            self.draftPrefix = draftPrefix
            self.requestTimeoutSeconds = requestTimeoutSeconds
        }
    }

    public let model: Model

    public init(
        _ model: Model
    ) {
        self.model = model
    }

    public var nodes: ReusableComponentNodes {
        .init(
            scripts: [
                JSSource(Self.source(for: model)).as_inline_script()
            ]
        )
    }

    /// The capabilities as a manifest (`backend.json` next to a build):
    /// which endpoints the site's pages talk to, and how.
    public static func manifest(
        _ model: Model
    ) -> String {
        encode(
            .object([
                "statusPath": model.statusPath.map(JSONValue.string) ?? .null,
                "capabilities": .array(model.capabilities.map { capability in
                    .object([
                        "id": .string(capability.id),
                        "kind": .string(capability.kind.rawValue),
                        "url": .string(capability.url),
                        "idempotent": .bool(capability.idempotent),
                    ])
                }),
            ]),
            pretty: true
        )
    }

    static func configJSON(
        _ model: Model
    ) -> String {
        var config: [String: JSONValue] = [
            "globalName": .string(model.globalName),
            "capabilities": .array(model.capabilities.map { capability in
                .object([
                    "id": .string(capability.id),
                    "kind": .string(capability.kind.rawValue),
                    "url": .string(capability.url),
                    "idempotent": .bool(capability.idempotent),
                ])
            }),
            "environments": .array(model.environments.map { environment in
                .object([
                    "hostSuffix": .string(environment.hostSuffix),
                    "name": .string(environment.name),
                ])
            }),
            "pollMS": .int(max(1, model.pollSeconds) * 1000),
            "pollMaxMS": .int(max(model.pollSeconds, model.pollMaxSeconds) * 1000),
            "requestTimeoutMS": .int(max(0, model.requestTimeoutSeconds) * 1000),
            "confirmAfterMS": .int(max(0, model.confirmAfterSeconds) * 1000),
            "draftPrefix": .string(model.draftPrefix),
            "copy": .object([
                "readonlyTitle": .string(model.copy.readonlyTitle),
                "readonlyMessage": .string(model.copy.readonlyMessage),
                "maintenanceTitle": .string(model.copy.maintenanceTitle),
                "maintenanceMessage": .string(model.copy.maintenanceMessage),
                "unavailableTitle": .string(model.copy.unavailableTitle),
                "unavailableMessage": .string(model.copy.unavailableMessage),
                "offlineTitle": .string(model.copy.offlineTitle),
                "offlineMessage": .string(model.copy.offlineMessage),
                "restoredTitle": .string(model.copy.restoredTitle),
                "restoredMessage": .string(model.copy.restoredMessage),
            ]),
        ]
        if let statusPath = model.statusPath { config["statusPath"] = .string(statusPath) }
        if let notifier = model.notifier { config["notifier"] = .string(notifier) }

        return encode(.object(config), pretty: false)
    }

    /// The runtime with the model's configuration, as one script.
    public static func source(
        for model: Model
    ) -> String {
        "(() => {\nconst config = \(configJSON(model));\n" + runtimeBody + "\n})();\n"
    }

    private static func encode(
        _ value: JSONValue,
        pretty: Bool
    ) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = pretty ? [.sortedKeys, .prettyPrinted] : [.sortedKeys]

        guard let data = try? encoder.encode(value),
              let json = String(data: data, encoding: .utf8)
        else {
            return "{}"
        }

        // `</script>` inside the JSON would end an inline script.
        return json.replacingOccurrences(of: "</", with: "<\\/")
    }
}
