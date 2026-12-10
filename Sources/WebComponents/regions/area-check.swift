import CSS
import Constructors
import DSL
import Foundation
import HTML
import JS

/// "Komen jullie bij mij?": a place field with an answer. The known places
/// (and their municipalities) each sit in a zone; the answer is the zone's
/// notice, in the status roles (success, info, warning), with the place's
/// name in it and an action. A place it doesn't know gets the `unknown`
/// zone. Matching ignores case, accents, "gemeente" and hyphens, and takes
/// the one place a beginning points to ("alkm" → Alkmaar). The field
/// suggests the known places as you type.
///
/// With a `lookup` (PDOK's Locatieserver for the Netherlands), a postcode
/// ("1822 BK", or "1822") is looked up to its place and municipality, the
/// field is filled with the place, and the answer says where it lies; a
/// place it doesn't know ("Oudorp") is looked up to its municipality the
/// same way. Only what was typed is sent, and only on Check. Without an
/// answer from the lookup it answers as without one.
///
/// Without script the form does nothing; the page should say the same in
/// words (the place lists).
public struct AreaCheck: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-area-check"

    public enum Token: String, CaseIterable, Sendable {
        case ground
        case ink
        case muted
        case edge
        case field
        case field_edge = "field-edge"
        case button
        case button_ink = "button-ink"
        case radius
        case success
        case info
        case warning
        /// The answer's colour: set per tone from the three above.
        case tone
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .ground: return .role(.color(.surface_raised))
        case .ink: return .role(.color(.text))
        case .muted: return .role(.color(.text_muted))
        case .edge: return .role(.color(.border_subtle))
        case .field: return .role(.color(.surface))
        case .field_edge: return .role(.color(.border))
        case .button: return .role(.color(.action))
        case .button_ink: return .role(.color(.action_contrast))
        case .radius: return .role(.radius(.m))
        case .success: return .role(.color(.success))
        case .info: return .role(.color(.info))
        case .warning: return .role(.color(.warning))
        case .tone: return .role(.color(.info))
        }
    }

    public struct Zone: Sendable, Hashable, Encodable {
        public enum Tone: String, Sendable, Hashable, CaseIterable, Encodable {
            case success
            case info
            case warning
        }

        public let id: String
        /// "{place}" is the place as known: "Ja, we komen naar {place}".
        public let title: String
        public let message: String
        public let tone: Tone
        public let actionLabel: String?
        public let actionHref: String?

        public init(
            id: String,
            title: String,
            message: String,
            tone: Tone,
            actionLabel: String? = nil,
            actionHref: String? = nil
        ) {
            self.id = id
            self.title = title
            self.message = message
            self.tone = tone
            self.actionLabel = actionLabel
            self.actionHref = actionHref
        }
    }

    public struct Entry: Sendable, Hashable {
        public let name: String
        public let zone: String
        /// Shown in the suggestions (places), or only matched (municipalities).
        public let suggested: Bool

        public init(
            _ name: String,
            zone: String,
            suggested: Bool = true
        ) {
            self.name = name
            self.zone = zone
            self.suggested = suggested
        }
    }

    /// Where a postcode or an unknown place is looked up.
    public enum Lookup: String, Sendable, Hashable {
        /// PDOK Locatieserver: Dutch postcodes, places and municipalities.
        case pdok = "https://api.pdok.nl/bzk/locatieserver/search/v3_1/free"
    }

    public struct Copy: Sendable, Hashable {
        public var label: String
        public var placeholder: String
        public var submit: String
        /// When the field is empty.
        public var empty: String
        /// While the lookup answers.
        public var searching: String
        /// What the lookup found: `{query}`, `{place}`, `{municipality}`.
        public var found: String
        /// What the lookup found, the place being its municipality.
        public var foundPlace: String

        public init(
            label: String,
            placeholder: String,
            submit: String,
            empty: String,
            searching: String,
            found: String,
            foundPlace: String
        ) {
            self.label = label
            self.placeholder = placeholder
            self.submit = submit
            self.empty = empty
            self.searching = searching
            self.found = found
            self.foundPlace = foundPlace
        }

        public static let dutch = Copy(
            label: "Waar woon je?",
            placeholder: "Plaats, gemeente of postcode",
            submit: "Check",
            empty: "Vul je woonplaats of postcode in.",
            searching: "Even zoeken…",
            found: "{query} ligt in {place}, gemeente {municipality}.",
            foundPlace: "{query} ligt in de gemeente {municipality}."
        )
        public static let english = Copy(
            label: "Where do you live?",
            placeholder: "Town, municipality or postcode",
            submit: "Check",
            empty: "Enter your town or postcode.",
            searching: "Looking it up…",
            found: "{query} is in {place}, municipality of {municipality}.",
            foundPlace: "{query} is in the municipality of {municipality}."
        )
    }

    public let entries: [Entry]
    public let zones: [Zone]
    /// For a place not in the entries.
    public let unknown: Zone
    public let id: String
    public let copy: Copy
    public let lookup: Lookup?

    public init(
        entries: [Entry],
        zones: [Zone],
        unknown: Zone,
        id: String = "wc-area-check",
        copy: Copy = .dutch,
        lookup: Lookup? = nil
    ) {
        self.lookup = lookup
        self.entries = entries
        self.zones = zones
        self.unknown = unknown
        self.id = id
        self.copy = copy
    }

    public static func element(
        _ name: String
    ) -> String {
        block + "__" + name
    }

    struct Data: Encodable {
        let entries: [String: String]
        let names: [String: String]
        let zones: [String: Zone]
        let unknown: Zone
        let empty: String
        let lookup: String?
        let searching: String
        let found: String
        let foundPlace: String
    }

    /// The lookup as JSON, safe inside `<script>`.
    @_spi(Testing) public var data: String {
        var lookup: [String: String] = [:]
        var names: [String: String] = [:]
        for entry in entries {
            let key = Self.normalized(entry.name)
            guard lookup[key] == nil else { continue }
            lookup[key] = entry.zone
            names[key] = entry.name
        }
        let payload = Data(
            entries: lookup,
            names: names,
            zones: Dictionary(zones.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first }),
            unknown: unknown,
            empty: copy.empty,
            lookup: self.lookup?.rawValue,
            searching: copy.searching,
            found: copy.found,
            foundPlace: copy.foundPlace
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let json = (try? encoder.encode(payload)).map { String(decoding: $0, as: UTF8.self) } ?? "{}"
        return json.replacingOccurrences(of: "</", with: "<\\/")
    }

    /// As the script matches: lower case, no accents, no "gemeente", single spaces.
    @_spi(Testing) public static func normalized(
        _ text: String
    ) -> String {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "nl_NL")).lowercased()
        let spaced = folded.replacingOccurrences(of: "-", with: " ").replacingOccurrences(of: "'", with: "")
        let words = spaced.split(whereSeparator: \.isWhitespace).filter { $0 != "gemeente" }
        return words.joined(separator: " ")
    }

    public var nodes: ReusableComponentNodes {
        .body([node()], stylesheets: [Self.css()], scripts: [Self.script])
    }

    public func node() -> any HTMLNode {
        let e = Self.element
        let field = id + "-place"
        let list = id + "-places"
        let suggestions = Array(Set(entries.filter(\.suggested).map(\.name))).sorted()
        return HTML.el(.form, HTML.attrs(["class": Self.block, "data-area-check": "", "id": id], .bool("novalidate", true))) {
            HTML.el(.label, ["class": e("label"), "for": field]) { HTML.text(copy.label) }
            HTML.div(["class": e("row")]) {
                HTML.el(.input, ["id": field, "class": e("field"), "type": "text", "name": "plaats", "list": list, "autocomplete": lookup == nil ? "address-level2" : "off", "placeholder": copy.placeholder, "enterkeyhint": "search"])
                HTML.button(["type": "submit", "class": e("submit")]) { HTML.text(copy.submit) }
            }
            HTML.el(.datalist, ["id": list]) {
                for name in suggestions {
                    HTML.el(.option, ["value": name])
                }
            }
            HTML.div(HTML.attrs(["class": e("answer"), "aria-live": "polite"], .bool("hidden", true))) {}
            HTML.el(.script, ["type": "application/json", "class": e("data")]) { HTML.raw(data) }
        }
    }

    public static func css() -> CSSStyleSheet {
        func e(_ name: String) -> String { "." + element(name) }
        let strong = themeValue(.weight(.strong))
        let fast = themeValue(.duration(.fast))

        var rules: [CSSRule] = [
            themedRule("." + block, "display: grid; gap: 10px; margin: 0; color: \(token(.ink))"),
            themedRule(e("label"), "font-weight: \(strong)"),
            themedRule(e("row"), "display: flex; gap: 8px"),
            themedRule(e("field"), "flex: 1 1 auto; min-width: 0; min-height: 48px; padding: 10px 14px; border: 1px solid \(token(.field_edge)); border-radius: \(token(.radius)); background: \(token(.field)); color: \(token(.ink)); font: inherit; font-size: 1rem"),
            themedRule(e("field") + "::placeholder", "color: \(token(.muted))"),
            themedRule(e("field") + ":focus-visible", "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 1px"),
            themedRule(e("submit"), "flex: 0 0 auto; min-height: 48px; padding: 10px 20px; border: 0; border-radius: \(token(.radius)); background: \(token(.button)); color: \(token(.button_ink)); font: inherit; font-weight: \(strong); cursor: pointer; transition: filter \(fast) ease"),
            themedRule(e("submit") + ":hover", "filter: brightness(1.08)"),
            themedRule(e("submit") + ":focus-visible", "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 2px"),
            themedRule(e("answer"), "display: grid; gap: 4px; padding: 14px 16px; border: 1px solid \(token(.tone)); border-left-width: 4px; border-radius: \(token(.radius)); background: color-mix(in oklab, \(token(.tone)) 10%, \(token(.ground)))"),
            themedRule(e("answer") + "[hidden]", "display: none"),
            themedRule(e("answer") + " strong", "font-weight: \(strong)"),
            themedRule(e("answer") + " p", "margin: 0; color: \(token(.muted))"),
            themedRule(e("answer") + "[aria-busy=true]", "\(variable(.tone)): \(token(.muted))"),
            themedRule(e("answer") + " a", "justify-self: start; margin-top: 4px; color: \(token(.ink)); font-weight: \(strong)"),
        ]
        for tone in Zone.Tone.allCases {
            rules.append(themedRule(e("answer") + "[data-tone-status=\(tone.rawValue)]", "\(variable(.tone)): \(token(Token(rawValue: tone.rawValue)!))"))
        }
        return CSSStyleSheet(rules: rules, media: [
            CSS.media("(max-width: 420px)", themedRule(e("row"), "flex-direction: column")),
        ])
    }

    public static var script: JSScript {
        JSSource(source).as_inline_script()
    }

    static let source = #"""
