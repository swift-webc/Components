import DSL
import HTML

/// A node that knows what it means. Custom `HTMLNode` types render
/// themselves, so the lift can't see inside them; conforming gives the lift
/// their content instead of their rendered text.
public protocol HTMLStructuredContentProviding:
    HTMLNode
{
    var structuredContent: StructuredContent { get }
}

/// HTML nodes lifted back to StructuredContent: the inverse of
/// `StructuredContentHTML`, for pages still authored in the HTML DSL. Element
/// meaning comes from the tag (and the `data-role`, `group-title`, `quote`,
/// `verse` and `language-*` conventions `StructuredContentHTML` writes);
/// presentation (classes, layout containers) is dropped. Content the lift
/// can't read (scripts, forms, raw HTML, custom nodes) is reported in
/// `diagnostics`, so a page's Markdown or llms.txt projection never loses
/// content silently.
///
/// This is a bridge for migration and parity: new content is authored as
/// StructuredContent and lowered, never lifted.
public enum HTMLStructuredContent {
    public struct Diagnostic:
        Sendable,
        Hashable,
        CustomStringConvertible
    {
        public enum Kind:
            Sendable,
            Hashable
        {
            /// An element with no content form (script, form, media); left out.
            case dropped(HTMLTag)
            /// Raw HTML; kept as its text.
            case raw
            /// A custom node without `HTMLStructuredContentProviding`; kept
            /// as its rendered text.
            case opaque(String)
        }

        public let kind: Kind

        public var description: String {
            switch kind {
            case .dropped(let tag): return "dropped <\(tag.name)>"
            case .raw: return "raw HTML kept as text"
            case .opaque(let type): return "\(type) kept as text"
            }
        }
    }

    public struct Lifted:
        Sendable,
        Hashable
    {
        public let content: StructuredContent
        public let diagnostics: [Diagnostic]
    }

    public static func lift(
        _ nodes: HTMLFragment
    ) -> Lifted {
        var walker = Walker()
        let blocks = walker.blocks(nodes)
        return Lifted(
            content: Walker.single(blocks),
            diagnostics: walker.diagnostics
        )
    }

    public static func lift(
        _ document: HTMLDocument
    ) -> Lifted {
        lift(document.body)
    }
}

private struct Walker {
    var diagnostics: [HTMLStructuredContent.Diagnostic] = []

    // MARK: - Blocks

    /// Inline runs between blocks become paragraphs.
    mutating func blocks(
        _ nodes: HTMLFragment
    ) -> [StructuredContent] {
        var result: [StructuredContent] = []
        var run: HTMLFragment = []

        func flush(_ walker: inout Walker) {
            defer { run = [] }
            if let image = Self.loneImage(run) {
                result.append(image)
                return
            }
            let inlines = Self.trimmed(walker.inlines(run))
            if !inlines.isEmpty {
                result.append(.paragraph(inlines))
            }
        }

        for node in nodes {
            if isBlock(node) {
                flush(&self)
                result += block(node)
            } else {
                run.append(node)
            }
        }
        flush(&self)
        return result
    }

    func isBlock(
        _ node: any HTMLNode
    ) -> Bool {
        switch node {
        case let element as HTMLElement:
            return Self.blockTags.contains(element.tag) || Self.droppedTags.contains(element.tag)
        case is HTMLRaw, is HTMLBundledRegion, is any HTMLStructuredContentProviding:
            return true
        default:
            return false
        }
    }

    mutating func block(
        _ node: any HTMLNode
    ) -> [StructuredContent] {
        switch node {
        case let provider as any HTMLStructuredContentProviding:
            return [provider.structuredContent]

        case let region as HTMLBundledRegion:
            return blocks(region.children)

        case let raw as HTMLRaw:
            diagnostics.append(.init(kind: .raw))
            let text = HTMLPlainTextCollector.collect(from: [raw])
            return text.isEmpty ? [] : [
                .native(
                    target: .html,
                    key: .init(rawValue: "raw"),
                    fallback: .paragraph([.text(text)])
                ),
            ]

        case let element as HTMLElement:
            return block(element)

        default:
            return []
        }
    }

