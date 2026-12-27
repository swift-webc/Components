import Foundation

public enum PortableDocumentFormatTemplate: String, Sendable, Codable {
    case plain_a4
    case worksheet_a4
    case field_sheet_a4
}

public enum PortableDocumentFormatTheme: String, Sendable, Codable {
    case standard
    /// A header band for a logo and title.
    case branded
}

public enum PortableDocumentFormatBlockKind: String, Sendable, Codable {
    case heading
    case paragraph
    case list
    case checklist
    case callout
    case facts
    case meters
    case table
    case image
    case rule
    case spacer
    case page_break
}

public enum PortableDocumentFormatAlignment: String, Sendable, Codable {
    case left
    case center
    case right
}

public enum PortableDocumentFormatImageEncoding: String, Sendable, Codable {
    /// Three bytes per pixel, uncompressed.
    case rgb8
    /// A JPEG file as it is; its own header gives the size.
    case jpeg
}

public struct PortableDocumentFormatPayload: Sendable, Codable {
    public let template: PortableDocumentFormatTemplate
    public let theme: PortableDocumentFormatTheme
    public let title: String
    public let subtitle: String?
    public let author: String?
    /// The document's language, for readers and screen readers; Dutch if nil.
    public let language: String?
    public let blocks: [PortableDocumentFormatBlock]
    public let sheet: PortableDocumentFormatSheet?
    public let layout: PortableDocumentFormatLayout?
    public let style: PortableDocumentFormatStyle?
    public let chrome: PortableDocumentFormatChrome?

    public init(
        template: PortableDocumentFormatTemplate = .plain_a4,
        theme: PortableDocumentFormatTheme = .standard,
        title: String,
        subtitle: String? = nil,
        author: String? = nil,
        language: String? = nil,
        blocks: [PortableDocumentFormatBlock],
        sheet: PortableDocumentFormatSheet? = nil,
        layout: PortableDocumentFormatLayout? = nil,
        style: PortableDocumentFormatStyle? = nil,
        chrome: PortableDocumentFormatChrome? = nil
    ) {
        self.template = template
        self.theme = theme
        self.title = title
        self.subtitle = subtitle
        self.author = author
        self.language = language
        self.blocks = blocks
        self.sheet = sheet
        self.layout = layout
        self.style = style
        self.chrome = chrome
    }
}

/// A page's size in points (1/72 inch).
public struct PortableDocumentFormatPageSize: Sendable, Codable, Hashable {
    public let width: Double
    public let height: Double

    public init(
        width: Double,
        height: Double
    ) {
        self.width = width
        self.height = height
    }

    public static let a4 = Self(width: 595.28, height: 841.89)
    public static let a5 = Self(width: 419.53, height: 595.28)
    public static let letter = Self(width: 612, height: 792)

    public var landscape: Self {
        .init(
            width: max(width, height),
            height: min(width, height)
        )
    }
}

public struct PortableDocumentFormatLayout: Sendable, Codable {
    /// A4 if nil.
    public let page: PortableDocumentFormatPageSize?
    public let margin: Double?
    public let headerHeight: Double?
    /// Room kept free between the content and the bottom margin; the footer
    /// itself stands in the margin.
    public let footerHeight: Double?
    public let logoSize: Double?
    public let titleSize: Double?
    public let subtitleSize: Double?
    public let headingSize: Double?
    public let bodySize: Double?
    public let smallSize: Double?
    public let lineHeight: Double?
    public let gap: Double?

    public init(
        page: PortableDocumentFormatPageSize? = nil,
        margin: Double? = nil,
        headerHeight: Double? = nil,
        footerHeight: Double? = nil,
        logoSize: Double? = nil,
        titleSize: Double? = nil,
        subtitleSize: Double? = nil,
        headingSize: Double? = nil,
        bodySize: Double? = nil,
        smallSize: Double? = nil,
        lineHeight: Double? = nil,
        gap: Double? = nil
    ) {
        self.page = page
        self.margin = margin
        self.headerHeight = headerHeight
        self.footerHeight = footerHeight
        self.logoSize = logoSize
        self.titleSize = titleSize
        self.subtitleSize = subtitleSize
        self.headingSize = headingSize
        self.bodySize = bodySize
        self.smallSize = smallSize
        self.lineHeight = lineHeight
        self.gap = gap
    }
}

