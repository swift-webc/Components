import HTML

/// Where a docs section or item is written: the module and file, and the
/// line its declaration starts on. The compiler fills it in at the call, so
/// no page states it.
///
/// Rendered as `data-source` only while `isShown` is on, which a build
/// turns on for the pages that only we see (`PageLocator` copies it).
/// Everywhere else the pages carry nothing of it.
public struct DocsSource: Sendable, Equatable {
    @TaskLocal public static var isShown = false

    public static let attribute = "data-source"

    /// `Training/e-collars.swift`: `#fileID`, so nothing of the build
    /// machine's folders.
    public let file: String
    public let line: Int

    public init(
        file: String,
        line: Int
    ) {
        self.file = file
        self.line = line
    }

    public var description: String {
        "\(file):\(line)"
    }

    /// `attributes`, with the source while it is shown.
    func marking(
        _ attributes: HTMLAttribute
    ) -> HTMLAttribute {
        guard Self.isShown else { return attributes }
        var marked = attributes
        marked.merge([Self.attribute: description])
        return marked
    }
}
