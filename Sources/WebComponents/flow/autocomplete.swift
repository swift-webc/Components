import Foundation
import HTML
import JS
import Primitives

/// Suggestions under a text field from a known list (dog breeds, cities):
/// an ARIA combobox whose list opens while the visitor types, matched
/// forgivingly (accents, word order, small typos, aliases). Free text stays
/// allowed; a suggestion is only taken when the visitor picks it.
///
/// A field opts in with `data-wc-autocomplete="<list>"` (`FormFields`
/// `.input(…, suggestions:)` renders it); the list comes from
/// `List.script` (a site script file, cached) or `List.inline` (in the page).
/// The runtime (`runtime`, once per page) enhances every such field.
public enum Autocomplete {
    /// A named list of options; `aliases` maps another name (a translation,
    /// a common misspelling) to its option, shown beside the match.
    public struct List:
        Sendable
    {
        public var name: String
        public var options: [String]
        public var aliases: [String: String]
        /// Suggestions shown at most.
        public var limit: Int
        /// The locale ties are sorted in.
        public var locale: String

        public init(
            name: String,
            options: [String],
            aliases: [String: String] = [:],
            limit: Int = 12,
            locale: String = "en"
        ) {
            self.name = name
            self.options = options
            self.aliases = aliases
            self.limit = limit
            self.locale = locale
        }

        var json: String {
            let value: JSONValue = .object([
                "options": .array(options.map(JSONValue.string)),
                "aliases": .object(aliases.mapValues(JSONValue.string)),
                "limit": .int(max(1, limit)),
                "locale": .string(locale),
            ])
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
            guard let data = try? encoder.encode(value),
                  let json = String(data: data, encoding: .utf8)
            else {
                return "{}"
            }
            // `</script>` inside the JSON would end the element.
            return json.replacingOccurrences(of: "</", with: "<\\/")
        }

        var nameLiteral: String {
            let encoder = JSONEncoder()
            guard let data = try? encoder.encode(name),
                  let literal = String(data: data, encoding: .utf8)
            else {
                return "\"\""
            }
            return literal
        }

        /// The list as script source registering it for the runtime
        /// (`window.wcAutocompleteLists`); ship it as a site script file.
        public var scriptSource: String {
            "(window.wcAutocompleteLists = window.wcAutocompleteLists || {})[\(nameLiteral)] = \(json);\n"
        }

        public var script: JSScript {
            JSSource(scriptSource).as_inline_script()
        }

        /// The list in the page, as a JSON script element.
        public var inline: any HTMLNode {
            HTML.el(.script, ["type": "application/json", "data-wc-autocomplete-list": name]) {
                HTMLRaw(json)
            }
        }
    }

    public static var runtime: JSScript {
        JSSource(runtimeSource).as_inline_script()
    }
}
