import CSS
import HTML

/// Matters waiting on a decision, listed like issues (`Tracker`): one
/// row per question with its topic, whether it blocks the work, where
/// it is and who decides, opening into what we have, the figures that
/// show the difference (`WordingDiff`, `ValueDiff`, `OrderDiff`, a
/// flow), the proposal, and once decided the decision. A matter's state
/// follows from what it holds: a decision makes it decided, a proposal
/// proposed, else it is an open question.
///
/// Text is trusted inline HTML written by us.
public struct MatterList: Sendable {
    public enum State: String, Sendable {
        case question
        case proposal
        case decided

        var label: String {
            switch self {
            case .question: "Open question"
            case .proposal: "Proposal"
            case .decided: "Decided"
            }
        }

        var icon: String {
            let ring = "<circle cx=\"8\" cy=\"8\" r=\"6.25\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.5\"/>"
            let body: String
            switch self {
            case .question:
                body = ring + "<circle cx=\"8\" cy=\"8\" r=\"1.9\" fill=\"currentColor\"/>"
            case .proposal:
                body = ring + "<path d=\"M8 3.6a4.4 4.4 0 0 1 0 8.8z\" fill=\"currentColor\"/>"
            case .decided:
                body = "<circle cx=\"8\" cy=\"8\" r=\"7\" fill=\"currentColor\"/><path d=\"M5.3 8.3l1.8 1.8 3.6-3.8\" fill=\"none\" stroke=\"var(--wc-color-surface-raised)\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/>"
            }
            return "<svg class=\"wc-tracker__icon\" viewBox=\"0 0 16 16\" width=\"16\" height=\"16\" role=\"img\" aria-label=\"\(label)\">\(body)</svg>"
        }
    }

    public struct Matter: Sendable {
        /// The anchor (`M1`); other pages link to it.
        public let id: String
        /// The question, short.
        let title: String
        /// The part of the site or the business, shown as a label.
        let topic: String
        /// Where it shows, on the line under the title.
        let location: String
        /// Whether the work waits on it.
        var blocking: Bool = false
        var decides: String
        /// Another matter or a bug it goes with.
        var relation: String? = nil
        /// What we know: the facts and their sources.
        let known: String
        /// What shows the difference: diffs, flows, a comparison.
        var figures: @Sendable () -> [any HTMLNode] = { [] }
        var proposal: String? = nil
        /// The decision with its date, once made; the spec keeps it.
        var decision: (date: String, text: String)? = nil

        public init(
            id: String,
            title: String,
            topic: String,
            location: String,
            blocking: Bool = false,
            decides: String,
            relation: String? = nil,
            known: String,
            figures: @escaping @Sendable () -> [any HTMLNode] = { [] },
            proposal: String? = nil,
            decision: (date: String, text: String)? = nil
        ) {
            self.id = id
            self.title = title
            self.topic = topic
            self.location = location
            self.blocking = blocking
            self.decides = decides
            self.relation = relation
            self.known = known
            self.figures = figures
            self.proposal = proposal
            self.decision = decision
        }

        public var state: State {
            if decision != nil { return .decided }
            if proposal != nil { return .proposal }
            return .question
        }

        var tags: [String] {
            var tags = [state.rawValue]
            if blocking && state != .decided { tags.append("blocking") }
            return tags
        }
    }

    /// The list's name beside the count ("to decide").
    public let title: String
    public let matters: [Matter]

    public init(
        title: String,
        matters: [Matter]
    ) {
        self.title = title
        self.matters = matters
    }

    static let toolbar = """
    <div class="wc-tracker__tools" hidden>\
    <select name="show" aria-label="Show">\
    <option value="all" selected>All matters</option><option value="blocking">Blocking</option><option value="proposal">With a proposal</option><option value="question">Open questions</option><option value="decided">Decided</option>\
    </select>\
    </div>
    """