    mutating func block(
        _ element: HTMLElement
    ) -> [StructuredContent] {
        let tag = element.tag
        let children = element.children
        let classes = element.attrs.classList

        if Self.droppedTags.contains(tag) {
            if !Self.silentTags.contains(tag) {
                diagnostics.append(.init(kind: .dropped(tag)))
            }
            return []
        }

        if let level = tag.headingLevel {
            return [
                .heading(
                    level: level,
                    anchor: Self.anchor(element),
                    content: Self.trimmed(inlines(children))
                ),
            ]
        }

        switch tag {
        case .p where classes.contains("verse"):
            return [.verse(verseLines(children))]

        case .p, .dt, .summary, .figcaption, .legend:
            let content = Self.trimmed(inlines(children))
            return content.isEmpty ? [] : [.paragraph(content)]

        case .ul, .ol:
            let items = children.compactMap { $0 as? HTMLElement }
                .filter { $0.tag == .li }
                .map { Self.single(blocks($0.children)) }
            return [.list(style: tag == .ol ? .ordered : .unordered, items: items)]

        case .blockquote:
            return [.quote(Self.single(blocks(children)))]

        case .figure where classes.contains("quote"):
            return quoteFigure(children)

        case .figure:
            let caption = Self.child(children, .figcaption).map { Self.trimmed(inlines($0.children)) }
            let content = blocks(children.filter { ($0 as? HTMLElement)?.tag != .figcaption })
            return [
                .figure(
                    anchor: Self.anchor(element),
                    content: Self.single(content),
                    caption: caption?.isEmpty == false ? caption : nil
                ),
            ]

        case .pre:
            let code = Self.child(children, .code)
            let language = code?.attrs.classList
                .first { $0.hasPrefix("language-") }
                .map { String($0.dropFirst("language-".count)) }
            return [.code(language: language, source: Self.text(children))]

        case .hr:
            return [.rule]

        case .table:
            return table(element)

        case .dl:
            return [.definitions(definitions(children))]

        case .details:
            let title = Self.child(children, .summary).map { Self.trimmed(inlines($0.children)) }
            let content = blocks(children.filter { ($0 as? HTMLElement)?.tag != .summary })
            return [.group(role: nil, title: title, content: Self.single(content))]

        case .li, .dd:
            return blocks(children)

        default:
            // layout containers carry no meaning, unless they are a group
            if let role = element.attrs.value(for: "data-role") ?? (tag == .aside ? "" : nil) {
                return group(role: role, children)
            }
            return blocks(children)
        }
    }

    /// A group as `StructuredContentHTML` writes it: an optional
    /// `p.group-title`, then the content.
    mutating func group(
        role: String,
        _ children: HTMLFragment
    ) -> [StructuredContent] {
        var rest = children[...]
        var title: [StructuredContent.Inline]?
        if let first = rest.first as? HTMLElement,
           first.tag == .p,
           first.attrs.classList.contains("group-title")
        {
            title = Self.trimmed(inlines(first.children))
            rest = rest.dropFirst()
        }
        return [
            .group(
                role: role.isEmpty ? nil : .init(rawValue: role),
                title: title,
                content: Self.single(blocks(Array(rest)))
            ),
        ]
    }

    /// `figure.quote`: a blockquote and a `— source` caption.
    mutating func quoteFigure(
        _ children: HTMLFragment
    ) -> [StructuredContent] {
        let quote = Self.child(children, .blockquote).map { Self.single(blocks($0.children)) }
        var attribution = Self.child(children, .figcaption).map { Self.trimmed(inlines($0.children)) }
        if case .text(let first)? = attribution?.first, first.hasPrefix("— ") {
            let rest = String(first.dropFirst(2))
            attribution?[0] = .text(rest)
            if rest.isEmpty { attribution?.removeFirst() }
        }
        return [.quote(quote ?? .collection([]), attribution: attribution?.isEmpty == false ? attribution : nil)]
    }

    mutating func table(
        _ element: HTMLElement
    ) -> [StructuredContent] {
        var rows: [HTMLElement] = []
        for child in element.children.compactMap({ $0 as? HTMLElement }) {
            switch child.tag {
            case .tr: rows.append(child)
            case .thead, .tbody, .tfoot: rows += child.children.compactMap { $0 as? HTMLElement }.filter { $0.tag == .tr }
            default: break
            }
        }

        func cells(_ row: HTMLElement, _ walker: inout Walker) -> [StructuredContent] {
            row.children.compactMap { $0 as? HTMLElement }
                .filter { $0.tag == .td || $0.tag == .th }
                .map { Self.single(walker.blocks($0.children)) }
        }

        let headed = rows.first.map { row in
            row.children.compactMap { $0 as? HTMLElement }.allSatisfy { $0.tag == .th }
        } ?? false
        let header = headed ? cells(rows[0], &self) : []
        let body = (headed ? rows.dropFirst() : rows[...]).map { cells($0, &self) }
        return [.table(header: header, rows: Array(body))]
    }

