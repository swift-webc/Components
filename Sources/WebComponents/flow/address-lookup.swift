import Constructors
import Foundation
import HTML
import JS
import Primitives

/// A Dutch address from postcode and house number: the visitor types those
/// two, the street and town fill in from the national address register
/// (PDOK Locatieserver, exact filters), and when the register has no match
/// the visitor types them; nothing is lost either way. A `FormFlow`
/// component (`address`): it gates the flow until the address is complete,
/// and its value is `{ postcode, huisnummer, straatnaam, place }`.
///
/// The postcode is written as `1234 AB` while typing. Every lookup is a
/// plain `fetch` to the provider (a third party: outside `SiteBackend`,
/// its failures only switch to typing by hand). The element announces
/// each outcome (`wc-address-lookup`, detail: status `found`, `postcode`,
/// `manual`, `error`).
public struct AddressLookup:
    ReusableComponent,
    Sendable
{
    public struct Copy:
        Sendable
    {
        public var postcodeLabel: String
        public var numberLabel: String
        public var streetLabel: String
        public var placeLabel: String
        public var automaticPlaceholder: String
        public var manualPlaceholder: String
        public var looking: String
        public var found: String
        /// Only the postcode matched: the street and town are its.
        public var foundPostcode: String
        public var manual: String
        /// Under the block while it is not complete.
        public var incomplete: String

        public init(
            postcodeLabel: String,
            numberLabel: String,
            streetLabel: String,
            placeLabel: String,
            automaticPlaceholder: String,
            manualPlaceholder: String,
            looking: String,
            found: String,
            foundPostcode: String,
            manual: String,
            incomplete: String
        ) {
            self.postcodeLabel = postcodeLabel
            self.numberLabel = numberLabel
            self.streetLabel = streetLabel
            self.placeLabel = placeLabel
            self.automaticPlaceholder = automaticPlaceholder
            self.manualPlaceholder = manualPlaceholder
            self.looking = looking
            self.found = found
            self.foundPostcode = foundPostcode
            self.manual = manual
            self.incomplete = incomplete
        }

        public static let dutch = Self(
            postcodeLabel: "Postcode",
            numberLabel: "Huisnummer",
            streetLabel: "Straatnaam",
            placeLabel: "Woonplaats",
            automaticPlaceholder: "Wordt automatisch ingevuld",
            manualPlaceholder: "Vul zelf in",
            looking: "Adres opzoeken…",
            found: "Adres gevonden.",
            foundPostcode: "Straat en woonplaats bij deze postcode ingevuld; controleer ze even.",
            manual: "We konden dit adres niet vinden. Vul je straat en woonplaats zelf in.",
            incomplete: "Vul je postcode, huisnummer, straat en woonplaats in."
        )

        public static let english = Self(
            postcodeLabel: "Postcode",
            numberLabel: "House number",
            streetLabel: "Street",
            placeLabel: "Town",
            automaticPlaceholder: "Filled in automatically",
            manualPlaceholder: "Type it in",
            looking: "Looking up the address…",
            found: "Address found.",
            foundPostcode: "Street and town for this postcode filled in; please check them.",
            manual: "We could not find this address. Please type your street and town.",
            incomplete: "Fill in your postcode, house number, street and town."
        )
    }

    public struct Model:
        Sendable
    {
        /// The ids' prefix (`<id>-postcode`, …) and the component's name.
        public var id: String
        public var name: String
        /// PDOK Locatieserver's `free` search.
        public var provider: String
        public var copy: Copy
        /// The field names (the form's own names stay the API's).
        public var postcodeName: String
        public var numberName: String
        public var streetName: String
        public var placeName: String

        public init(
            id: String,
            name: String = "address",
            provider: String = "https://api.pdok.nl/bzk/locatieserver/search/v3_1/free",
            copy: Copy = .dutch,
            postcodeName: String = "postcode",
            numberName: String = "huisnummer",
            streetName: String = "straatnaam",
            placeName: String = "place"
        ) {
            self.id = id
            self.name = name
            self.provider = provider
            self.copy = copy
            self.postcodeName = postcodeName
            self.numberName = numberName
            self.streetName = streetName
            self.placeName = placeName
        }
    }

    public static let block = "wc-address"

    public let model: Model

    public init(
        _ model: Model
    ) {
        self.model = model
    }

    public var element: any HTMLNode {
        let model = model
        let block = Self.block
        let fields = FormFields.block

        func field(
            _ name: String,
            label: String,
            role: String,
            attributes: HTMLAttribute
        ) -> any HTMLNode {
            let id = "\(model.id)-\(name)"
            var merged: HTMLAttribute = [
                "id": id,
                "name": name,
                "class": "\(fields)__input",
                "data-wc-address-part": role,
                "aria-invalid": "false",
            ]
            merged.merge(attributes)
            return HTML.div(["class": "\(fields)__field \(block)__\(role)"]) {
                HTML.label(["for": id, "class": "\(fields)__label"]) { HTML.text(label) }
                HTML.input(merged)
            }
        }

        return HTML.div([
            "id": model.id,
            "class": block,
            "data-wc-component": "address",
            "data-wc-name": model.name,
            "data-wc-gate": "",
            "data-wc-provider": model.provider,
            "data-state": "idle",
        ]) {
            HTML.el(.script, ["type": "application/json", "data-wc-address-copy": ""]) {
                HTMLRaw(Self.copyJSON(model.copy))
            }
            field(model.postcodeName, label: model.copy.postcodeLabel, role: "postcode", attributes: [
                "type": "text",
                "inputmode": "text",
                "autocomplete": "postal-code",
                "maxlength": "7",
                "placeholder": "1234 AB",
            ])
            field(model.numberName, label: model.copy.numberLabel, role: "number", attributes: [
                "type": "text",
                "inputmode": "numeric",
                "autocomplete": "address-line2",
                "maxlength": "10",
            ])
            field(model.streetName, label: model.copy.streetLabel, role: "street", attributes: HTML.attrs(
                [
                    "type": "text",
                    "autocomplete": "address-line1",
                    "placeholder": model.copy.automaticPlaceholder,
                ],
                .bool("readonly", true)
            ))
            field(model.placeName, label: model.copy.placeLabel, role: "place", attributes: HTML.attrs(
                [
                    "type": "text",
                    "autocomplete": "address-level2",
                    "placeholder": model.copy.automaticPlaceholder,
                ],
                .bool("readonly", true)
            ))
            HTML.p(["class": "\(block)__status", "role": "status", "aria-live": "polite", "data-wc-address-status": ""]) {}
        }
    }

    public var nodes: ReusableComponentNodes {
        .body([element], stylesheets: [Self.stylesheet()], scripts: [Self.runtime])
    }

    static func copyJSON(
        _ copy: Copy
    ) -> String {
        let value: JSONValue = .object([
            "automaticPlaceholder": .string(copy.automaticPlaceholder),
            "manualPlaceholder": .string(copy.manualPlaceholder),
            "looking": .string(copy.looking),
            "found": .string(copy.found),
            "foundPostcode": .string(copy.foundPostcode),
            "manual": .string(copy.manual),
            "incomplete": .string(copy.incomplete),
        ])
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        guard let data = try? encoder.encode(value),
              let json = String(data: data, encoding: .utf8)
        else {
            return "{}"
        }
        return json.replacingOccurrences(of: "</", with: "<\\/")
    }

    public static var runtime: JSScript {
        JSSource(runtimeSource).as_inline_script()
    }
}
