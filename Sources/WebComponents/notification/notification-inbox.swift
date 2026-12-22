import Constructors
import CSS
import DSL
import HTML
import JS

/// Every notification on a page of its own: the list on the left, the
/// chosen item's context on the right (its facts, text, actions, and
/// "mark unread" / "handled"); on a narrow screen the detail is a second
/// view with a way back. One row above: the categories as a filter (with
/// "Ongelezen"), one sort (newest, urgency, open first) and one switch to
/// group by category. Sort and grouping are remembered.
///
/// It reads the store of the header's bell (`CardNavigation.Notifications`,
/// `window.cardNavNotifications`), so a page with an inbox has the bell in
/// its header; it shows every item, technical ones one by one and handled
/// ones dimmed. The chosen item is in the address (`#melding-<id>`).
public struct NotificationInbox:
    Sendable
{
    public static let block = "wc-inbox"

    public struct Copy:
        Sendable,
        Hashable
    {
        public var filter: String
        public var all: String
        public var unread: String
        public var sort: String
        public var sortRecent: String
        public var sortUrgency: String
        public var sortStatus: String
        public var group: String
        public var markAllRead: String
        public var empty: String
        public var placeholder: String
        public var back: String
        public var open: String
        public var markUnread: String
        public var resolve: String
        public var reopen: String
        public var resolved: String
        public var urgent: String
        public var locale: String

        public init(
            filter: String,
            all: String,
            unread: String,
            sort: String,
            sortRecent: String,
            sortUrgency: String,
            sortStatus: String,
            group: String,
            markAllRead: String,
            empty: String,
            placeholder: String,
            back: String,
            open: String,
            markUnread: String,
            resolve: String,
            reopen: String,
            resolved: String,
            urgent: String,
            locale: String
        ) {
            self.filter = filter
            self.all = all
            self.unread = unread
            self.sort = sort
            self.sortRecent = sortRecent
            self.sortUrgency = sortUrgency
            self.sortStatus = sortStatus
            self.group = group
            self.markAllRead = markAllRead
            self.empty = empty
            self.placeholder = placeholder
            self.back = back
            self.open = open
            self.markUnread = markUnread
            self.resolve = resolve
            self.reopen = reopen
            self.resolved = resolved
            self.urgent = urgent
            self.locale = locale
        }

        public static let dutch = Copy(
            filter: "Soort",
            all: "Alle",
            unread: "Ongelezen",
            sort: "Volgorde",
            sortRecent: "Nieuwste eerst",
            sortUrgency: "Dringendste eerst",
            sortStatus: "Open eerst",
            group: "Per soort",
            markAllRead: "Alles gelezen",
            empty: "Geen meldingen hier.",
            placeholder: "Kies een melding om te zien wat er speelt en wat je kunt doen.",
            back: "Alle meldingen",
            open: "Openen",
            markUnread: "Markeer als ongelezen",
            resolve: "Afgehandeld",
            reopen: "Weer openzetten",
            resolved: "Afgehandeld",
            urgent: "Dringend",
            locale: "nl-NL"
        )

        public static let english = Copy(
            filter: "Kind",
            all: "All",
            unread: "Unread",
            sort: "Order",
            sortRecent: "Newest first",
            sortUrgency: "Most urgent first",
            sortStatus: "Open first",
            group: "By kind",
            markAllRead: "Mark all read",
            empty: "No notifications here.",
            placeholder: "Pick a notification to see what's going on and what you can do.",
            back: "All notifications",
            open: "Open",
            markUnread: "Mark unread",
            resolve: "Handled",
            reopen: "Reopen",
            resolved: "Handled",
            urgent: "Urgent",
            locale: "en-GB"
        )
    }

    public var copy: Copy
    /// Where sort and grouping are remembered (localStorage).
    public var storageKey: String

    public init(
        copy: Copy = .dutch,
        storageKey: String = "wc-inbox-preferences"
    ) {
        self.copy = copy
        self.storageKey = storageKey
    }

    static func element(
        _ name: String
    ) -> String {
        block + "__" + name
    }

    public var nodes: ReusableComponentNodes {
        .body(
            [node()],
            stylesheets: [Self.stylesheet()],
            scripts: [Self.runtime]
        )
    }

    public func node() -> any HTMLNode {
        let e = Self.element
        return HTML.section(
            [
                "class": Self.block,
                "data-inbox": "",
                "data-view": "list",
                "data-storage-key": storageKey,
                "data-locale": copy.locale,
                "data-all": copy.all,
                "data-unread": copy.unread,
                "data-empty": copy.empty,
                "data-placeholder": copy.placeholder,
                "data-back": copy.back,
                "data-open": copy.open,
                "data-mark-unread": copy.markUnread,
                "data-resolve": copy.resolve,
                "data-reopen": copy.reopen,
                "data-resolved": copy.resolved,
                "data-urgent": copy.urgent,
            ]
        ) {
            HTML.div(["class": e("bar")]) {
                HTML.div(["class": e("chips"), "role": "group", "aria-label": copy.filter, "data-inbox-chips": ""]) {}
                HTML.div(["class": e("tools")]) {
                    HTML.label(["class": e("sort")]) {
                        HTML.span(["class": e("tool-label")]) { HTML.text(copy.sort) }
                        HTML.select(["data-inbox-sort": ""]) {
                            HTML.option(["value": "recent"]) { HTML.text(copy.sortRecent) }
                            HTML.option(["value": "urgency"]) { HTML.text(copy.sortUrgency) }
                            HTML.option(["value": "status"]) { HTML.text(copy.sortStatus) }
                        }
                    }
                    HTML.button(["type": "button", "class": e("toggle"), "aria-pressed": "false", "data-inbox-group": ""]) { HTML.text(copy.group) }
                    HTML.button(["type": "button", "class": e("read-all"), "data-inbox-read-all": ""]) { HTML.text(copy.markAllRead) }
                }
            }
            HTML.div(["class": e("panes")]) {
                HTML.div(["class": e("list"), "data-inbox-list": ""]) {}
                HTML.el(.article, ["class": e("detail"), "data-inbox-detail": "", "aria-live": "polite"]) {
                    HTML.p(["class": e("placeholder")]) { HTML.text(copy.placeholder) }
                }
            }
        }
    }

    // MARK: - Styles

    public static func stylesheet() -> CSSStyleSheet {
        func t(_ key: CSSTheme.Key) -> String { CSSTheme.value(key).description }
        func e(_ name: String) -> String { "." + element(name) }
        let root = "." + block

        let ink = t(.color(.text))
        let mute = t(.color(.text_muted))
        let soft = "color-mix(in oklab, \(mute) 77%, \(ink))"
        let blue = t(.color(.brand))
        let card = t(.color(.surface_raised))
        let ground = t(.color(.surface))
        let line = t(.color(.border_subtle))
        let danger = t(.color(.danger))
        let warning = t(.color(.warning))
        let success = t(.color(.success))
        let pill = t(.radius(.pill))
        let rCard = t(.radius(.l))
        let rInner = t(.radius(.m))
        let font = t(.font(.body))
        let fast = t(.duration(.fast))
        let normal = t(.duration(.normal))
        let ease = t(.easing)
        let strong = t(.weight(.strong))
        let label = "font-family: \(t(.labelFont)); font-size: \(t(.labelSize)); font-weight: \(t(.labelWeight)); letter-spacing: \(t(.labelTracking)); text-transform: \(t(.labelCase))"
        let button = "display: inline-flex; align-items: center; gap: 6px; min-height: 36px; padding: 6px 14px; border: 1px solid \(line); border-radius: \(pill); background: \(card); color: \(ink); font: 500 .88rem \(font); text-decoration: none; cursor: pointer; transition: background \(fast) \(ease), border-color \(fast) \(ease), color \(fast) \(ease)"

        return CSSStyleSheet(
            rules: [
                themedRule(root, "display: grid; gap: 16px; color: \(ink); font-family: \(font)"),
                themedRule("\(root) *", "box-sizing: border-box"),
                themedRule("\(root) button:focus-visible, \(root) a:focus-visible, \(root) select:focus-visible", "outline: 2px solid \(t(.color(.focus))); outline-offset: 2px"),

                // one row: the kinds as chips, then order, grouping, all read
                themedRule(e("bar"), "display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 10px 16px"),
                themedRule(e("chips"), "display: flex; flex-wrap: wrap; gap: 6px"),
                themedRule(e("chip"), button + "; min-height: 32px; padding: 4px 12px; font-size: .85rem"),
                themedRule(e("chip") + ":hover", "border-color: \(blue)"),
                themedRule(e("chip") + "[aria-pressed=true]", "border-color: transparent; background: \(ink); color: \(card)"),
                themedRule(e("chip-count"), "color: inherit; opacity: .6; font-variant-numeric: tabular-nums"),
                themedRule(e("tools"), "display: flex; flex-wrap: wrap; align-items: center; gap: 8px"),
                themedRule(e("sort"), "display: inline-flex; align-items: center; gap: 8px"),
                themedRule(e("tool-label"), "color: \(mute); \(label)"),
                themedRule(e("sort") + " select", "min-height: 36px; padding: 6px 30px 6px 12px; border: 1px solid \(line); border-radius: \(pill); background: \(card); color: \(ink); font: 500 .88rem \(font)"),
                themedRule("\(e("toggle")), \(e("read-all"))", button),
                themedRule("\(e("toggle")):hover, \(e("read-all")):hover", "border-color: \(blue)"),
                themedRule(e("toggle") + "[aria-pressed=true]", "border-color: \(blue); color: \(blue)"),

                // the panes: the list beside the detail
                themedRule(e("panes"), "display: grid; grid-template-columns: minmax(280px, 400px) minmax(0, 1fr); gap: 16px; align-items: start"),
                themedRule(e("list"), "display: grid; gap: 2px; padding: 6px; border-radius: \(rCard); background: \(card); box-shadow: \(t(.shadow(.low)))"),
                themedRule(e("group"), "display: flex; justify-content: space-between; padding: 12px 12px 6px; color: \(mute); \(label)"),
                themedRule(e("group") + ":not(:first-child)", "margin-top: 6px; border-top: 1px solid \(line)"),
                themedRule(e("empty"), "margin: 0; padding: 28px 16px; color: \(soft); text-align: center"),

                themedRule(e("item"), "position: relative; display: grid; grid-template-columns: 10px minmax(0, 1fr); gap: 10px; width: 100%; padding: 12px; border: 0; border-radius: \(rInner); background: transparent; color: \(ink); font: inherit; text-align: left; cursor: pointer; transition: background \(fast) \(ease)"),
                themedRule(e("item") + ":hover", "background: \(ground)"),
                themedRule(e("item") + "[aria-current=true]", "background: color-mix(in oklab, \(blue) 10%, \(card))"),
                themedRule(e("item") + "[aria-current=true]::before", "content: \"\"; position: absolute; left: 0; top: 10px; bottom: 10px; width: 3px; border-radius: \(pill); background: \(blue)"),
                themedRule(e("item") + "[data-resolved]", "opacity: .62"),
                themedRule(e("dot"), "width: 8px; height: 8px; margin-top: 7px; border-radius: 50%; background: \(blue); opacity: 0; transform: scale(.4); transition: opacity \(normal) ease, transform \(normal) \(ease)"),
                themedRule(e("item") + "[data-unread] " + e("dot"), "opacity: 1; transform: none"),
                themedRule(e("item") + "[data-urgency=high][data-unread] " + e("dot"), "background: \(danger)"),
                themedRule(e("item") + "[data-tone=technical] " + e("dot"), "background: \(warning)"),
                themedRule(e("body"), "display: grid; gap: 3px; min-width: 0"),
                themedRule(e("meta"), "display: flex; flex-wrap: wrap; align-items: baseline; gap: 4px 8px; color: \(mute); font-size: .78rem"),
                themedRule(e("label"), "color: \(blue); \(label)"),
                themedRule("[data-tone=technical] " + e("label"), "color: color-mix(in oklab, \(warning) 60%, \(ink))"),
                themedRule(e("urgent"), "padding: 0 7px; border-radius: \(pill); background: color-mix(in oklab, \(danger) 14%, transparent); color: color-mix(in oklab, \(danger) 75%, \(ink)); font-weight: \(strong); font-size: .72rem; line-height: 1.5"),
                themedRule(e("done"), "padding: 0 7px; border-radius: \(pill); background: color-mix(in oklab, \(success) 16%, transparent); color: color-mix(in oklab, \(success) 70%, \(ink)); font-weight: \(strong); font-size: .72rem; line-height: 1.5"),
                themedRule(e("title"), "color: \(soft); font-size: .98rem; font-weight: 500; line-height: 1.3"),
                themedRule(e("item") + "[data-unread] " + e("title"), "color: \(ink); font-weight: \(strong)"),
                themedRule(e("text"), "overflow: hidden; display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; color: \(soft); font-size: .88rem; line-height: 1.35"),

                // the detail: what the item is about and what to do
                themedRule(e("detail"), "position: sticky; top: 96px; min-height: 260px; padding: clamp(18px, 2.6vw, 30px); border-radius: \(rCard); background: \(card); box-shadow: \(t(.shadow(.low)))"),
                themedRule(e("placeholder"), "margin: 0; padding: 60px 12px; color: \(soft); text-align: center"),
                themedRule(e("pane"), "display: grid; gap: 14px; animation: wc-inbox-in \(normal) \(ease)"),
                themedRule(e("back"), "display: none; justify-self: start; padding: 4px 0; border: 0; background: none; color: \(blue); font: 500 .9rem \(font); cursor: pointer"),
                themedRule(e("pane") + " h2", "margin: 0; font-size: clamp(1.25rem, 2.2vw, 1.55rem); line-height: 1.2; letter-spacing: \(t(.tracking(.l)))"),
                themedRule(e("when"), "margin: -6px 0 0; color: \(mute); font-size: .85rem"),
                themedRule(e("lead"), "margin: 0; color: \(ink); font-size: 1rem; line-height: 1.5"),
                themedRule(e("facts"), "display: grid; grid-template-columns: max-content minmax(0, 1fr); gap: 6px 18px; margin: 0; padding: 14px 16px; border-radius: \(rInner); background: \(ground)"),
                themedRule(e("facts") + " dt", "color: \(mute); font-size: .88rem"),
                themedRule(e("facts") + " dd", "margin: 0; font-size: .92rem; overflow-wrap: anywhere"),
                themedRule(e("prose"), "margin: 0; color: \(soft); line-height: 1.55; white-space: pre-wrap"),
                themedRule(e("code"), "margin: 0; max-height: 18rem; overflow: auto; padding: 12px 14px; border-radius: \(rInner); background: \(ground); font: .8rem/1.45 \(t(.font(.mono))); white-space: pre-wrap"),
                themedRule(e("actions"), "display: flex; flex-wrap: wrap; gap: 8px; padding-top: 4px"),
                themedRule(e("action"), button),
                themedRule(e("action") + ":hover", "border-color: \(blue)"),
                themedRule(e("action") + "[data-primary]", "border-color: transparent; background: \(t(.color(.action))); color: \(t(.color(.action_contrast)))"),
                themedRule(e("action") + "[data-primary]:hover", "background: \(t(.color(.action_hover)))"),
                themedRule(e("foot"), "display: flex; flex-wrap: wrap; gap: 4px 14px; padding-top: 12px; border-top: 1px solid \(line)"),
                themedRule(e("quiet"), "padding: 4px 0; border: 0; background: none; color: \(mute); font: 500 .85rem \(font); cursor: pointer"),
                themedRule(e("quiet") + ":hover", "color: \(ink)"),
            ],
            media: [
                // narrow: one pane at a time, the detail as a second view
                CSS.media(
                    "(max-width: 859px)",
                    themedRule(e("panes"), "grid-template-columns: minmax(0, 1fr)"),
                    themedRule("\(root)[data-view=list] \(e("detail"))", "display: none"),
                    themedRule("\(root)[data-view=detail] \(e("list")), \(root)[data-view=detail] \(e("bar"))", "display: none"),
                    themedRule(e("detail"), "position: static"),
                    themedRule(e("back"), "display: inline-flex; gap: 6px")
                ),
                CSS.media(
                    "(prefers-reduced-motion: reduce)",
                    themedRule(e("pane"), "animation: none"),
                    themedRule("\(e("item")), \(e("dot"))", "transition: none")
                ),
            ],
            keyframes: [
                CSS.keyframes("wc-inbox-in") {
                    CSS.from {
                        CSS.decl("opacity", "0")
                        CSS.decl("transform", "translateY(6px)")
                    }
                    CSS.to {
                        CSS.decl("opacity", "1")
                        CSS.decl("transform", "none")
                    }
                },
            ]
        )
    }

    // MARK: - Runtime

    public static var runtime: JSScript {
        JSSource(script).as_inline_script()
    }

    static let script = #"""
(() => {
  const start = () => document.querySelectorAll('[data-inbox]').forEach((root) => {
    if (root.hasAttribute('data-inbox-ready')) return;
    root.setAttribute('data-inbox-ready', '');
    const api = window.cardNavNotifications;
    const t = (name, fallback) => root.getAttribute('data-' + name) || fallback;
    const key = t('storage-key', 'wc-inbox-preferences');
    const prefs = (() => {
      try { return Object.assign({ sort: 'recent', group: false }, JSON.parse(localStorage.getItem(key) || '{}')); } catch (_) { return { sort: 'recent', group: false }; }
    })();
    const savePrefs = () => { try { localStorage.setItem(key, JSON.stringify(prefs)); } catch (_) {} };
    const chips = root.querySelector('[data-inbox-chips]');
    const list = root.querySelector('[data-inbox-list]');
    const detail = root.querySelector('[data-inbox-detail]');
    const sort = root.querySelector('[data-inbox-sort]');
    const group = root.querySelector('[data-inbox-group]');
    const readAll = root.querySelector('[data-inbox-read-all]');
    const fromHash = () => { const m = /^#melding-(.+)$/.exec(window.location.hash || ''); return m ? decodeURIComponent(m[1]) : null; };
    let filter = 'all';
    let selected = fromHash();
    let shownId = null;

    const make = (tag, className, text) => {
      const node = document.createElement(tag);
      if (className) node.className = className;
      if (text != null) node.textContent = text;
      return node;
    };
    const time = (item) => { const v = item.at ? Date.parse(item.at) : NaN; return isNaN(v) ? 0 : v; };
    const formats = (() => {
      try {
        const locale = t('locale', 'nl-NL');
        return {
          short: new Intl.DateTimeFormat(locale, { day: 'numeric', month: 'short' }),
          long: new Intl.DateTimeFormat(locale, { weekday: 'long', day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' }),
        };
      } catch (_) { return null; }
    })();
    const stamp = (item, kind) => (time(item) && formats ? formats[kind].format(new Date(time(item))) : '');
    const URGENCY = { high: 0, normal: 1, low: 2 };
    const sorters = {
      recent: (a, b) => time(b) - time(a),
      urgency: (a, b) => (a.resolved - b.resolved) || (URGENCY[a.urgency] - URGENCY[b.urgency]) || (time(b) - time(a)),
      status: (a, b) => (a.resolved - b.resolved) || (b.unread - a.unread) || (time(b) - time(a)),
    };
    const order = () => {
      const known = api.categories().map((c) => c.key);
      return (key) => { const i = known.indexOf(key); return i === -1 ? known.length : i; };
    };

    const meta = (item, className) => {
      const row = make('span', className);
      if (item.label) row.appendChild(make('span', 'wc-inbox__label', item.label));
      if (item.urgency === 'high' && !item.resolved) row.appendChild(make('span', 'wc-inbox__urgent', t('urgent', 'Dringend')));
      if (item.resolved) row.appendChild(make('span', 'wc-inbox__done', t('resolved', 'Afgehandeld')));
      return row;
    };

    const renderChips = (items) => {
      const rank = order();
      const counts = new Map();
      items.forEach((item) => counts.set(item.category, (counts.get(item.category) || 0) + 1));
      const unread = items.filter((item) => item.unread).length;
      const options = [['all', t('all', 'Alle'), items.length]];
      if (unread || filter === 'unread') options.push(['unread', t('unread', 'Ongelezen'), unread]);
      Array.from(counts.keys()).sort((a, b) => rank(a) - rank(b)).forEach((category) => {
        options.push([category, api.categoryLabel(category) || category, counts.get(category)]);
      });
      if (!options.some((option) => option[0] === filter)) filter = 'all';
      chips.replaceChildren(...options.map(([value, label, count]) => {
        const chip = make('button', 'wc-inbox__chip', label + ' ');
        chip.setAttribute('type', 'button');
        chip.setAttribute('data-filter', value);
        chip.setAttribute('aria-pressed', String(value === filter));
        chip.appendChild(make('span', 'wc-inbox__chip-count', String(count)));
        chip.addEventListener('click', () => { filter = value; render(); });
        return chip;
      }));
    };

    const row = (item) => {
      const node = make('button', 'wc-inbox__item');
      node.setAttribute('type', 'button');
      node.setAttribute('data-id', item.id);
      node.setAttribute('data-tone', item.tone);
      node.setAttribute('data-category', item.category);
      node.setAttribute('data-urgency', item.urgency);
      if (item.unread) node.setAttribute('data-unread', '');
      if (item.resolved) node.setAttribute('data-resolved', '');
      node.setAttribute('aria-current', String(item.id === selected));
      const dot = make('span', 'wc-inbox__dot');
      dot.setAttribute('aria-hidden', 'true');
      const body = make('span', 'wc-inbox__body');
      const head = meta(item, 'wc-inbox__meta');
      const when = stamp(item, 'short');
      if (when) head.appendChild(make('time', null, when));
      body.appendChild(head);
      body.appendChild(make('span', 'wc-inbox__title', item.title));
      if (item.text) body.appendChild(make('span', 'wc-inbox__text', item.text));
      node.appendChild(dot);
      node.appendChild(body);
      node.addEventListener('click', () => select(item.id, true));
      return node;
    };

    const renderList = (items) => {
      const shown = items
        .filter((item) => filter === 'all' || (filter === 'unread' ? item.unread : item.category === filter))
        .sort(sorters[prefs.sort] || sorters.recent);
      if (!shown.length) {
        list.replaceChildren(make('p', 'wc-inbox__empty', t('empty', 'Geen meldingen hier.')));
        return;
      }
      if (!prefs.group) {
        list.replaceChildren(...shown.map(row));
        return;
      }
      const rank = order();
      const groups = new Map();
      shown.forEach((item) => { if (!groups.has(item.category)) groups.set(item.category, []); groups.get(item.category).push(item); });
      const nodes = [];
      Array.from(groups.keys()).sort((a, b) => rank(a) - rank(b)).forEach((category) => {
        const head = make('div', 'wc-inbox__group');
        head.setAttribute('data-group', category);
        head.appendChild(make('span', null, api.categoryLabel(category) || category));
        head.appendChild(make('span', null, String(groups.get(category).length)));
        nodes.push(head);
        groups.get(category).forEach((item) => nodes.push(row(item)));
      });
      list.replaceChildren(...nodes);
    };

    const renderDetail = () => {
      const item = selected ? api.get(selected) : null;
      if (!item) {
        shownId = null;
        root.setAttribute('data-view', 'list');
        detail.replaceChildren(make('p', 'wc-inbox__placeholder', t('placeholder', '')));
        return;
      }
      const pane = make('div', 'wc-inbox__pane');
      // the entrance plays only when another item is chosen, not on every update
      if (shownId === item.id) pane.style.animation = 'none';
      shownId = item.id;
      pane.setAttribute('data-id', item.id);
      const back = make('button', 'wc-inbox__back', '← ' + t('back', 'Alle meldingen'));
      back.setAttribute('type', 'button');
      back.addEventListener('click', () => { root.setAttribute('data-view', 'list'); const current = list.querySelector('[aria-current=true]'); if (current) current.focus(); });
      pane.appendChild(back);
      pane.appendChild(meta(item, 'wc-inbox__meta'));
      const title = make('h2', null, item.title);
      title.setAttribute('tabindex', '-1');
      pane.appendChild(title);
      const when = stamp(item, 'long');
      if (when) pane.appendChild(make('p', 'wc-inbox__when', when));
      if (item.text) pane.appendChild(make('p', 'wc-inbox__lead', item.text));
      const d = item.detail || {};
      if (d.facts && d.facts.length) {
        const facts = make('dl', 'wc-inbox__facts');
        d.facts.forEach(([label, value]) => { facts.appendChild(make('dt', null, label)); facts.appendChild(make('dd', null, value)); });
        pane.appendChild(facts);
      }
      if (d.body) pane.appendChild(make(d.code ? 'pre' : 'p', d.code ? 'wc-inbox__code' : 'wc-inbox__prose', d.body));
      const actions = make('div', 'wc-inbox__actions');
      item.actions.forEach((act, index) => {
        const node = make(act.href ? 'a' : 'button', 'wc-inbox__action', act.label);
        if (act.href) node.setAttribute('href', act.href); else node.setAttribute('type', 'button');
        if (act.primary) node.setAttribute('data-primary', '');
        node.addEventListener('click', () => { api.perform(item.id, index); });
        actions.appendChild(node);
      });
      if (item.href) {
        const open = make('a', 'wc-inbox__action', t('open', 'Openen'));
        open.setAttribute('href', item.href);
        if (!item.actions.some((act) => act.primary)) open.setAttribute('data-primary', '');
        actions.appendChild(open);
      }
      if (actions.children.length) pane.appendChild(actions);
      const foot = make('div', 'wc-inbox__foot');
      if (!item.unread && !item.resolved) {
        const unread = make('button', 'wc-inbox__quiet', t('mark-unread', 'Markeer als ongelezen'));
        unread.setAttribute('type', 'button');
        unread.setAttribute('data-inbox-unread', '');
        unread.addEventListener('click', () => api.markUnread(item.id));
        foot.appendChild(unread);
      }
      const resolve = make('button', 'wc-inbox__quiet', item.resolved ? t('reopen', 'Weer openzetten') : t('resolve', 'Afgehandeld'));
      resolve.setAttribute('type', 'button');
      resolve.setAttribute('data-inbox-resolve', '');
      resolve.addEventListener('click', () => api.resolve(item.id, !item.resolved));
      foot.appendChild(resolve);
      pane.appendChild(foot);
      detail.replaceChildren(pane);
    };

    const render = () => {
      const items = api.items({ fold: false });
      renderChips(items);
      renderList(items);
      renderDetail();
      sort.value = prefs.sort;
      group.setAttribute('aria-pressed', String(prefs.group));
      readAll.hidden = !items.some((item) => item.unread);
    };

    const select = (id, chosen) => {
      selected = id;
      root.setAttribute('data-view', 'detail');
      if (chosen && window.history && window.history.replaceState) {
        window.history.replaceState(null, '', window.location.pathname + window.location.search + '#melding-' + encodeURIComponent(id));
      }
      // reading sends the store's update, which renders; an unknown id renders here
      if (api.get(id)) api.read(id); else render();
      if (chosen) {
        const heading = detail.querySelector('h2');
        if (heading && heading.focus) heading.focus({ preventScroll: true });
      }
    };

    sort.addEventListener('change', () => { prefs.sort = sort.value; savePrefs(); render(); });
    group.addEventListener('click', () => { prefs.group = !prefs.group; savePrefs(); render(); });
    readAll.addEventListener('click', () => api.readAll());
    // up and down walk the list
    list.addEventListener('keydown', (e) => {
      if (e.key !== 'ArrowDown' && e.key !== 'ArrowUp') return;
      const rows = Array.from(list.querySelectorAll('.wc-inbox__item'));
      const at = rows.indexOf(e.target);
      const next = rows[at + (e.key === 'ArrowDown' ? 1 : -1)];
      if (at === -1 || !next) return;
      e.preventDefault();
      select(next.getAttribute('data-id'), false);
      const again = list.querySelector('[data-id="' + next.getAttribute('data-id') + '"]');
      if (again) again.focus();
    });
    window.addEventListener('hashchange', () => { const id = fromHash(); if (id && id !== selected) select(id, false); });
    document.addEventListener('card-nav:notifications-update', render);
    if (selected) select(selected, false); else render();
  });

  if (window.cardNavNotifications) start();
  else document.addEventListener('card-nav:notifications-ready', start, { once: true });
})();
"""#
}