    mutating func definitions(
        _ children: HTMLFragment
    ) -> [StructuredContent.Definition] {
        var result: [StructuredContent.Definition] = []
        var term: [StructuredContent.Inline]?
        for child in children.compactMap({ $0 as? HTMLElement }) {
            switch child.tag {
            case .dt:
                term = Self.trimmed(inlines(child.children))
            case .dd:
                result.append(.init(term: term ?? [], description: Self.single(blocks(child.children))))
                term = nil
            default:
                break
            }
        }
        return result
    }

    /// `p.verse`: lines split at `<br>`; leading no-break spaces are indentation.
    mutating func verseLines(
        _ children: HTMLFragment
    ) -> [[StructuredContent.Inline]] {
        var lines: [HTMLFragment] = [[]]
        for child in children {
            if (child as? HTMLElement)?.tag == .br {
                lines.append([])
            } else {
                lines[lines.count - 1].append(child)
            }
        }
        return lines.map { line in
            var inlines = inlines(line, collapsing: false)
            if case .text(let first)? = inlines.first {
                let lead = first.prefix { $0 == "\u{00A0}" }.count
                inlines[0] = .text(String(repeating: " ", count: lead) + first.dropFirst(lead))
            }
            return inlines
        }
    }

    // MARK: - Inlines

    mutating func inlines(
        _ nodes: HTMLFragment,
        collapsing: Bool = true
    ) -> [StructuredContent.Inline] {
        Self.merged(nodes.flatMap { inline($0, collapsing: collapsing) })
    }

    mutating func inline(
        _ node: any HTMLNode,
        collapsing: Bool
    ) -> [StructuredContent.Inline] {
        switch node {
        case let text as HTMLText:
            return [.text(collapsing ? Self.collapsed(text.text) : text.text)]

        case let group as HTMLInlineGroup:
            return inlines(group.children, collapsing: collapsing)

        case let region as HTMLBundledRegion:
            return inlines(region.children, collapsing: collapsing)

        case is HTMLComment, is HTMLNewline, is HTMLDoctype:
            return []

        case let provider as any HTMLStructuredContentProviding:
            if case .paragraph(let content) = provider.structuredContent {
                return content
            }
            return [.text(provider.structuredContent.plainText)]

        case let raw as HTMLRaw:
            diagnostics.append(.init(kind: .raw))
            return [.text(HTMLPlainTextCollector.collect(from: [raw]))]

        case let element as HTMLElement:
            return inline(element, collapsing: collapsing)

        default:
            diagnostics.append(.init(kind: .opaque(String(describing: type(of: node)))))
            let rendered = node.render(options: .Defaults.minified(), indent: 0)
            return [.text(HTMLPlainTextCollector.collect(from: [HTMLRaw(rendered)]))]
        }
    }

    mutating func inline(
        _ element: HTMLElement,
        collapsing: Bool
    ) -> [StructuredContent.Inline] {
        let children = element.children
        if Self.droppedTags.contains(element.tag) {
            if !Self.silentTags.contains(element.tag) {
                diagnostics.append(.init(kind: .dropped(element.tag)))
            }
            return []
        }

        switch element.tag {
        case .strong, .b:
            return [.strong(inlines(children, collapsing: collapsing))]

        case .em, .i:
            return [.emphasis(inlines(children, collapsing: collapsing))]

        case .code, .kbd, .samp:
            return [.code(Self.text(children))]

        case .a:
            let content = inlines(children, collapsing: collapsing)
            guard let href = element.attrs.value(for: "href"), !href.isEmpty else {
                return content
            }
            let target: StructuredContent.LinkTarget = href.hasPrefix("#")
                ? .anchor(.init(rawValue: String(href.dropFirst())))
                : .external(href)
            return [.link(target: target, content: content)]

        case .q:
            return [.text("“")] + inlines(children, collapsing: collapsing) + [.text("”")]

        case .br:
            return [.text(" ")]

        case .img:
            let alt = element.attrs.value(for: "alt") ?? ""
            return alt.isEmpty ? [] : [.text(alt)]

        default:
            return inlines(children, collapsing: collapsing)
        }
    }

    // MARK: - Helpers