    public var node: any HTMLNode {
        Tracker.list(
            modifier: "wc-tracker--matters",
            kind: "matter",
            icon: State.question.icon,
            count: matters.count,
            title: title,
            toolbar: matters.count > 3 ? Self.toolbar : nil,
            rows: matters.map { matter in
                let state = matter.state
                var labels: [(text: String, modifier: String?)] = [(matter.topic, nil)]
                if matter.blocking && state != .decided {
                    labels.append(("blocking", "wc-tracker__label--logic"))
                }
                let pill = state == .decided
                    ? "\(state.label) \(matter.decision?.date ?? "")"
                    : state.label
                return Tracker.Row(
                    id: matter.id,
                    modifier: "wc-matter--\(state.rawValue)",
                    icon: state.icon,
                    title: matter.title,
                    labels: labels,
                    meta: [
                        "<span class=\"wc-tracker__id\">\(matter.id)</span>",
                        "<span>\(matter.location)</span>",
                        "<span>Decides: \(matter.decides)</span>",
                    ] + (matter.relation.map { ["<span class=\"wc-tracker__rel\">\($0)</span>"] } ?? []),
                    trailing: "<span class=\"wc-matter__state wc-matter__state--\(state.rawValue)\">\(pill)</span>",
                    data: [("data-tags", matter.tags.joined(separator: " "))],
                    body: HTML.div(["class": "wc-matter__body"]) {
                        HTML.el(.section, ["class": "wc-matter__part"]) {
                            HTML.p(["class": "wc-matter__k"]) { HTML.text("What we have") }
                            HTML.p { HTML.raw(matter.known) }
                        }
                        for figure in matter.figures() {
                            figure
                        }
                        if let proposal = matter.proposal {
                            HTML.el(.section, ["class": "wc-matter__part wc-matter__proposal"]) {
                                HTML.p(["class": "wc-matter__k"]) { HTML.text("Proposal") }
                                HTML.p { HTML.raw(proposal) }
                            }
                        }
                        if let decision = matter.decision {
                            HTML.el(.section, ["class": "wc-matter__part wc-matter__decision"]) {
                                HTML.p(["class": "wc-matter__k"]) { HTML.text("Decided \(decision.date)") }
                                HTML.p { HTML.raw(decision.text) }
                            }
                        }
                    }
                )
            }
        )
    }

    static var rules: [CSSRule] {
        let r = PlanningStyle.rule
        return [
            r(".wc-tracker--matters .wc-tracker__count .wc-tracker__icon, .wc-matter--question .wc-tracker__icon", "color: light-dark(#b4532a, #e3895f)"),
            r(".wc-matter--proposal .wc-tracker__icon", "color: var(--wc-color-link)"),
            r(".wc-matter--decided .wc-tracker__icon", "color: var(--wc-color-text-muted)"),
            r(".wc-matter--decided .wc-tracker__title", "color: color-mix(in oklab, var(--wc-color-text-muted) 77%, var(--wc-color-text))"),
            r(".wc-matter__state", "flex: none; margin-top: 1px; padding: 0 9px; border-radius: 999px; font-size: .76rem; font-weight: 500; line-height: 1.75; white-space: nowrap"),
            r(".wc-matter__state--question", "background: color-mix(in oklab, light-dark(#b4532a, #e3895f) 14%, var(--wc-color-surface-raised)); color: light-dark(#b4532a, #e3895f)"),
            r(".wc-matter__state--proposal", "background: color-mix(in oklab, var(--wc-color-link) 10%, var(--wc-color-surface-raised)); color: var(--wc-color-link)"),
            r(".wc-matter__state--decided", "background: var(--wc-color-surface-soft); color: color-mix(in oklab, var(--wc-color-text-muted) 77%, var(--wc-color-text))"),

            // the body: labelled parts in reading order, the figures full width
            r(".wc-matter__body", "padding: 4px 44px 18px 44px"),
            r(".wc-matter__part", "margin: 0 0 14px"),
            r(".wc-matter__part p", "margin: 0 0 8px !important"),
            r(".wc-matter__k", "margin: 0 0 4px !important; color: var(--wc-color-text-muted); font-size: .68rem; font-weight: 600; letter-spacing: .1em; text-transform: uppercase"),
            r(".wc-matter__body .wc-diff, .wc-matter__body .wc-docs-table, .wc-matter__body .wc-ux-flow, .wc-matter__body figure", "margin: 14px 0"),
            r(".wc-matter__proposal", "padding: 12px 16px; border-radius: 10px; background: color-mix(in oklab, var(--wc-color-link) 10%, var(--wc-color-surface-raised))"),
            r(".wc-matter__proposal .wc-matter__k", "color: var(--wc-color-link)"),
            r(".wc-matter__decision", "padding: 12px 16px; border-radius: 10px; background: var(--wc-color-surface-soft)"),
            r(".wc-matter__body > :last-child, .wc-matter__part > p:last-child", "margin-bottom: 0 !important"),
        ]
    }

    static var media: [CSSRule] {
        [PlanningStyle.rule(".wc-matter__body", "padding: 0 16px 16px 16px")]
    }
}
