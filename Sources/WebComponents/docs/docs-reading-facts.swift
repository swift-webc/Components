import HTML

/// What a chapter asks of its reader: minutes, topics and sources, counted
/// by the build from the rendered sections (the hero shows them, the bar's
/// "nog N min" starts from them, the head can state them).
public struct DocsReadingFacts: Sendable, Equatable {
    public let words: Int
    public let topics: Int
    public let sources: Int

    public init(
        words: Int,
        topics: Int,
        sources: Int
    ) {
        self.words = words
        self.topics = topics
        self.sources = sources
    }

    /// At 200 words a minute, never less than one.
    public var minutes: Int {
        max(1, Int((Double(words) / 200).rounded()))
    }

    /// The words a reader sees in `html`: text outside tags, skipping
    /// hidden cards (`…__card`: previews, hover cards), scripts, styles,
    /// SVG and buttons.
    public static func words(
        inHTML html: String
    ) -> Int {
        let skippedTags: Set<String> = ["script", "style", "svg", "button", "template"]
        // open elements: name and whether its text is skipped
        var stack: [(name: String, skips: Bool)] = []
        var skipping = 0
        var words = 0
        var inWord = false
        var index = html.startIndex

        func countText(_ character: Character) {
            if character.isLetter || character.isNumber {
                if !inWord { words += 1; inWord = true }
            } else if character.isWhitespace {
                inWord = false
            }
        }

        while index < html.endIndex {
            let character = html[index]
            guard character == "<" else {
                if skipping == 0 { countText(character) }
                index = html.index(after: index)
                continue
            }

            guard let close = html[index...].firstIndex(of: ">") else { break }
            let tag = html[html.index(after: index)..<close]
            index = html.index(after: close)
            inWord = false

            if tag.hasPrefix("!") || tag.hasPrefix("?") { continue }

            if tag.hasPrefix("/") {
                let name = tag.dropFirst().prefix { !$0.isWhitespace }.lowercased()
                if let last = stack.lastIndex(where: { $0.name == name }) {
                    for element in stack[last...] where element.skips { skipping -= 1 }
                    stack.removeSubrange(last...)
                }
                continue
            }

            let name = tag.prefix { !$0.isWhitespace && $0 != "/" }.lowercased()
            let selfClosing = tag.hasSuffix("/") || Self.voidTags.contains(name)
            if selfClosing { continue }

            let skips = skippedTags.contains(name) || Self.isCard(tag)
            if skips { skipping += 1 }
            stack.append((name, skips))
        }

        return words
    }

    private static let voidTags: Set<String> = ["area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "source", "track", "wbr"]

    private static func isCard(
        _ tag: Substring
    ) -> Bool {
        guard let start = tag.firstRange(of: "class=\"") else { return false }
        let rest = tag[start.upperBound...]
        let value = rest.prefix { $0 != "\"" }
        return value.split(separator: " ").contains { $0.hasSuffix("__card") }
    }
}
