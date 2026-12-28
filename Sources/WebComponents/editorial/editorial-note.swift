import CSS
import Constructors
import HTML

/// What an editor still wants done to a passage, shown on the page it is
/// about: rewrite this, check that, a question. For pages we read
/// ourselves; a public build with one on a page fails
/// (`build.unpublished_node`), so a note is resolved by removing it.
///
///     EditorialNote.around(.rewrite, "Levi's own example goes here") {
///         passage
///     }
public struct EditorialNote: UnpublishedNode {
    public enum Kind: String, Sendable, CaseIterable {
        case rewrite
        case verify
        case question
        case remove
    }

    public enum Language: Sendable {
        case dutch
        case english

        func label(
            _ kind: Kind
        ) -> String {
            switch (self, kind) {
            case (.dutch, .rewrite): return "Herschrijven"
            case (.dutch, .verify): return "Controleren"
            case (.dutch, .question): return "Vraag"
            case (.dutch, .remove): return "Kan weg"
            case (.english, .rewrite): return "Rewrite"
            case (.english, .verify): return "Verify"
            case (.english, .question): return "Question"
            case (.english, .remove): return "Remove"
            }
        }
    }

    public static let block = "wc-editorial-note"

    public let kind: Kind
    public let text: String
    /// Whose note it is.
    public let by: String?
    public let language: Language

    public init(
        _ kind: Kind,
        _ text: String,
        by: String? = nil,
        language: Language = .dutch
    ) {
        self.kind = kind
        self.text = text
        self.by = by
        self.language = language
    }

    public var pending: String {
        "\(kind.rawValue): \(text)"
    }

    public func render(
        options: HTMLRenderOptions,
        indent: Int
    ) -> String {
        HTML.p([
            "class": Self.block,
            "role": "note",
            UnpublishedMark.attribute: kind.rawValue,
        ]) {
            HTML.strong { HTML.text(language.label(kind) + (by.map { " (\($0))" } ?? "")) }
            HTML.text(" " + text)
        }
        .render(options: options, indent: indent)
    }

    /// The passage with its note above it, in one frame.
    public static func around(
        _ kind: Kind,
        _ text: String,
        by: String? = nil,
        language: Language = .dutch,
        @HTMLBuilder _ passage: () -> HTMLFragment
    ) -> any HTMLNode {
        let note: HTMLFragment = [EditorialNote(kind, text, by: by, language: language)]
        let framed = note + passage()
        return HTML.div(["class": block + "__passage"]) { framed }
    }

    public static func css() -> CSSStyleSheet {
        let mark = "var(--wc-editorial-mark, #b7791f)"
        return CSSStyleSheet(
            rules: [
                CSS.rule(
                    ".\(block)__passage",
                    CSS.decl("margin", "18px 0"),
                    CSS.decl("padding", "14px 18px"),
                    CSS.decl("border", "2px dashed \(mark)"),
                    CSS.decl("border-radius", "10px")
                ),
                CSS.rule(
                    ".\(block)",
                    CSS.decl("margin", "0 0 14px"),
                    CSS.decl("padding", "8px 12px"),
                    CSS.decl("border-radius", "6px"),
                    CSS.decl("background", "color-mix(in srgb, \(mark) 16%, transparent)"),
                    CSS.decl("font-size", ".9rem"),
                    CSS.decl("line-height", "1.45")
                ),
            ]
        )
    }
}
