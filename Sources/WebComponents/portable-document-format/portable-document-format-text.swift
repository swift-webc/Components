/// A stretch of text in one style.
public struct PortableDocumentFormatSpan: Sendable, Codable, Hashable {
    public let text: String
    public let bold: Bool?
    public let italic: Bool?
    public let color: PortableDocumentFormatRGBColor?
    /// An http(s), mailto or tel address; the runtime leaves out any other.
    public let link: String?

    public init(
        _ text: String,
        bold: Bool? = nil,
        italic: Bool? = nil,
        color: PortableDocumentFormatRGBColor? = nil,
        link: String? = nil
    ) {
        self.text = text
        self.bold = bold
        self.italic = italic
        self.color = color
        self.link = link
    }
}

/// Text of a document: plain, or spans with their own style.
///
/// Encodes as a string when plain, as an array of spans otherwise.
public enum PortableDocumentFormatText: Sendable, Codable, Hashable {
    case plain(String)
    case spans([PortableDocumentFormatSpan])

    public init(
        from decoder: any Decoder
    ) throws {
        let container = try decoder.singleValueContainer()

        if let text = try? container.decode(String.self) {
            self = .plain(text)
        } else {
            self = .spans(
                try container.decode([PortableDocumentFormatSpan].self)
            )
        }
    }

    public func encode(
        to encoder: any Encoder
    ) throws {
        var container = encoder.singleValueContainer()

        switch self {
        case .plain(let text):
            try container.encode(text)

        case .spans(let spans):
            try container.encode(spans)
        }
    }
}

extension PortableDocumentFormatText: ExpressibleByStringInterpolation {
    public init(
        stringLiteral value: String
    ) {
        self = .plain(value)
    }
}

extension PortableDocumentFormatText: ExpressibleByArrayLiteral {
    public init(
        arrayLiteral elements: PortableDocumentFormatSpan...
    ) {
        self = .spans(elements)
    }
}
