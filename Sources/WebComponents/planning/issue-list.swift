import CSS
import HTML
import Primitives

/// A list of issues (bugs, fixes to check) the way a tracker shows them:
/// one line per issue with its state, title, labels, severity and where
/// it is, opening into what happens, why and the fix. Each issue is an
/// anchor (`#B3`) that opens it, so other pages can link to one issue.
/// A toolbar sorts the list (severity, newest, oldest) and filters it
/// (a minimum severity, when it was opened); without the script the
/// list stays in severity order, unfiltered.
///
/// Text is trusted inline HTML written by us.
public struct IssueList: Sendable {
    public enum State: String, Sendable {
        /// Not fixed.
        case open
        /// Fixed in the code, not yet seen working.
        case checking
        /// Seen working; kept only where the history matters.
        case closed

        var label: String {
            switch self {
            case .open: "Open"
            case .checking: "Fixed, to check"
            case .closed: "Closed"
            }
        }

        var icon: String {
            let ring = "<circle cx=\"8\" cy=\"8\" r=\"6.25\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.5\""
            let check = "<path d=\"M5.3 8.3l1.8 1.8 3.6-3.8\" fill=\"none\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\""
            let body: String
            switch self {
            case .open:
                body = ring + "/><circle cx=\"8\" cy=\"8\" r=\"1.9\" fill=\"currentColor\"/>"
            case .checking:
                body = ring + " stroke-dasharray=\"2.6 1.75\"/>" + check + " stroke=\"currentColor\"/>"
            case .closed:
                body = "<circle cx=\"8\" cy=\"8\" r=\"7\" fill=\"currentColor\"/>" + check + " stroke=\"var(--wc-color-surface-raised)\"/>"
            }
            return "<svg class=\"wc-tracker__icon\" viewBox=\"0 0 16 16\" width=\"16\" height=\"16\" role=\"img\" aria-label=\"\(label)\">\(body)</svg>"
        }
    }

    /// What kind of defect: in what the visitor sees, in what the code
    /// does, or in what the page says.
    public enum Kind: String, Sendable {
        case interface
        case logic
        case content
    }

    /// How bad an issue is, 0.0 to 10.0 in tenths, with the bands CVSS
    /// uses (none, low 0.1–3.9, medium 4.0–6.9, high 7.0–8.9, critical
    /// 9.0–10.0). Judged, not computed: what a band means is said on the
    /// page that lists the issues. Out of range clamps to the ends.
    public struct Severity: Invariant, Comparable, Sendable {
        public enum Band: String, CaseIterable, Sendable {
            case none
            case low
            case medium
            case high
            case critical

            var label: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
        }

        public let raw: Double

        public init(
            _ raw: Double
        ) {
            self.raw = (min(max(raw, 0), 10) * 10).rounded() / 10
        }

        public var band: Band {
            switch raw {
            case 0: .none
            case ..<4: .low
            case ..<7: .medium
            case ..<9: .high
            default: .critical
            }
        }

        /// One decimal: "8.5", "10.0".
        public var text: String {
            let tenths = Int((raw * 10).rounded())
            return "\(tenths / 10).\(tenths % 10)"
        }

        public static func < (
            lhs: Severity,
            rhs: Severity
        ) -> Bool {
            lhs.raw < rhs.raw
        }
    }

    public struct Issue: Sendable {
        public let id: String
        public let title: String
        public let state: State
        /// The part of the site, shown as a label.
        let area: String
        let kind: Kind
        let severity: Severity
        /// The day it was opened, `YYYY-MM-DD`.
        let opened: String
        /// Where in that part, on the line under the title.
        let location: String
        /// Another issue or a decision this one waits on or goes with.
        var relation: String? = nil
        /// The labelled parts shown when the issue is opened.
        let details: [(label: String, text: String)]

