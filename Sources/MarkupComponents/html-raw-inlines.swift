import HTML

/// Raw HTML that is only running text with inline marks (`a`, `b`, `q`, …)
/// read as nodes, so the lift keeps its links and emphasis. Not an HTML
/// parser: anything else in it (a block, a script, a tag left open) gives
/// nil, and the lift falls back to the text alone.
enum HTMLRawInlines {
    static let tags: Set<HTMLTag> = [
        .a, .b, .strong, .i, .em, .q, .code, .kbd, .samp, .span,
        .sup, .sub, .small, .mark, .abbr, .cite, .time, .s, .u,
    ]

    static func nodes(
        _ html: String
    ) -> HTMLFragment? {
        var open: [(tag: HTMLTag, attrs: HTMLAttribute, children: HTMLFragment)] = []
        var top: HTMLFragment = []

        func append(_ node: any HTMLNode) {
            if open.isEmpty { top.append(node) } else { open[open.count - 1].children.append(node) }
        }

        var rest = html[...]
        while !rest.isEmpty {
            guard let start = rest.firstIndex(of: "<") else {
                append(HTMLText(decoded(rest)))
                break
            }
            if start > rest.startIndex {
                append(HTMLText(decoded(rest[..<start])))
            }
            guard let end = tagEnd(rest[start...]) else { return nil }
            var inside = rest[rest.index(after: start)..<end]
            rest = rest[rest.index(after: end)...]

            if inside.first == "/" {
                let name = inside.dropFirst().filter { !$0.isWhitespace }
                guard let last = open.popLast(), last.tag == HTMLTag(name: String(name)) else { return nil }
                append(HTMLElement(last.tag, attrs: last.attrs, children: last.children))
                continue
            }

            if inside.last == "/" { inside = inside.dropLast() }
            let name = inside.prefix { !$0.isWhitespace }
            let tag = HTMLTag(name: String(name))
            if tag == .br {
                append(HTMLElement(.br, attrs: [:], children: []))
                continue
            }
            guard tags.contains(tag), let attrs = attributes(inside.dropFirst(name.count)) else { return nil }
            open.append((tag, attrs, []))
        }
        return open.isEmpty ? top : nil
    }

    /// The `>` that closes the tag starting at `text`, past quoted values.
    private static func tagEnd(
        _ text: Substring
    ) -> Substring.Index? {
        var quote: Character?
        for index in text.indices {
            let character = text[index]
            if let open = quote {
                if character == open { quote = nil }
            } else if character == "\"" || character == "'" {
                quote = character
            } else if character == ">" {
                return index
            }
        }
        return nil
    }

    private static func attributes(
        _ text: Substring
    ) -> HTMLAttribute? {
        var result = HTMLAttribute()
        var rest = text.drop(while: \.isWhitespace)
        while !rest.isEmpty {
            let name = rest.prefix { !$0.isWhitespace && $0 != "=" }
            guard !name.isEmpty else { return nil }
            rest = rest.dropFirst(name.count).drop(while: \.isWhitespace)
            guard rest.first == "=" else {
                result.merge(HTMLAttribute(dictionaryLiteral: (String(name), "")))
                continue
            }
            rest = rest.dropFirst().drop(while: \.isWhitespace)
            let value: Substring
            if let quote = rest.first, quote == "\"" || quote == "'" {
                rest = rest.dropFirst()
                guard let close = rest.firstIndex(of: quote) else { return nil }
                value = rest[..<close]
                rest = rest[rest.index(after: close)...]
            } else {
                value = rest.prefix { !$0.isWhitespace }
                rest = rest.dropFirst(value.count)
            }
            result.merge(HTMLAttribute(dictionaryLiteral: (String(name), decoded(value))))
            rest = rest.drop(while: \.isWhitespace)
        }
        return result
    }

    /// Character references decoded; one it doesn't know stays as written.
    private static func decoded(
        _ text: Substring
    ) -> String {
        guard text.contains("&") else { return String(text) }
        var result = ""
        var rest = text
        while let start = rest.firstIndex(of: "&") {
            result += rest[..<start]
            rest = rest[start...]
            let name = rest.dropFirst().prefix { $0.isLetter || $0.isNumber || $0 == "#" }
            let after = rest.dropFirst(name.count + 1)
            if after.first == ";", let character = character(name) {
                result.append(character)
                rest = after.dropFirst()
            } else {
                result.append("&")
                rest = rest.dropFirst()
            }
        }
        return result + rest
    }

    private static func character(
        _ name: Substring
    ) -> Character? {
        switch name {
        case "amp": return "&"
        case "lt": return "<"
        case "gt": return ">"
        case "quot": return "\""
        case "apos": return "'"
        case "nbsp": return "\u{00A0}"
        default: break
        }
        guard name.first == "#" else { return nil }
        let digits = name.dropFirst()
        let value = digits.first == "x" || digits.first == "X"
            ? UInt32(digits.dropFirst(), radix: 16)
            : UInt32(digits)
        return value.flatMap(Unicode.Scalar.init).map(Character.init)
    }
}
