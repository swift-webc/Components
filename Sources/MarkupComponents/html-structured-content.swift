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

/// HTML whose content form is given rather than read: a widget whose HTML
/// is a shell that script fills (reviews from JSON, a search), or an
/// interactive control with no content form (`.collection([])`). Renders
/// its HTML unchanged; the lift takes `content` instead of walking it.
public struct HTMLContentProjection:
    HTMLStructuredContentProviding
{
    public let content: StructuredContent
    public let children: HTMLFragment

    public init(
        _ content: StructuredContent,
        @HTMLBuilder html: () -> [any HTMLNode]
    ) {
        self.content = content
        self.children = html()
    }

    public var structuredContent: StructuredContent {
        content
    }

    public func render(
        options: HTMLRenderOptions,
        indent: Int
    ) -> String {
        children
            .map { $0.render(options: options, indent: indent) }
            .joined()
    }
}

/// HTML nodes lifted back to StructuredContent: the inverse of
/// `StructuredContentHTML`, for pages still authored in the HTML DSL. Element
/// meaning comes from the tag (and the `data-role`, `group-title`, `quote`,
/// `verse` and `language-*` conventions `StructuredContentHTML` writes);
/// presentation (classes, layout containers) is dropped. Content the lift
/// can't read (scripts, forms, raw HTML, custom nodes) or that is hidden is
/// reported in `diagnostics`, so a page's Markdown or llms.txt projection
/// never loses content silently.
///
/// Left out without a diagnostic, because they are not the page's content:
/// navigation (`nav`), decoration (`aria-hidden="true"`), and supplements
/// (`data-supplement`: hover and reference cards that repeat what is linked
/// or listed elsewhere).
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
            /// Raw HTML that isn't inline text (`HTMLRawInlines`); kept as
            /// its text.
            case raw
            /// A custom node without `HTMLStructuredContentProviding`; kept
            /// as its rendered text.
            case opaque(String)
            /// An element marked `hidden` (shown later by script, or never);
            /// left out.
            case hidden(HTMLTag)
            /// A same-site link or image the site doesn't serve; kept as
            /// written.
            case unresolved(String)
        }

        public let kind: Kind

        public var description: String {
            switch kind {
            case .dropped(let tag): return "dropped <\(tag.name)>"
            case .raw: return "raw HTML kept as text"
            case .opaque(let type): return "\(type) kept as text"
            case .hidden(let tag): return "hidden <\(tag.name)> left out"
            case .unresolved(let url): return "unresolved \(url)"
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

    /// With `links`, URLs to declared pages become page links and same-site
    /// URLs the site doesn't serve are reported; without, every URL stays
    /// as written.
    public static func lift(
        _ nodes: HTMLFragment,
        links: Links? = nil
    ) -> Lifted {
        var walker = Walker(links: links)
        let blocks = walker.blocks(nodes)
        return Lifted(
            content: Walker.single(blocks),
            diagnostics: walker.diagnostics
        )
    }

    /// A page's content region: its `<main>` when it has one, else its body.
    public static func region(
        _ document: HTMLDocument
    ) -> HTMLFragment {
        Walker.main(in: document.body) ?? document.body
    }

    /// A page's content: its `region`.
    public static func lift(
        _ document: HTMLDocument,
        links: Links? = nil
    ) -> Lifted {
        lift(region(document), links: links)
    }
}

private struct Walker {
    let links: HTMLStructuredContent.Links?
    var diagnostics: [HTMLStructuredContent.Diagnostic] = []

    mutating func target(
        _ href: String
    ) -> StructuredContent.LinkTarget {
        guard let links else {
            return href.hasPrefix("#") ? .anchor(.init(rawValue: String(href.dropFirst()))) : .external(href)
        }
        let resolution = links.link(href)
        if case .unresolved = resolution {
            diagnostics.append(.init(kind: .unresolved(href)))
        }
        return resolution.target
    }

    mutating func image(
        _ src: String,
        alt: String
    ) -> StructuredContent {
        if let links, !links.serves(image: src) {
            diagnostics.append(.init(kind: .unresolved(src)))
        }
        return .image(source: .external(src), alt: alt)
    }

    // MARK: - Blocks

    /// The content region of a document: its `<main>`, so site chrome
    /// (header, navigation, banners, footer) stays out.
    static func main(
        in nodes: HTMLFragment
    ) -> HTMLFragment? {
        for node in nodes {
            switch node {
            case let element as HTMLElement:
                if element.tag == .main { return element.children }
                if let found = main(in: element.children) { return found }
            case let region as HTMLBundledRegion:
                if let found = main(in: region.children) { return found }
            default:
                break
            }
        }
        return nil
    }

    enum Omission {
        /// Not content: navigation, decoration, supplements.
        case silent
        /// Hidden: reported.
        case hidden
    }

    static func omission(
        _ element: HTMLElement
    ) -> Omission? {
        let attrs = element.attrs
        if element.tag == .nav
            || attrs.value(for: "data-supplement") != nil
            || attrs.value(for: "aria-hidden") == "true"
        {
            return .silent
        }
        if attrs.value(for: "hidden") != nil {
            return .hidden
        }
        return nil
    }

    /// Whether the walk goes on into `element`; records a diagnostic when
    /// it doesn't and the omission is reported.
    mutating func admits(
        _ element: HTMLElement
    ) -> Bool {
        switch Self.omission(element) {
        case nil: return true
        case .silent: return false
        case .hidden:
            diagnostics.append(.init(kind: .hidden(element.tag)))
            return false
        }
    }

    /// Inline runs between blocks become paragraphs.
    mutating func blocks(
        _ nodes: HTMLFragment
    ) -> [StructuredContent] {
        var result: [StructuredContent] = []
        var run: HTMLFragment = []

        func flush(_ walker: inout Walker) {
            defer { run = [] }
            if let images = Self.images(run) {
                // `alt=""` marks a decorative image: no content
                for image in images where !image.alt.isEmpty {
                    result.append(walker.image(image.src, alt: image.alt))
                }
                return
            }
            // tiles side by side are separate things: a list
            let links = run.filter { !Self.isWhitespace($0) }
            if links.count > 1, links.allSatisfy(Self.isCard) {
                result.append(.list(
                    style: .unordered,
                    items: links.map { .paragraph(Self.trimmed(walker.inlines([$0]))) }
                ))
                return
            }
            let inlines = Self.trimmed(walker.inlines(run))
            if !inlines.isEmpty {
                result.append(.paragraph(inlines))
            }
        }

        for node in Self.expanded(nodes) {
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
            return Self.blockTags.contains(element.tag)
                || Self.droppedTags.contains(element.tag)
                || (element.tag != .a && Self.containsBlock(element.children))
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
            if case .collection(let items) = provider.structuredContent, items.isEmpty {
                return []
            }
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

        guard admits(element) else { return [] }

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
            // labels CSS sets apart in a row
            if tag == .div, let parts = Self.row(children) {
                let texts = parts.map { Self.trimmed(inlines([$0])) }.filter { !$0.isEmpty }
                guard let first = texts.first else { return [] }
                return [.paragraph(Self.merged(texts.dropFirst().reduce(first) { row, next in
                    // a label that ends in a colon already leads to the next
                    let leads = StructuredContent.paragraph(row).plainText.hasSuffix(":")
                    return row + [.text(leads ? " " : " · ")] + next
                }))]
            }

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

    /// Terms and descriptions, also when each pair sits in its own `div`.
    /// Several terms share the description after them; several descriptions
    /// belong to the term before them.
    mutating func definitions(
        _ children: HTMLFragment
    ) -> [StructuredContent.Definition] {
        var result: [StructuredContent.Definition] = []
        var term: [StructuredContent.Inline]?
        let entries = children.compactMap { $0 as? HTMLElement }
            .flatMap { $0.tag == .div ? $0.children.compactMap { $0 as? HTMLElement } : [$0] }
        for entry in entries {
            switch entry.tag {
            case .dt:
                let next = Self.trimmed(inlines(entry.children))
                term = term.map { $0 + [.text(", ")] + next } ?? next
            case .dd:
                let description = blocks(entry.children)
                if term == nil, let last = result.popLast() {
                    let before: [StructuredContent]
                    if case .collection(let items) = last.description { before = items } else { before = [last.description] }
                    result.append(.init(term: last.term, description: Self.single(before + description)))
                } else {
                    result.append(.init(term: Self.merged(term ?? []), description: Self.single(description)))
                }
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

    /// Adjacent boxes (`span`, `a`, `div`, …) are separated by a space:
    /// their gap came from CSS, and without it `<span>v1</span><span>Beta
    /// </span>` reads `v1Beta`. So is a box next to bold text
    /// (`<strong>Title</strong><span>Summary</span>`).
    mutating func inlines(
        _ nodes: HTMLFragment,
        collapsing: Bool = true
    ) -> [StructuredContent.Inline] {
        var result: [StructuredContent.Inline] = []
        var previous: (box: Bool, bold: Bool) = (false, false)
        for node in Self.expanded(nodes) {
            let part = inline(node, collapsing: collapsing)
            guard !part.isEmpty else { continue }
            let current = (box: Self.isBox(node), bold: Self.isBold(node))
            if (current.box && (previous.box || previous.bold)) || (current.bold && previous.box) {
                result.append(.text(" "))
            }
            result += part
            previous = current
        }
        return Self.merged(result)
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
        guard admits(element) else { return [] }

        // a control that points to a description (a citation's `[1]`):
        // its label is a mark in the text
        if element.tag == .button, element.attrs.value(for: "aria-describedby") != nil {
            return inlines(children, collapsing: collapsing)
        }

        // the card that explains a label: an aside to it, in brackets
        if element.attrs.value(for: "role") == "tooltip" {
            return tooltip(children)
        }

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
            guard let href = element.attrs.value(for: "href"), !href.isEmpty else {
                return inlines(children, collapsing: collapsing)
            }
            let target = target(href)

            // a card: its title is the link; a kicker stands before it,
            // the rest describes it
            if let card = Self.card(children) {
                let kicker = Self.trimmed(inlines(card.kicker, collapsing: collapsing))
                let title = Self.trimmed(inlines(card.title, collapsing: collapsing))
                let description = Self.trimmed(inlines(card.rest, collapsing: collapsing))
                if !title.isEmpty && !(kicker.isEmpty && description.isEmpty) {
                    return Self.merged(
                        (kicker.isEmpty ? [] : kicker + [.text(" · ")])
                            + [.link(target: target, content: title)]
                            + (description.isEmpty ? [] : [.text(" — ")] + description)
                    )
                }
            }
            return [.link(target: target, content: inlines(children, collapsing: collapsing))]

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

    /// `(title; label: value; note)`: the innermost boxes in order, a
    /// `data-label` box joined to the value after it.
    mutating func tooltip(
        _ children: HTMLFragment
    ) -> [StructuredContent.Inline] {
        var result: [StructuredContent.Inline] = []
        var separator = ""
        for box in Self.innermostBoxes(children) {
            var part = Self.trimmed(inlines([box]))
            guard !part.isEmpty else { continue }
            // one sentence among others: its full stop is the bracket's
            if case .text(let last)? = part.last, last.hasSuffix(".") {
                part[part.count - 1] = .text(String(last.dropLast()))
            }
            result += [.text(separator)] + part
            separator = (box as? HTMLElement)?.attrs.value(for: "data-label") != nil ? ": " : "; "
        }
        return result.isEmpty ? [] : Self.merged([.text(" (")] + result + [.text(")")])
    }

    // MARK: - Helpers

    static func innermostBoxes(
        _ nodes: HTMLFragment
    ) -> HTMLFragment {
        nodes.filter { !isWhitespace($0) }.flatMap { node -> HTMLFragment in
            guard let element = node as? HTMLElement, element.tag != .a else { return [node] }
            let children = element.children.filter { !isWhitespace($0) }
            return !children.isEmpty && children.allSatisfy(isBox) ? innermostBoxes(children) : [node]
        }
    }

    /// Raw inline HTML as the nodes it stands for.
    static func expanded(
        _ nodes: HTMLFragment
    ) -> HTMLFragment {
        guard nodes.contains(where: { $0 is HTMLRaw }) else { return nodes }
        return nodes.flatMap { node -> HTMLFragment in
            (node as? HTMLRaw).flatMap { HTMLRawInlines.nodes($0.html) } ?? [node]
        }
    }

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

    /// Elements laid out as boxes: adjacent ones are separate words.
    static func isBox(
        _ node: any HTMLNode
    ) -> Bool {
        guard let element = node as? HTMLElement else { return false }
        return boxTags.contains(element.tag) || blockTags.contains(element.tag)
    }

    static func isBold(
        _ node: any HTMLNode
    ) -> Bool {
        guard let element = node as? HTMLElement else { return false }
        return element.tag == .strong || element.tag == .b
    }

    /// The boxes of a row of labels: two or more `span`s or `time`s and
    /// nothing else, not even space between them.
    static func row(
        _ children: HTMLFragment
    ) -> HTMLFragment? {
        let parts = children.filter { !($0 is HTMLNewline) && !($0 is HTMLComment) }
        guard parts.count > 1, parts.allSatisfy({ node in
            guard let element = node as? HTMLElement else { return false }
            return (element.tag == .span || element.tag == .time) && !containsBlock(element.children)
        }) else { return nil }
        return parts
    }

    static func isWhitespace(
        _ node: any HTMLNode
    ) -> Bool {
        if let text = node as? HTMLText { return text.text.allSatisfy(\.isWhitespace) }
        return node is HTMLComment || node is HTMLNewline
    }

    static func isCard(
        _ node: any HTMLNode
    ) -> Bool {
        guard let element = node as? HTMLElement, element.tag == .a else { return false }
        return card(element.children) != nil
    }

    /// A link's content made of two or more boxes and no loose text. The
    /// title is its heading or bold text, else its first box; what stands
    /// before the title is a kicker, what follows describes it. Parts that
    /// are not content (decoration, supplements) don't count.
    static func card(
        _ children: HTMLFragment
    ) -> (kicker: HTMLFragment, title: HTMLFragment, rest: HTMLFragment)? {
        let parts = children.filter { node in
            guard !isWhitespace(node) else { return false }
            if let element = node as? HTMLElement, case .silent? = omission(element) { return false }
            return true
        }
        // one box around them all is layout
        if parts.count == 1, let box = parts[0] as? HTMLElement, box.tag == .span || box.tag == .div {
            return card(box.children)
        }
        guard parts.count >= 2, parts.allSatisfy({ isBox($0) || isBold($0) }) else { return nil }
        let title = parts.firstIndex { isBold($0) || ($0 as? HTMLElement)?.tag.headingLevel != nil } ?? 0
        // the link says it is the title: no bold inside it
        let head = isBold(parts[title]) ? (parts[title] as? HTMLElement)?.children ?? [] : [parts[title]]
        return (Array(parts[..<title]), head, Array(parts[(title + 1)...]))
    }

    /// Whether a block element sits anywhere below: an inline element that
    /// holds one (`span` around a heading) is laid out as a block.
    static func containsBlock(
        _ nodes: HTMLFragment
    ) -> Bool {
        nodes.contains { node in
            switch node {
            case let element as HTMLElement:
                return blockTags.contains(element.tag) || containsBlock(element.children)
            case let region as HTMLBundledRegion:
                return containsBlock(region.children)
            case let group as HTMLInlineGroup:
                return containsBlock(group.children)
            default:
                return false
            }
        }
    }

    /// An inline run of only images (and whitespace) is image blocks, one
    /// per image; `picture` counts as its `img`.
    static func images(
        _ run: HTMLFragment
    ) -> [(src: String, alt: String)]? {
        let meaningful = run.filter { !isWhitespace($0) }
        guard !meaningful.isEmpty else { return nil }
        var result: [(src: String, alt: String)] = []
        for node in meaningful {
            guard var image = node as? HTMLElement else { return nil }
            if image.tag == .picture, let inner = child(image.children, .img) {
                image = inner
            }
            guard image.tag == .img, let src = image.attrs.value(for: "src") else { return nil }
            result.append((src, image.attrs.value(for: "alt") ?? ""))
        }
        return result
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

    /// Inline elements laid out as boxes (see `isBox`).
    static let boxTags: Set<HTMLTag> = [
        .span, .a, .time, .data, .img, .picture,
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