    static func single(
        _ blocks: [StructuredContent]
    ) -> StructuredContent {
        blocks.count == 1 ? blocks[0] : .collection(blocks)
    }

    static func anchor(
        _ element: HTMLElement
    ) -> StructuredContent.AnchorKey? {
        element.attrs.value(for: "id").map { .init(rawValue: $0) }
    }

    static func child(
        _ nodes: HTMLFragment,
        _ tag: HTMLTag
    ) -> HTMLElement? {
        nodes.lazy.compactMap { $0 as? HTMLElement }.first { $0.tag == tag }
    }

    /// An inline run that is only an image (and whitespace) is an image block.
    static func loneImage(
        _ run: HTMLFragment
    ) -> StructuredContent? {
        let meaningful = run.filter { node in
            if let text = node as? HTMLText { return !text.text.allSatisfy(\.isWhitespace) }
            return !(node is HTMLComment || node is HTMLNewline)
        }
        guard meaningful.count == 1,
              let image = meaningful[0] as? HTMLElement,
              image.tag == .img,
              let src = image.attrs.value(for: "src")
        else { return nil }
        return .image(source: .external(src), alt: image.attrs.value(for: "alt") ?? "")
    }

    /// Text exactly as written, for code.
    static func text(
        _ nodes: HTMLFragment
    ) -> String {
        nodes.map { node -> String in
            switch node {
            case let text as HTMLText: return text.text
            case let raw as HTMLRaw: return HTMLPlainTextCollector.collect(from: [raw], options: .init(collapseWhitespace: false))
            case let group as HTMLInlineGroup: return text(group.children)
            case let element as HTMLElement: return element.tag == .br ? "\n" : text(element.children)
            default: return ""
            }
        }.joined()
    }

    /// HTML whitespace: any run is one space.
    static func collapsed(
        _ text: String
    ) -> String {
        var result = ""
        var space = false
        for character in text {
            if character.isWhitespace && character != "\u{00A0}" {
                if !space { result.append(" ") }
                space = true
            } else {
                result.append(character)
                space = false
            }
        }
        return result
    }

    /// Adjacent text joined, empty text dropped, double spaces at joins removed.
    static func merged(
        _ inlines: [StructuredContent.Inline]
    ) -> [StructuredContent.Inline] {
        var result: [StructuredContent.Inline] = []
        for inline in inlines {
            if case .text(let text) = inline {
                if text.isEmpty { continue }
                if case .text(let previous)? = result.last {
                    let joined = previous.hasSuffix(" ") && text.hasPrefix(" ")
                        ? previous + text.dropFirst()
                        : previous + text
                    result[result.count - 1] = .text(joined)
                    continue
                }
            }
            result.append(inline)
        }
        return result
    }

    /// Whitespace at the edges of a block is layout, not content.
    static func trimmed(
        _ inlines: [StructuredContent.Inline]
    ) -> [StructuredContent.Inline] {
        var result = inlines
        if case .text(let first)? = result.first {
            let text = String(first.drop { $0 == " " })
            if text.isEmpty { result.removeFirst() } else { result[0] = .text(text) }
        }
        if case .text(let last)? = result.last {
            var text = last
            while text.hasSuffix(" ") { text.removeLast() }
            if text.isEmpty { result.removeLast() } else { result[result.count - 1] = .text(text) }
        }
        return result
    }

    static let blockTags: Set<HTMLTag> = [
        .html, .body, .main, .article, .section, .header, .footer, .nav, .aside,
        .div, .hgroup, .address, .search, .details, .summary,
        .p, .h1, .h2, .h3, .h4, .h5, .h6,
        .ul, .ol, .li, .dl, .dt, .dd,
        .blockquote, .pre, .hr, .figure, .figcaption,
        .table, .caption, .thead, .tbody, .tfoot, .tr, .th, .td,
        .fieldset, .legend,
    ]

    /// Elements with no content form.
    static let droppedTags: Set<HTMLTag> = [
        .head, .title, .meta, .link, .base, .style, .script, .noscript, .template, .slot,
        .form, .input, .button, .select, .option, .optgroup, .datalist, .textarea, .label, .output,
        .progress, .meter, .dialog,
        .iframe, .video, .audio, .track, .source, .canvas, .object, .embed, .param, .map, .area,
        .svg,
    ]

    /// Dropped without a diagnostic: they never carry page content.
    static let silentTags: Set<HTMLTag> = [
        .head, .title, .meta, .link, .base, .style, .script, .noscript, .template, .track, .source,
    ]
}
