import HTML

/// Trusted inline HTML with citations in it, written as one string:
/// `"\(paper.cited("Dale (2017)")) tested <b>1,156 dogs</b>"`. The markup
/// stays markup and each citation stays a node, so `CitationResolver`
/// finds it.
public struct CitedHTML: Sendable, ExpressibleByStringInterpolation {
    public let nodes: HTMLFragment

    public init(
        stringLiteral value: String
    ) {
        self.nodes = value.isEmpty ? [] : [HTML.raw(value)]
    }

    public init(
        stringInterpolation: StringInterpolation
    ) {
        self.nodes = stringInterpolation.finished()
    }

    /// One node, printed without space between its parts.
    public var inline: any HTMLNode {
        HTMLInlineGroup(nodes)
    }

    public struct StringInterpolation: StringInterpolationProtocol {
        private var nodes: HTMLFragment = []
        private var markup = ""

        public init(
            literalCapacity: Int,
            interpolationCount: Int
        ) {
            markup.reserveCapacity(literalCapacity)
        }

        public mutating func appendLiteral(
            _ literal: String
        ) {
            markup += literal
        }

        /// Trusted markup, as in the literal around it.
        public mutating func appendInterpolation(
            _ html: String
        ) {
            markup += html
        }

        public mutating func appendInterpolation(
            _ number: Int
        ) {
            markup += String(number)
        }

        public mutating func appendInterpolation(
            _ node: some HTMLNode
        ) {
            flush()
            nodes.append(node)
        }

        private mutating func flush() {
            guard !markup.isEmpty else { return }
            nodes.append(HTML.raw(markup))
            markup = ""
        }

        fileprivate func finished() -> HTMLFragment {
            var copy = self
            copy.flush()
            return copy.nodes
        }
    }
}

public extension DefaultStringInterpolation {
    /// A citation in a plain string would print its description and drop
    /// out of the references.
    @available(*, unavailable, message: "A citation is lost in a plain String. Use CitedHTML, as DocsProse's `cited:` functions do.")
    mutating func appendInterpolation(
        _ citation: Citation
    ) {}
}
