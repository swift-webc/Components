import CSS
import Foundation
import HTML

/// Differences a plan shows: what the site says or does now against what
/// another place says, or what is proposed. Three kinds, each a figure
/// of its own or inside a matter (`MatterList`):
///
/// - `WordingDiff`: two wordings, word by word (copy, promises);
/// - `ValueDiff`: one value read from several places, the places that
///   disagree marked (prices, periods, names), with a proposed value;
/// - `OrderDiff`: two orders of the same things (a page's sections, a
///   flow's steps), what was added, removed, moved or renamed.
///
/// Read the "now" side from the code where it can be, so the difference
/// goes away when the code changes.
/// Labels and notes are trusted HTML; compared text is escaped.
public enum PlanDiff {
    /// The pairs of positions a longest common subsequence of `a` and
    /// `b` keeps, in order.
    static func common(
        _ a: [String],
        _ b: [String]
    ) -> [(Int, Int)] {
        let n = a.count
        let m = b.count
        guard n > 0, m > 0 else { return [] }
        var table = Array(repeating: Array(repeating: 0, count: m + 1), count: n + 1)
        for i in stride(from: n - 1, through: 0, by: -1) {
            for j in stride(from: m - 1, through: 0, by: -1) {
                table[i][j] = a[i] == b[j] ? table[i + 1][j + 1] + 1 : max(table[i + 1][j], table[i][j + 1])
            }
        }
        var pairs: [(Int, Int)] = []
        var i = 0
        var j = 0
        while i < n, j < m {
            if a[i] == b[j] {
                pairs.append((i, j))
                i += 1
                j += 1
            } else if table[i + 1][j] >= table[i][j + 1] {
                i += 1
            } else {
                j += 1
            }
        }
        return pairs
    }

    public static func escape(
        _ text: String
    ) -> String {
        UXFlowFigure.escape(text)
    }