        /// A defect not yet fixed.
        public static func bug(
            _ id: String,
            _ title: String,
            area: String,
            kind: Kind,
            severity: Double,
            opened: String,
            location: String,
            happens: String,
            why: String,
            fix: String,
            relation: String? = nil
        ) -> Issue {
            Issue(
                id: id,
                title: title,
                state: .open,
                area: area,
                kind: kind,
                severity: Severity(severity),
                opened: opened,
                location: location,
                relation: relation,
                details: [("What happens", happens), ("Why", why), ("Fix", fix)]
            )
        }

        /// A fix made in the code that nobody has seen working yet; its
        /// severity is the bug's it fixes.
        public static func toCheck(
            _ id: String,
            _ title: String,
            area: String,
            kind: Kind,
            severity: Double,
            opened: String,
            location: String,
            fixed: String,
            check: String,
            relation: String? = nil
        ) -> Issue {
            Issue(
                id: id,
                title: title,
                state: .checking,
                area: area,
                kind: kind,
                severity: Severity(severity),
                opened: opened,
                location: location,
                relation: relation,
                details: [("The fix", fixed), ("What to check", check)]
            )
        }
    }

    /// The list's name in its header, beside the count ("open").
    public let title: String
    public let issues: [Issue]

    public init(
        title: String,
        issues: [Issue]
    ) {
        self.title = title
        self.issues = issues
    }

    /// Worst first, then newest; the order as written breaks ties.
    var ordered: [Issue] {
        issues.enumerated()
            .sorted { a, b in
                if a.element.severity != b.element.severity { return a.element.severity > b.element.severity }
                if a.element.opened != b.element.opened { return a.element.opened > b.element.opened }
                return a.offset < b.offset
            }
            .map(\.element)
    }

    /// Each select says what it does in its options ("Newest first",
    /// "High and up"), so the bar needs no labels beside them.
    static let toolbar = """
    <div class="wc-tracker__tools" hidden>\
    <select name="sort" aria-label="Sort">\
    <option value="severity" selected>Worst first</option><option value="newest">Newest first</option><option value="oldest">Oldest first</option>\
    </select>\
    <select name="min" aria-label="Severity">\
    <option value="none" selected>Any severity</option><option value="low">Low and up</option><option value="medium">Medium and up</option><option value="high">High and up</option><option value="critical">Critical only</option>\
    </select>\
    <select name="within" aria-label="Opened">\
    <option value="any" selected>Opened any time</option><option value="7">Last 7 days</option><option value="30">Last 30 days</option><option value="older">Over 30 days ago</option>\
    </select>\
    </div>
    """

    public var node: any HTMLNode {
        let state = issues.first?.state ?? .open
        return Tracker.list(
            modifier: "wc-tracker--\(state.rawValue)",
            kind: "issue",
            reportable: state == .open,
            icon: state.icon,
            count: issues.count,
            title: title,
            toolbar: Self.toolbar,
            rows: ordered.map { issue in
                Tracker.Row(
                    id: issue.id,
                    modifier: "wc-tracker__item--\(issue.state.rawValue)",
                    icon: issue.state.icon,
                    title: issue.title,
                    labels: [(issue.area, nil), (issue.kind.rawValue, "wc-tracker__label--\(issue.kind.rawValue)")],
                    meta: [
                        "<span class=\"wc-tracker__id\">\(issue.id)</span>",
                        "<span>\(issue.location)</span>",
                    ]
                        + (issue.relation.map { ["<span class=\"wc-tracker__rel\">\($0)</span>"] } ?? [])
                        + ["<time class=\"wc-tracker__age\" datetime=\"\(issue.opened)\" title=\"\(issue.opened)\">opened \(issue.opened)</time>"],
                    trailing: "<span class=\"wc-tracker__sev wc-tracker__sev--\(issue.severity.band.rawValue)\" title=\"Severity \(issue.severity.text) of 10\"><b>\(issue.severity.text)</b> \(issue.severity.band.label)</span>",
                    // not `data-band`: the theme spaces every [data-band] as a page section
                    data: [("data-severity", issue.severity.text), ("data-severity-band", issue.severity.band.rawValue), ("data-opened", issue.opened)],
                    body: HTML.el(.dl, ["class": "wc-tracker__body"]) {
                        for detail in issue.details {
                            HTML.div {
                                HTML.el(.dt) { HTML.text(detail.label) }
                                HTML.el(.dd) { HTML.raw(detail.text) }
                            }
                        }
                    }
                )
            }
        )
    }