(() => {
  const normalized = (text) => text.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase()
    .replace(/-/g, ' ').replace(/'/g, '').split(/\s+/).filter((w) => w && w !== 'gemeente').join(' ');
  document.querySelectorAll('[data-area-check]').forEach((form) => {
    if (form.__wcAreaCheck) return;
    form.__wcAreaCheck = true;
    const source = form.querySelector('.wc-area-check__data');
    const field = form.querySelector('.wc-area-check__field');
    const answer = form.querySelector('.wc-area-check__answer');
    if (!source || !field || !answer) return;
    let data;
    try { data = JSON.parse(source.textContent); } catch (_) { return; }
    const keys = Object.keys(data.entries);
    const find = (text) => {
      const key = normalized(text);
      if (!key) return null;
      if (data.entries[key]) return key;
      const starts = keys.filter((k) => k.startsWith(key));
      return starts.length === 1 ? starts[0] : null;
    };
    const show = (zone, place, detail) => {
      answer.replaceChildren();
      answer.removeAttribute('aria-busy');
      answer.dataset.toneStatus = zone.tone;
      const title = document.createElement('strong');
      title.textContent = zone.title.replaceAll('{place}', place);
      answer.append(title);
      if (detail) {
        const p = document.createElement('p');
        p.textContent = detail;
        answer.append(p);
      }
      if (zone.message) {
        const p = document.createElement('p');
        p.textContent = zone.message.replaceAll('{place}', place);
        answer.append(p);
      }
      if (zone.actionLabel && zone.actionHref) {
        const a = document.createElement('a');
        a.href = zone.actionHref;
        a.textContent = zone.actionLabel;
        answer.append(a);
      }
      answer.hidden = false;
    };
    // a place or municipality from the lookup, as an entry: the place
    // itself, else its municipality
    const exact = (text) => { const key = normalized(text); return data.entries[key] ? key : null; };
    const postcode = /^(\d{4})\s*([a-z]{2})?$/i;
    let pending = null;
    const look = async (text) => {
      const match = text.match(postcode);
      const query = match ? (match[1] + (match[2] ? match[2].toUpperCase() : '')) : text;
      const url = new URL(data.lookup);
      url.searchParams.set('q', query);
      url.searchParams.set('fq', match ? 'type:postcode' : 'type:woonplaats');
      url.searchParams.set('rows', '1');
      url.searchParams.set('fl', 'woonplaatsnaam,gemeentenaam,postcode');
      pending?.abort();
      pending = new AbortController();
      const response = await fetch(url, { signal: pending.signal });
      if (!response.ok) return null;
      const doc = (await response.json())?.response?.docs?.[0];
      if (!doc || !doc.woonplaatsnaam) return null;
      const shown = match ? (match[2] ? match[1] + ' ' + match[2].toUpperCase() : match[1]) : doc.woonplaatsnaam;
      return { query: shown, place: doc.woonplaatsnaam, municipality: doc.gemeentenaam || doc.woonplaatsnaam, postcode: Boolean(match) };
    };
    const answerFound = (found) => {
      const key = exact(found.place) || exact(found.municipality);
      const line = (found.postcode ? data.found : data.foundPlace)
        .replaceAll('{query}', found.query).replaceAll('{place}', found.place).replaceAll('{municipality}', found.municipality);
      // a postcode fills the field with its place
      if (found.postcode) field.value = found.place;
      show(key ? (data.zones[data.entries[key]] || data.unknown) : data.unknown, found.place, line);
    };
    form.addEventListener('submit', async (e) => {
      e.preventDefault();
      const text = field.value.trim();
      if (!text) {
        show({ tone: 'info', title: data.empty, message: '' }, '');
        field.focus();
        return;
      }
      const isPostcode = postcode.test(text);
      const key = isPostcode ? null : find(text);
      if (key) { show(data.zones[data.entries[key]] || data.unknown, data.names[key]); return; }
      if (!data.lookup) { show(data.unknown, text); return; }
      show({ tone: 'info', title: data.searching, message: '' }, '');
      answer.setAttribute('aria-busy', 'true');
      try {
        const found = await look(text);
        if (found) answerFound(found);
        else show(data.unknown, text);
      } catch (error) {
        if (error?.name !== 'AbortError') show(data.unknown, text);
      }
    });
    // a suggestion picked from the list answers at once
    field.addEventListener('change', () => { if (find(field.value) && data.entries[normalized(field.value)]) form.requestSubmit(); });
  });
})();
"""#
}