    static var rules: [CSSRule] {
        let r = PlanningStyle.rule
        return [
            r(".wc-diff", "--wc-diff-add: light-dark(#1f7a3f, #5cc983); --wc-diff-del: light-dark(#b42318, #f97066); --wc-diff-mov: light-dark(#93590b, #e9b04f); margin: 22px 0; font-family: var(--wc-font-body, inherit); font-size: .92rem; line-height: 1.55"),
            r(".wc-diff figcaption, .wc-diff__caption", "margin-top: 10px; color: color-mix(in oklab, var(--wc-color-text-muted) 77%, var(--wc-color-text)); font-size: .84rem; line-height: 1.5"),
            r(".wc-diff__k", "display: block; margin-bottom: 4px; color: var(--wc-color-text-muted); font-size: .68rem; font-weight: 600; letter-spacing: .1em; text-transform: uppercase"),
            r(".wc-diff__k a", "color: inherit"),
            r(".wc-diff ins, .wc-diff del", "padding: 1px 3px; border-radius: 4px; text-decoration: none"),
            r(".wc-diff del", "background: color-mix(in oklab, var(--wc-diff-del) 16%, transparent); color: var(--wc-diff-del); text-decoration: line-through; text-decoration-thickness: 1px"),
            r(".wc-diff ins", "background: color-mix(in oklab, var(--wc-diff-add) 18%, transparent); color: var(--wc-diff-add)"),

            // wording: the two texts one above the other, a rule between
            r(".wc-diff__words", "border: 1px solid var(--wc-color-border-subtle); border-radius: 10px; background: var(--wc-color-surface-raised); overflow: hidden"),
            r(".wc-diff__side", "padding: 12px 16px"),
            r(".wc-diff__side + .wc-diff__side", "border-top: 1px dashed var(--wc-color-border-subtle)"),
            r(".wc-diff__side p", "margin: 0 !important; font-family: var(--wc-font-body, inherit); font-size: 1.02rem; line-height: 1.6"),
            r(".wc-diff__side--before .wc-diff__k::before", "content: \"−\"; margin-right: 6px; color: var(--wc-diff-del)"),
            r(".wc-diff__side--after .wc-diff__k::before", "content: \"+\"; margin-right: 6px; color: var(--wc-diff-add)"),
            r(".wc-diff__words figcaption", "margin: 0; padding: 10px 16px; border-top: 1px solid var(--wc-color-border-subtle); background: var(--wc-color-surface-soft)"),
            r(".wc-diff__same", "color: var(--wc-color-text-muted); font-style: italic"),

            // values: one row per value, a column per place it is read from
            r(".wc-diff__values", "border: 1px solid var(--wc-color-border-subtle); border-radius: 10px; background: var(--wc-color-surface-raised); overflow-x: auto"),
            r(".wc-diff__values table", "width: 100%; border-collapse: collapse"),
            r(".wc-diff__values th", "padding: 9px 14px; text-align: left; vertical-align: bottom; color: var(--wc-color-text-muted); font-size: .68rem; font-weight: 600; letter-spacing: .08em; text-transform: uppercase; border-bottom: 1px solid var(--wc-color-border-subtle)"),
            r(".wc-diff__values th a", "color: inherit"),
            r(".wc-diff__values td", "padding: 9px 14px; vertical-align: top; border-bottom: 1px solid var(--wc-color-border-subtle)"),
            r(".wc-diff__values tr:last-child td", "border-bottom: 0"),
            r(".wc-diff__values td:first-child", "color: color-mix(in oklab, var(--wc-color-text-muted) 77%, var(--wc-color-text)); font-weight: 600; white-space: nowrap"),
            r(".wc-diff__agree td", "color: var(--wc-color-text-muted)"),
            r(".wc-diff__differ td.wc-diff__v", "color: var(--wc-color-text)"),
            r(".wc-diff__values td.wc-diff__v", "white-space: nowrap"),
            r(".wc-diff__differ td.wc-diff__v span", "padding: 1px 6px; border-radius: 5px; background: color-mix(in oklab, var(--wc-diff-mov) 16%, transparent); box-shadow: inset 0 -1.5px 0 var(--wc-diff-mov)"),
            r(".wc-diff__values td.wc-diff__p", "color: var(--wc-diff-add); font-weight: 600; white-space: nowrap"),
            r(".wc-diff__values td.wc-diff__p::before", "content: \"→ \"; color: var(--wc-color-text-muted); font-weight: 400"),
            r(".wc-diff__values th.wc-diff__p", "color: var(--wc-diff-add)"),
            r(".wc-diff__tally", "display: flex; align-items: center; gap: 8px; padding: 9px 14px; border-bottom: 1px solid var(--wc-color-border-subtle); background: var(--wc-color-surface-soft); color: color-mix(in oklab, var(--wc-color-text-muted) 77%, var(--wc-color-text)); font-size: .84rem"),
            r(".wc-diff__tally b", "color: var(--wc-color-text)"),
            r(".wc-diff__dot", "width: 8px; height: 8px; border-radius: 50%; background: var(--wc-diff-mov)"),
            r(".wc-diff__tally--agree .wc-diff__dot", "background: var(--wc-diff-add)"),

            // order: the two orders side by side, each item marked
            r(".wc-diff__order", "display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 12px"),
            r(".wc-diff__col", "padding: 12px 14px; border: 1px solid var(--wc-color-border-subtle); border-radius: 10px; background: var(--wc-color-surface-raised)"),
            r(".wc-diff__col ol", "margin: 0; padding: 0; list-style: none; counter-reset: wc-diff"),
            r(".wc-diff__col li", "position: relative; margin: 0; padding: 5px 0 5px 28px; counter-increment: wc-diff; border-top: 1px solid var(--wc-color-border-subtle)"),
            r(".wc-diff__col li:first-child", "border-top: 0"),
            r(".wc-diff__col li::before", "content: counter(wc-diff); position: absolute; left: 0; top: 5px; width: 20px; color: var(--wc-color-text-muted); font-variant-numeric: tabular-nums; text-align: right"),
            r(".wc-diff__mark", "margin-left: 6px; padding: 0 6px; border-radius: 999px; font-size: .68rem; font-weight: 600; letter-spacing: .04em; text-transform: uppercase; white-space: nowrap; color: var(--wc-color-surface-raised)"),
            r(".wc-diff__o--removed", "color: var(--wc-diff-del)"),
            r(".wc-diff__o--removed .wc-diff__label", "text-decoration: line-through"),
            r(".wc-diff__o--removed .wc-diff__mark", "background: var(--wc-diff-del)"),
            r(".wc-diff__o--added", "color: var(--wc-diff-add)"),
            r(".wc-diff__o--added .wc-diff__mark", "background: var(--wc-diff-add)"),
            r(".wc-diff__o--moved .wc-diff__mark, .wc-diff__o--changed .wc-diff__mark", "background: var(--wc-diff-mov)"),
            r(".wc-diff__o--same", "color: color-mix(in oklab, var(--wc-color-text-muted) 77%, var(--wc-color-text))"),
            r(".wc-diff__was", "display: block; color: var(--wc-color-text-muted); font-size: .8rem"),
        ]
    }

    static var media: [CSSRule] {
        [PlanningStyle.rule(".wc-diff__order", "grid-template-columns: 1fr")]
    }
}

/// Two wordings of the same thing, word by word: what the first has that
/// the second doesn't is struck, what the second adds is marked.
public struct WordingDiff: Sendable {
    public struct Side: Sendable {
        /// Where this wording is, or "Proposed" (trusted HTML).
        public let label: String
        /// The wording itself, plain text.
        public let text: String