    /// Opens the row a link points at (`#B3`, `#M1`), on load and when
    /// the hash changes; writes each issue's age ("3 days ago"); sorts
    /// and filters each list from its toolbar (`sort`, `min`, `within`
    /// for issues, `show` against a row's `data-tags` for matters);
    /// runs "Expand all" over the rows shown. Shared by every `Tracker`
    /// list.
    static let script = """
    (() => {
      const DAY = 864e5;
      const today = new Date(); today.setHours(0, 0, 0, 0);
      const age = (iso) => Math.round((today - new Date(iso + "T00:00:00")) / DAY);
      const ago = (n) => n <= 0 ? "today" : n === 1 ? "yesterday" : n + " days ago";
      for (const time of document.querySelectorAll("time.wc-tracker__age")) time.textContent = "opened " + ago(age(time.getAttribute("datetime")));

      const reveal = () => {
        const id = decodeURIComponent(location.hash.slice(1));
        const row = id ? document.getElementById(id) : null;
        if (!row || !row.matches("details.wc-tracker__item")) return;
        row.open = true;
        row.parentElement.hidden = false;
      };

      const rank = { none: 0, low: 1, medium: 2, high: 3, critical: 4 };
      const severity = (a, b) => Number(b.dataset.severity) - Number(a.dataset.severity);
      const date = (a, b) => (a.dataset.opened < b.dataset.opened ? -1 : a.dataset.opened > b.dataset.opened ? 1 : 0);
      const orders = {
        severity: (a, b) => severity(a, b) || date(b, a),
        newest: (a, b) => date(b, a) || severity(a, b),
        oldest: (a, b) => date(a, b) || severity(a, b),
      };
      for (const list of document.querySelectorAll(".wc-tracker")) {
        const box = list.querySelector(".wc-tracker__rows");
        const items = [...box.children].filter((li) => li.matches("[data-row]"));
        const tools = list.querySelector(".wc-tracker__tools");
        const shown = list.querySelector("[data-tracker-shown]");
        const empty = list.querySelector(".wc-tracker__empty");
        // a list offers only the controls its rows can answer
        const value = (name, fallback) => {
          const control = tools ? tools.querySelector('[name="' + name + '"]') : null;
          return control ? control.value : fallback;
        };
        const button = list.querySelector("[data-tracker-toggle]");
        const visible = () => items.filter((li) => !li.hidden).map((li) => li.querySelector("details.wc-tracker__item"));
        const label = () => { button.textContent = visible().length && visible().every((row) => row.open) ? "Collapse all" : "Expand all"; };
        const apply = () => {
          const sort = value("sort", "");
          const min = rank[value("min", "none")] || 0;
          const within = value("within", "any");
          const show = value("show", "all");
          let count = 0;
          for (const li of sort ? [...items].sort(orders[sort] || orders.severity) : items) {
            const days = li.dataset.opened ? age(li.dataset.opened) : 0;
            const fits = (!li.dataset.severityBand || rank[li.dataset.severityBand] >= min)
              && (within === "any" || (within === "older" ? days > 30 : days <= Number(within)))
              && (show === "all" || (li.dataset.tags || "").split(" ").includes(show));
            li.hidden = !fits;
            if (fits) count += 1;
            box.appendChild(li);
          }
          empty.hidden = count > 0;
          shown.textContent = count === items.length ? String(count) : count + " of " + items.length;
          label();
        };
        if (tools) {
          tools.hidden = false;
          tools.addEventListener("change", apply);
        }
        button.hidden = false;
        button.addEventListener("click", () => {
          const rows = visible();
          const open = !rows.every((row) => row.open);
          for (const row of rows) row.open = open;
          label();
        });
        for (const li of items) li.querySelector("details.wc-tracker__item").addEventListener("toggle", label);
        apply();
      }
      // a linked issue shows even when the filters would hide it
      reveal();
      addEventListener("hashchange", reveal);

      // the living state, from the lists' service: what people and
      // agents did since the page was written. Without the service (a
      // static build) nothing shows and the page stays as written.
      const lists = [...document.querySelectorAll(".wc-tracker[data-kind]")];
      const log = document.querySelector("[data-tracker-log]");
      const service = log ? log.getAttribute("data-tracker-log") : "";
      if (!lists.length || !service || !window.fetch) return;
      const page = location.pathname;
      const labels = { seen: "Fixed, seen working", broken: "Still broken", decided: "Decided", reopened: "Reopened", reported: "Reported", noted: "Note" };
      const offers = {
        issue: [["seen", "Seen working"], ["broken", "Still broken"], ["noted", "Add a note"]],
        matter: [["decided", "Decided…"], ["reopened", "Reopen"], ["noted", "Add a note"]],
      };
      const asks = { broken: "What is still wrong?", decided: "What was decided?", noted: "Note" };
      const make = (tag, cls, value) => {
        const el = document.createElement(tag);
        if (cls) el.className = cls;
        if (value !== undefined) el.textContent = value;
        return el;
      };
      const day = (iso) => new Date(iso).toLocaleDateString("en-GB", { day: "numeric", month: "short", year: "numeric" });
      const nameKey = log ? log.getAttribute("data-tracker-name-key") : "";
      const who = () => {
        let name = localStorage.getItem(nameKey) || "";
        if (!name) {
          name = (prompt("Your name, for the history on this page") || "").trim();
          if (name) localStorage.setItem(nameKey, name);
        }
        return name;
      };
      const post = async (body) => {
        const response = await fetch(service, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body) });
        if (!response.ok) throw new Error(await response.text());
        return response.json();
      };
      const history = (events) => {
        const ol = make("ol", "wc-tracker__history");
        for (const event of events) {
          const li = make("li");
          li.append(make("b", "", labels[event.action] || event.action), make("span", "", " by " + event.by + ", " + day(event.at)));
          if (event.note) li.append(make("p", "", event.note));
          ol.append(li);
        }
        return ol;
      };
      let refresh = async () => {};
      const act = async (item, action) => {
        const by = who();
        if (!by) return;
        let note = null;
        if (asks[action]) {
          note = prompt(asks[action]);
          if (note === null) return;
        }
        try {
          await post({ page, item, action, note, by });
          await refresh();
        } catch (error) {
          alert("Not saved: " + error.message);
        }
      };
      const render = (events) => {
        const byItem = new Map();
        for (const event of events) {
          if (!byItem.has(event.item)) byItem.set(event.item, []);
          byItem.get(event.item).push(event);
        }
        for (const list of lists) {
          for (const live of list.querySelectorAll(".wc-tracker__live[data-item]")) {
            const id = live.dataset.item;
            const mine = byItem.get(id) || [];
            live.replaceChildren();
            live.hidden = false;
            if (mine.length) live.append(history(mine));
            const bar = make("div", "wc-tracker__actions");
            for (const [action, label] of offers[list.dataset.kind] || []) {
              const button = make("button", "", label);
              button.type = "button";
              button.addEventListener("click", () => act(id, action));
              bar.append(button);
            }
            live.append(bar);
            // the latest state, as a pill under the title
            const meta = live.closest("details.wc-tracker__item").querySelector(".wc-tracker__meta");
            if (!meta) continue;
            for (const old of meta.querySelectorAll(".wc-tracker__now")) old.remove();
            const last = mine.filter((event) => event.action !== "noted").pop();
            if (last) meta.append(make("span", "wc-tracker__now wc-tracker__now--" + last.action, labels[last.action] + ", " + day(last.at)));
          }
          // bugs reported from the page, and the form to report one
          if (list.matches("[data-report]")) {
            let box = list.querySelector(".wc-tracker__report");
            if (!box) {
              box = make("div", "wc-tracker__report");
              list.querySelector(".wc-tracker__bar").after(box);
            }
            box.replaceChildren();
            const reported = events.filter((event) => event.action === "reported");
            if (reported.length) {
              const ul = make("ul", "wc-tracker__reported");
              for (const event of reported) {
                const li = make("li");
                li.append(make("b", "", event.item + " " + event.title), make("span", "", " · " + (event.severity === null || event.severity === undefined ? "no severity" : "severity " + event.severity.toFixed(1)) + " · reported by " + event.by + ", " + day(event.at)));
                if (event.note) li.append(make("p", "", event.note));
                const later = (byItem.get(event.item) || []).filter((other) => other.action !== "reported");
                if (later.length) li.append(history(later));
                ul.append(li);
              }
              box.append(ul);
            }
            const open = make("details", "wc-tracker__new");
            open.append(make("summary", "", "Report a bug"));
            const form = make("form");
            const title = make("input");
            title.name = "title"; title.required = true; title.placeholder = "What is wrong, in one line"; title.maxLength = 200;
            const severity = make("select");
            severity.name = "severity";
            for (const [value, label] of [["", "Severity: not sure"], ["2.0", "Low"], ["5.0", "Medium"], ["7.5", "High"], ["9.0", "Critical"]]) {
              const option = make("option", "", label);
              option.value = value;
              severity.append(option);
            }
            const note = make("textarea");
            note.name = "note"; note.rows = 3; note.placeholder = "Where, and what you expected";
            const send = make("button", "", "Report");
            send.type = "submit";
            form.append(title, severity, note, send);
            form.addEventListener("submit", async (submitted) => {
              submitted.preventDefault();
              const by = who();
              if (!by) return;
              try {
                await post({ page, action: "reported", title: title.value, note: note.value, severity: severity.value ? Number(severity.value) : null, by });
                await refresh();
              } catch (error) {
                alert("Not saved: " + error.message);
              }
            });
            open.append(form);
            box.append(open);
          }
        }
        // every event in the page's own log too (`Tracker.log`), newest first
        if (log) {
          const ol = log.querySelector("ol");
          ol.replaceChildren();
          for (const event of events) {
            const li = make("li");
            const time = make("time", "", event.at.slice(0, 10));
            time.setAttribute("datetime", event.at.slice(0, 10));
            const what = event.action === "reported" ? event.item + " reported: " + event.title : event.item + " " + (labels[event.action] || event.action).toLowerCase();
            li.append(time, make("span", "", what + " (" + event.by + ")" + (event.note ? ": " + event.note : "")));
            ol.prepend(li);
          }
          log.hidden = events.length === 0;
        }
      };
      refresh = async () => {
        try {
          const response = await fetch(service + "?page=" + encodeURIComponent(page), { cache: "no-store" });
          if (response.ok) render(await response.json());
        } catch (error) {
          // no service: the page as written
        }
      };
      refresh();
    })();
    """