public struct PortableDocumentFormatStyle: Sendable, Codable {
    public let cornerRadius: Double?
    public let borderGray: Double?
    public let ruleGray: Double?
    public let softGray: Double?
    public let calloutGray: Double?
    public let textGray: Double?
    public let mutedGray: Double?
    public let footerGray: Double?
    /// Callout rails and meter bars; a dark gray if nil.
    public let accent: PortableDocumentFormatRGBColor?

    public init(
        cornerRadius: Double? = nil,
        borderGray: Double? = nil,
        ruleGray: Double? = nil,
        softGray: Double? = nil,
        calloutGray: Double? = nil,
        textGray: Double? = nil,
        mutedGray: Double? = nil,
        footerGray: Double? = nil,
        accent: PortableDocumentFormatRGBColor? = nil
    ) {
        self.cornerRadius = cornerRadius
        self.borderGray = borderGray
        self.ruleGray = ruleGray
        self.softGray = softGray
        self.calloutGray = calloutGray
        self.textGray = textGray
        self.mutedGray = mutedGray
        self.footerGray = footerGray
        self.accent = accent
    }
}

public struct PortableDocumentFormatChrome: Sendable, Codable {
    public let logo: PortableDocumentFormatImage?
    public let headerText: String?
    public let footerItems: [String]

    public init(
        logo: PortableDocumentFormatImage? = nil,
        headerText: String? = nil,
        footerItems: [String] = []
    ) {
        self.logo = logo
        self.headerText = headerText
        self.footerItems = footerItems
    }
}

public struct PortableDocumentFormatImage: Sendable, Codable {
    public let encoding: PortableDocumentFormatImageEncoding
    public let width: Int
    public let height: Int
    public let base64: String

    public init(
        encoding: PortableDocumentFormatImageEncoding,
        width: Int,
        height: Int,
        base64: String
    ) {
        self.encoding = encoding
        self.width = max(width, 1)
        self.height = max(height, 1)
        self.base64 = base64
    }
}

public struct PortableDocumentFormatSheet: Sendable, Codable {
    public let kicker: String?
    public let lead: String?
    public let fields: [PortableDocumentFormatField]

    public init(
        kicker: String? = nil,
        lead: String? = nil,
        fields: [PortableDocumentFormatField]
    ) {
        self.kicker = kicker
        self.lead = lead
        self.fields = fields
    }
}

public struct PortableDocumentFormatField: Sendable, Codable {
    public let title: String
    public let lines: Int

    public init(
        title: String,
        lines: Int = 3
    ) {
        self.title = title
        self.lines = max(lines, 1)
    }
}

/// A label with its value.
public struct PortableDocumentFormatFact: Sendable, Codable {
    public let label: PortableDocumentFormatText
    public let value: PortableDocumentFormatText

    public init(
        label: PortableDocumentFormatText,
        value: PortableDocumentFormatText
    ) {
        self.label = label
        self.value = value
    }
}

/// A labelled bar, filled to `amount` of `maximum`.
public struct PortableDocumentFormatMeter: Sendable, Codable {
    public let label: PortableDocumentFormatText
    public let value: PortableDocumentFormatText?
    public let amount: Double
    public let maximum: Double

    public init(
        label: PortableDocumentFormatText,
        value: PortableDocumentFormatText? = nil,
        amount: Double,
        maximum: Double = 100
    ) {
        self.label = label
        self.value = value
        self.amount = amount
        self.maximum = maximum
    }
}

public struct PortableDocumentFormatColumn: Sendable, Codable {
    public let title: PortableDocumentFormatText?
    /// A proportion of the table; the text decides unless every column has one.
    public let width: Double?
    public let align: PortableDocumentFormatAlignment?

    public init(
        _ title: PortableDocumentFormatText? = nil,
        width: Double? = nil,
        align: PortableDocumentFormatAlignment? = nil
    ) {
        self.title = title
        self.width = width
        self.align = align
    }
}

/// One block as the runtime reads it: `kind` decides which fields count, so
/// blocks are made through the factories.
public struct PortableDocumentFormatBlock: Sendable, Codable {
    public private(set) var kind: PortableDocumentFormatBlockKind
    public private(set) var text: PortableDocumentFormatText?
    public private(set) var title: PortableDocumentFormatText?
    public private(set) var level: Int?
    public private(set) var align: PortableDocumentFormatAlignment?
    public private(set) var ordered: Bool?
    public private(set) var items: [PortableDocumentFormatText]?
    public private(set) var entries: [Entry]?
    public private(set) var columns: [PortableDocumentFormatColumn]?
    public private(set) var rows: [[PortableDocumentFormatText]]?
    public private(set) var image: PortableDocumentFormatImage?
    public private(set) var amount: Double?