        public init(
            label: String,
            text: String
        ) {
            self.label = label
            self.text = text
        }
    }

    let before: Side
    let after: Side
    let note: String?

    public init(
        before: Side,
        after: Side,
        note: String? = nil
    ) {
        self.before = before
        self.after = after
        self.note = note
    }

    public var node: any HTMLNode { HTML.raw(html) }

    /// Words and punctuation marks, each with the space after it, so
    /// joining them gives the text back and "je," against "je" differs
    /// only in the comma.
    static func tokens(
        _ text: String
    ) -> [String] {
        var tokens: [String] = []
        var current = ""
        func isWord(_ character: Character) -> Bool {
            character.isLetter || character.isNumber || character == "'" || character == "’" || character == "-"
        }
        var previous: Character? = nil
        for character in text {
            if character.isWhitespace {
                current.append(character)
            } else if let last = previous, !last.isWhitespace, isWord(last), isWord(character) {
                current.append(character)
            } else {
                if !current.isEmpty { tokens.append(current) }
                current = String(character)
            }
            previous = character
        }
        if !current.isEmpty { tokens.append(current) }
        return tokens
    }

    /// One side's tokens with whether each is kept on the other side.
    var marked: (before: [(String, Bool)], after: [(String, Bool)]) {
        let a = Self.tokens(before.text)
        let b = Self.tokens(after.text)
        let pairs = PlanDiff.common(
            a.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) },
            b.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        )
        let keptA = Set(pairs.map(\.0))
        let keptB = Set(pairs.map(\.1))
        return (
            a.enumerated().map { ($0.element, keptA.contains($0.offset)) },
            b.enumerated().map { ($0.element, keptB.contains($0.offset)) }
        )
    }

    var identical: Bool { before.text == after.text }

    /// The text with each run of changed words in `tag`, the space after
    /// a run left outside it.
    static func render(
        _ tokens: [(String, Bool)],
        tag: String
    ) -> String {
        var out = ""
        var run = ""
        func flush() {
            guard !run.isEmpty else { return }
            let word = run.trimmingCharacters(in: .whitespacesAndNewlines)
            let space = String(run.reversed().prefix { $0.isWhitespace }.reversed())
            out += "<\(tag)>\(PlanDiff.escape(word))</\(tag)>" + space
            run = ""
        }
        for (token, kept) in tokens {
            if kept {
                flush()
                out += PlanDiff.escape(token)
            } else {
                run += token
            }
        }
        flush()
        return out
    }

    var html: String {
        let marks = marked
        let after = identical
            ? "<p><span class=\"wc-diff__same\">The same wording.</span></p>"
            : "<p>\(Self.render(marks.after, tag: "ins"))</p>"
        let note = note.map { "<figcaption>\($0)</figcaption>" } ?? ""
        return "<figure class=\"wc-diff wc-diff__words\">"
            + "<div class=\"wc-diff__side wc-diff__side--before\"><span class=\"wc-diff__k\">\(before.label)</span><p>\(Self.render(marks.before, tag: "del"))</p></div>"
            + "<div class=\"wc-diff__side wc-diff__side--after\"><span class=\"wc-diff__k\">\(self.after.label)</span>\(after)</div>"
            + note + "</figure>"
    }
}

/// One or more values read from several places: a row per value, a
/// column per place, the rows where the places disagree marked, and the
/// value we propose beside them.
public struct ValueDiff: Sendable {
    public struct Cell: Sendable {
        let text: String
        /// What is compared: two cells agree when their keys are equal.
        let key: String