    static var rules: [CSSRule] {
        let r = PlanningStyle.rule
        return [
            // the box: a header with the count and the tools, then one row per issue
            r(".wc-tracker", "margin: 22px 0 30px; border: 1px solid var(--wc-color-border-subtle); border-radius: 12px; background: var(--wc-color-surface-raised); font-family: var(--wc-font-body, inherit); font-size: .95rem; line-height: 1.5; overflow: hidden"),
            r(".wc-tracker__bar", "display: flex; flex-wrap: wrap; align-items: center; gap: 10px 14px; padding: 10px 16px; background: var(--wc-color-surface-soft); border-bottom: 1px solid var(--wc-color-border-subtle)"),
            r(".wc-tracker__count", "display: flex; align-items: center; gap: 8px; margin: 0 auto 0 0 !important; color: color-mix(in oklab, var(--wc-color-text-muted) 77%, var(--wc-color-text)); font-size: .9rem"),
            r(".wc-tracker__count b", "color: var(--wc-color-text); font-weight: 600; font-variant-numeric: tabular-nums"),
            r(".wc-tracker__tools", "display: flex; flex-wrap: wrap; gap: 8px"),
            r(".wc-tracker__tools[hidden]", "display: none"),
            r(".wc-tracker__tools select, .wc-tracker__toggle", "padding: 4px 8px; border: 1px solid var(--wc-color-border-subtle); border-radius: 8px; background: var(--wc-color-surface-raised); color: var(--wc-color-text); font: inherit; font-size: .8rem; font-weight: 500; cursor: pointer"),
            r(".wc-tracker__tools select:hover, .wc-tracker__toggle:hover", "border-color: var(--wc-color-text-muted)"),
            r(".wc-tracker__tools select:focus-visible, .wc-tracker__toggle:focus-visible", "outline: 3px solid var(--wc-color-focus); outline-offset: 2px"),
            r(".wc-tracker__toggle", "border-color: transparent; background: none; color: var(--wc-color-link)"),
            r(".wc-tracker__rows", "margin: 0; padding: 0; list-style: none"),
            r(".wc-tracker__rows > li + li", "border-top: 1px solid var(--wc-color-border-subtle)"),
            r(".wc-tracker__rows > li[hidden]", "display: none"),
            r(".wc-tracker__empty", "padding: 18px 16px; color: var(--wc-color-text-muted); text-align: center"),
            r(".wc-tracker__empty + li", "border-top: 0 !important"),

            // state colours
            r(".wc-tracker__icon", "flex: none; display: block; margin-top: 3px"),
            r(".wc-tracker--open .wc-tracker__count .wc-tracker__icon, .wc-tracker__item--open .wc-tracker__icon", "color: light-dark(#b4532a, #e3895f)"),
            r(".wc-tracker--checking .wc-tracker__count .wc-tracker__icon, .wc-tracker__item--checking .wc-tracker__icon", "color: var(--wc-color-link)"),
            r(".wc-tracker--closed .wc-tracker__count .wc-tracker__icon, .wc-tracker__item--closed .wc-tracker__icon", "color: var(--wc-color-text-muted)"),

            // a row: icon, title with labels, the line under it, severity, a chevron
            r(".wc-tracker__item", "scroll-margin-top: 80px"),
            r(".wc-tracker__item > summary", "display: flex; align-items: flex-start; gap: 12px; padding: 12px 44px 12px 16px; position: relative; cursor: pointer; list-style: none"),
            r(".wc-tracker__item > summary::-webkit-details-marker", "display: none"),
            r(".wc-tracker__item > summary:hover", "background: color-mix(in oklab, var(--wc-color-surface-soft) 55%, var(--wc-color-surface-raised))"),
            r(".wc-tracker__item > summary:focus-visible", "outline: 3px solid var(--wc-color-focus); outline-offset: -3px"),
            r(".wc-tracker__item > summary::after", "content: \"\"; position: absolute; right: 20px; top: 19px; width: 7px; height: 7px; border-right: 1.5px solid var(--wc-color-text-muted); border-bottom: 1.5px solid var(--wc-color-text-muted); transform: rotate(45deg); transition: transform .15s ease"),
            r(".wc-tracker__item[open] > summary::after", "transform: rotate(-135deg); top: 22px"),
            r(".wc-tracker__main", "display: block; flex: 1; min-width: 0"),
            r(".wc-tracker__line", "display: block"),
            r(".wc-tracker__title", "margin-right: 6px; color: var(--wc-color-text); font-weight: 600; text-wrap: pretty"),
            r(".wc-tracker__label", "display: inline-block; margin: 0 4px 0 0; padding: 0 8px; border: 1px solid var(--wc-color-border-subtle); border-radius: 999px; color: color-mix(in oklab, var(--wc-color-text-muted) 77%, var(--wc-color-text)); font-size: .74rem; font-weight: 500; line-height: 1.6; white-space: nowrap; vertical-align: 1px"),
            r(".wc-tracker__label--interface", "border-color: transparent; background: color-mix(in oklab, var(--wc-color-link) 10%, var(--wc-color-surface-raised)); color: var(--wc-color-link)"),
            r(".wc-tracker__label--logic", "border-color: transparent; background: color-mix(in oklab, light-dark(#b4532a, #e3895f) 14%, var(--wc-color-surface-raised)); color: light-dark(#b4532a, #e3895f)"),
            r(".wc-tracker__label--content", "border-color: transparent; background: color-mix(in oklab, var(--wc-color-text) 9%, var(--wc-color-surface-raised)); color: var(--wc-color-text)"),
            r(".wc-tracker__meta", "display: block; margin-top: 3px; color: var(--wc-color-text-muted); font-size: .84rem"),
            r(".wc-tracker__meta > * + *::before", "content: \"·\"; margin: 0 7px; color: var(--wc-color-border-subtle)"),
            r(".wc-tracker__id", "font-variant-numeric: tabular-nums; font-weight: 600; color: color-mix(in oklab, var(--wc-color-text-muted) 77%, var(--wc-color-text))"),
            r(".wc-tracker__rel", "color: color-mix(in oklab, var(--wc-color-text-muted) 77%, var(--wc-color-text))"),
            r(".wc-tracker__age", "white-space: nowrap"),
            r(".wc-tracker__meta a", "color: var(--wc-color-link)"),
            r(".wc-tracker__item code", "font-size: .86em; padding: 1px 5px; border-radius: 5px; background: var(--wc-color-surface-soft)"),

            // severity: the score and its band, in the band's colour
            r(".wc-tracker__sev", "--sev: var(--wc-color-text-muted); flex: none; margin-top: 1px; padding: 0 9px; border-radius: 999px; background: color-mix(in oklab, var(--sev) 14%, var(--wc-color-surface-raised)); color: var(--sev); font-size: .76rem; font-weight: 500; line-height: 1.75; white-space: nowrap"),
            r(".wc-tracker__sev b", "font-weight: 700; font-variant-numeric: tabular-nums"),
            r(".wc-tracker__sev--critical", "--sev: light-dark(#b42318, #f97066)"),
            r(".wc-tracker__sev--high", "--sev: light-dark(#b4532a, #e3895f)"),
            r(".wc-tracker__sev--medium", "--sev: light-dark(#93590b, #e9b04f)"),
            r(".wc-tracker__sev--low", "--sev: color-mix(in oklab, var(--wc-color-text-muted) 77%, var(--wc-color-text))"),

            // opened: the parts as labelled paragraphs, under the title
            r(".wc-tracker__body", "margin: 0; padding: 2px 44px 16px 44px"),
            r(".wc-tracker__body > div", "display: grid; grid-template-columns: 7.5em minmax(0, 1fr); gap: 14px; padding: 8px 0; border-top: 1px dashed var(--wc-color-border-subtle)"),
            r(".wc-tracker__body > div:first-child", "border-top: 0"),
            r(".wc-tracker__body dt", "padding-top: 2px; color: var(--wc-color-text-muted); font-size: .68rem; font-weight: 600; letter-spacing: .1em; text-transform: uppercase"),
            r(".wc-tracker__body dd", "margin: 0; color: var(--wc-color-text); text-wrap: pretty"),
            r(".wc-tracker__item:target > summary, .wc-tracker__item:target > .wc-tracker__body", "background: color-mix(in oklab, color-mix(in oklab, var(--wc-color-link) 10%, var(--wc-color-surface-raised)) 60%, var(--wc-color-surface-raised))"),

            // the living state (`Tracker.Service`): the latest as a pill, the history and the actions in the row
            r(".wc-tracker__now", "color: var(--wc-color-text); font-weight: 500"),
            r(".wc-tracker__now--seen, .wc-tracker__now--decided", "color: light-dark(#067647, #75e0a7)"),
            r(".wc-tracker__now--broken, .wc-tracker__now--reopened", "color: light-dark(#b4532a, #e3895f)"),
            r(".wc-tracker__live", "padding: 0 44px 14px 44px"),
            r(".wc-tracker__live[hidden]", "display: none"),
            r(".wc-tracker__history", "margin: 0 0 10px; padding: 0; list-style: none; border-left: 2px solid var(--wc-color-border-subtle)"),
            r(".wc-tracker__history li", "padding: 2px 0 6px 12px; color: color-mix(in oklab, var(--wc-color-text-muted) 77%, var(--wc-color-text)); font-size: .86rem"),
            r(".wc-tracker__history b", "color: var(--wc-color-text); font-weight: 600"),
            r(".wc-tracker__history p", "margin: 2px 0 0; color: var(--wc-color-text)"),
            r(".wc-tracker__actions", "display: flex; flex-wrap: wrap; gap: 8px"),
            r(".wc-tracker__actions button, .wc-tracker__new button", "padding: 3px 10px; border: 1px solid var(--wc-color-border-subtle); border-radius: 8px; background: var(--wc-color-surface-raised); color: var(--wc-color-text); font: inherit; font-size: .8rem; cursor: pointer"),
            r(".wc-tracker__actions button:hover, .wc-tracker__new button:hover", "border-color: var(--wc-color-text-muted)"),
            r(".wc-tracker__actions button:focus-visible, .wc-tracker__new button:focus-visible, .wc-tracker__new input:focus-visible, .wc-tracker__new select:focus-visible, .wc-tracker__new textarea:focus-visible", "outline: 3px solid var(--wc-color-focus); outline-offset: 2px"),

            // reported from the page, and the form
            r(".wc-tracker__report", "padding: 10px 16px; border-bottom: 1px solid var(--wc-color-border-subtle)"),
            r(".wc-tracker-log[hidden]", "display: none"),
            r(".wc-tracker-log ol", "margin: 14px 0; padding: 0; list-style: none; font-size: .92rem"),
            r(".wc-tracker-log li", "display: grid; grid-template-columns: 7.2em minmax(0, 1fr); gap: 14px; margin: 0; padding: 4px 0"),
            r(".wc-tracker-log time", "color: var(--wc-color-text-muted); font-variant-numeric: tabular-nums"),
            r(".wc-tracker__reported", "margin: 0 0 10px; padding: 0; list-style: none"),
            r(".wc-tracker__reported > li", "padding: 6px 0; border-bottom: 1px dashed var(--wc-color-border-subtle); font-size: .9rem; color: color-mix(in oklab, var(--wc-color-text-muted) 77%, var(--wc-color-text))"),
            r(".wc-tracker__reported b", "color: var(--wc-color-text)"),
            r(".wc-tracker__reported p", "margin: 2px 0 0; color: var(--wc-color-text)"),
            r(".wc-tracker__new > summary", "cursor: pointer; color: var(--wc-color-link); font-size: .88rem; font-weight: 500"),
            r(".wc-tracker__new form", "display: grid; gap: 8px; margin-top: 10px; max-width: 560px"),
            r(".wc-tracker__new input, .wc-tracker__new select, .wc-tracker__new textarea", "padding: 6px 8px; border: 1px solid var(--wc-color-border-subtle); border-radius: 8px; background: var(--wc-color-surface-raised); color: var(--wc-color-text); font: inherit; font-size: .88rem"),
            r(".wc-tracker__new button", "justify-self: start"),
        ]
    }

    static var media: [CSSRule] {
        [
            PlanningStyle.rule(".wc-tracker__item > summary", "flex-wrap: wrap"),
            PlanningStyle.rule(".wc-tracker__sev", "margin-left: 28px"),
            PlanningStyle.rule(".wc-tracker__main", "flex-basis: calc(100% - 28px)"),
            PlanningStyle.rule(".wc-tracker__body", "padding: 0 16px 14px 44px"),
            PlanningStyle.rule(".wc-tracker__live", "padding: 0 16px 14px 44px"),
            PlanningStyle.rule(".wc-tracker__body > div", "grid-template-columns: 1fr; gap: 2px"),
        ]
    }
}