    /// A fact, or a meter when it has an amount.
    public struct Entry: Sendable, Codable {
        public let label: PortableDocumentFormatText
        public let value: PortableDocumentFormatText?
        public let amount: Double?
        public let maximum: Double?
    }

    private init(
        _ kind: PortableDocumentFormatBlockKind
    ) {
        self.kind = kind
    }

    public static func heading(
        _ text: PortableDocumentFormatText,
        level: Int = 1,
        align: PortableDocumentFormatAlignment? = nil
    ) -> Self {
        var block = Self(.heading)
        block.text = text
        block.level = level
        block.align = align
        return block
    }

    /// A newline in the text starts a new line, an empty line stays one.
    public static func paragraph(
        _ text: PortableDocumentFormatText,
        align: PortableDocumentFormatAlignment? = nil
    ) -> Self {
        var block = Self(.paragraph)
        block.text = text
        block.align = align
        return block
    }

    public static func list(
        _ items: [PortableDocumentFormatText],
        ordered: Bool = false
    ) -> Self {
        var block = Self(.list)
        block.items = items
        block.ordered = ordered
        return block
    }

    public static func checklist(
        _ items: [PortableDocumentFormatText]
    ) -> Self {
        var block = Self(.checklist)
        block.items = items
        return block
    }

    public static func callout(
        title: PortableDocumentFormatText? = nil,
        text: PortableDocumentFormatText
    ) -> Self {
        var block = Self(.callout)
        block.title = title
        block.text = text
        return block
    }

    public static func facts(
        _ facts: [PortableDocumentFormatFact]
    ) -> Self {
        var block = Self(.facts)
        block.entries = facts.map {
            Entry(
                label: $0.label,
                value: $0.value,
                amount: nil,
                maximum: nil
            )
        }
        return block
    }

    public static func meters(
        _ meters: [PortableDocumentFormatMeter]
    ) -> Self {
        var block = Self(.meters)
        block.entries = meters.map {
            Entry(
                label: $0.label,
                value: $0.value,
                amount: $0.amount,
                maximum: $0.maximum
            )
        }
        return block
    }

    /// The head is set again on every page the table reaches.
    public static func table(
        columns: [PortableDocumentFormatColumn],
        rows: [[PortableDocumentFormatText]]
    ) -> Self {
        var block = Self(.table)
        block.columns = columns
        block.rows = rows
        return block
    }

    /// `width` is in points; the image's own size (at 96 pixels per inch) if
    /// nil, and never more than the page has room for.
    public static func image(
        _ image: PortableDocumentFormatImage,
        width: Double? = nil,
        caption: PortableDocumentFormatText? = nil,
        align: PortableDocumentFormatAlignment? = nil
    ) -> Self {
        var block = Self(.image)
        block.image = image
        block.amount = width
        block.text = caption
        block.align = align
        return block
    }

    public static func rule() -> Self {
        .init(.rule)
    }

    public static func spacer(
        _ amount: Double = 12
    ) -> Self {
        var block = Self(.spacer)
        block.amount = amount
        return block
    }

    public static func page_break() -> Self {
        .init(.page_break)
    }
}

public extension PortableDocumentFormatPayload {
    static func document(
        template: PortableDocumentFormatTemplate = .plain_a4,
        theme: PortableDocumentFormatTheme = .standard,
        title: String,
        subtitle: String? = nil,
        author: String? = nil,
        language: String? = nil,
        blocks: [PortableDocumentFormatBlock],
        sheet: PortableDocumentFormatSheet? = nil,
        layout: PortableDocumentFormatLayout? = nil,
        style: PortableDocumentFormatStyle? = nil,
        chrome: PortableDocumentFormatChrome? = nil
    ) -> Self {
        .init(
            template: template,
            theme: theme,
            title: title,
            subtitle: subtitle,
            author: author,
            language: language,
            blocks: blocks,
            sheet: sheet,
            layout: layout,
            style: style,
            chrome: chrome
        )
    }
}