        public init(
            _ text: String,
            key: String? = nil
        ) {
            self.text = text
            self.key = key ?? text.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    public struct Row: Sendable {
        let field: String
        let cells: [Cell]
        let proposed: String?

        public init(
            field: String,
            cells: [Cell],
            proposed: String? = nil
        ) {
            self.field = field
            self.cells = cells
            self.proposed = proposed
        }

        var agrees: Bool { Set(cells.map(\.key)).count <= 1 }
    }

    /// The places, one per column (trusted HTML: a link to where it is).
    let sources: [String]
    let rows: [Row]
    let caption: String?

    public init(
        sources: [String],
        rows: [Row],
        caption: String? = nil
    ) {
        self.sources = sources
        self.rows = rows
        self.caption = caption
    }

    public var node: any HTMLNode { HTML.raw(html) }

    /// How many values the places disagree on.
    public var differing: Int { rows.filter { !$0.agrees }.count }

    var html: String {
        let proposing = rows.contains { $0.proposed != nil && !$0.agrees }
        let tally = differing == 0
            ? "<div class=\"wc-diff__tally wc-diff__tally--agree\"><span class=\"wc-diff__dot\"></span>The places agree on all \(rows.count).</div>"
            : "<div class=\"wc-diff__tally\"><span class=\"wc-diff__dot\"></span><span><b>\(differing) of \(rows.count)</b> disagree.</span></div>"
        var head = "<tr><th scope=\"col\"></th>" + sources.map { "<th scope=\"col\">\($0)</th>" }.joined()
        if proposing { head += "<th scope=\"col\" class=\"wc-diff__p\">Proposed</th>" }
        head += "</tr>"
        // the rows that disagree first, each group in its written order
        let ordered = rows.filter { !$0.agrees } + rows.filter(\.agrees)
        let body = ordered.map { row in
            var cells = "<td>\(PlanDiff.escape(row.field))</td>"
            cells += row.cells.map { "<td class=\"wc-diff__v\"><span>\(PlanDiff.escape($0.text))</span></td>" }.joined()
            if proposing {
                // a proposal only where the places disagree
                cells += row.proposed.flatMap { row.agrees ? nil : "<td class=\"wc-diff__p\">\(PlanDiff.escape($0))</td>" } ?? "<td></td>"
            }
            return "<tr class=\"\(row.agrees ? "wc-diff__agree" : "wc-diff__differ")\">\(cells)</tr>"
        }.joined()
        let caption = caption.map { "<figcaption>\($0)</figcaption>" } ?? ""
        return "<figure class=\"wc-diff\"><div class=\"wc-diff__values\">\(tally)<table><thead>\(head)</thead><tbody>\(body)</tbody></table></div>\(caption)</figure>"
    }
}

/// Two orders of the same things side by side, matched by key: what
/// only the first has is removed, what only the second has is added,
/// what both have out of the common order is moved, and a new label for
/// the same key is a change.
public struct OrderDiff: Sendable {
    public struct Item: Sendable {
        let key: String
        let label: String

        public init(
            key: String,
            label: String
        ) {
            self.key = key
            self.label = label
        }
    }

    enum Mark: String {
        case same
        case changed
        case moved
        case removed
        case added
    }

    let before: (label: String, items: [Item])
    let after: (label: String, items: [Item])
    let caption: String?

    public init(
        before: (label: String, items: [Item]),
        after: (label: String, items: [Item]),
        caption: String? = nil
    ) {
        self.before = before
        self.after = after
        self.caption = caption
    }

    public var node: any HTMLNode { HTML.raw(html) }

    var marks: (before: [Mark], after: [Mark]) {
        let a = before.items.map(\.key)
        let b = after.items.map(\.key)
        let pairs = PlanDiff.common(a, b)
        let stableA = Set(pairs.map(\.0))
        let stableB = Set(pairs.map(\.1))
        let labelsA = Dictionary(before.items.map { ($0.key, $0.label) }, uniquingKeysWith: { first, _ in first })
        let labelsB = Dictionary(after.items.map { ($0.key, $0.label) }, uniquingKeysWith: { first, _ in first })
        let marksA: [Mark] = before.items.enumerated().map { index, item in
            guard let other = labelsB[item.key] else { return .removed }
            if !stableA.contains(index) { return .moved }
            return other == item.label ? .same : .changed
        }
        let marksB: [Mark] = after.items.enumerated().map { index, item in
            guard let other = labelsA[item.key] else { return .added }
            if !stableB.contains(index) { return .moved }
            return other == item.label ? .same : .changed
        }
        return (marksA, marksB)
    }

    var html: String {
        let marks = marks
        let was = Dictionary(before.items.map { ($0.key, $0.label) }, uniquingKeysWith: { first, _ in first })
        func column(_ label: String, _ items: [Item], _ marks: [Mark], showWas: Bool) -> String {
            let rows = zip(items, marks).map { item, mark in
                let tag = mark == .same ? "" : "<span class=\"wc-diff__mark\">\(mark.rawValue)</span>"
                let previous = showWas && mark == .changed ? "<span class=\"wc-diff__was\">was “\(PlanDiff.escape(was[item.key] ?? ""))”</span>" : ""
                return "<li class=\"wc-diff__o--\(mark.rawValue)\"><span class=\"wc-diff__label\">\(PlanDiff.escape(item.label))</span>\(tag)\(previous)</li>"
            }.joined()
            return "<div class=\"wc-diff__col\"><span class=\"wc-diff__k\">\(label)</span><ol>\(rows)</ol></div>"
        }
        let caption = caption.map { "<p class=\"wc-diff__caption\">\($0)</p>" } ?? ""
        return "<div class=\"wc-diff\"><div class=\"wc-diff__order\">"
            + column(before.label, before.items, marks.before, showWas: false)
            + column(after.label, after.items, marks.after, showWas: true)
            + "</div>\(caption)</div>"
    }
}
