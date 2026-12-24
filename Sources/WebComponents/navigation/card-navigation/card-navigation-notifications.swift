import CSS
import DSL
import HTML
import JS

extension CardNavigation {
    /// What needs the visitor's attention, at the right of the bar: a bell
    /// with the number of unread items in a circle, and a card that drops
    /// from it with the open items, unread first, each with its first
    /// actions under it, and a link to the inbox (`NotificationInbox`).
    /// Toasts (feedback on what you just did) stay with `SiteNotifier`;
    /// these stay until read.
    ///
    /// A built page holds no items: sources fill them through
    /// `window.cardNavNotifications.set(source, items)`, each replacing its
    /// own (the server's feed, the page itself, `SiteNotifier` in its
    /// `.collected` placement). A source that may load first pushes
    /// `[source, items]` onto `window.cardNavNotificationsQueue`. An item:
    ///
    /// - `id`, `title`; `version` (a new one is unread again), `text`,
    ///   `href`, `at` (ISO)
    /// - `category`: one of `categories` (planning, betaling, …); its label
    ///   shows unless the item has its own `label`
    /// - `urgency`: `high`, `normal` (default), `low`
    /// - `status`: `open` (default) or `resolved` (handled at the source;
    ///   out of the bell, dimmed in the inbox)
    /// - `tone`: `attention` (default), `info` or `technical`: technical
    ///   items fold into one item in the bell, which sends
    ///   `card-nav:notifications-group` (`detail.group = "technical"`)
    /// - `actions`: `[{ label, href? , action?, primary? }]`: a link, or an
    ///   action the page handles on `card-nav:notifications-action`
    ///   (`detail.item`, `detail.action`)
    /// - `detail`: `{ facts: [[label, value]], body, code? }` for the inbox
    /// - `read: true`: the server already knows it was read
    ///
    /// Read and resolved state are per id and version, kept in localStorage
    /// under `storageKey`, and announced (`card-nav:notifications-read`,
    /// `card-nav:notifications-resolve`) for the server to keep. Every
    /// change sends `card-nav:notifications-update`.
    ///
    /// Signed out and empty, the bell isn't shown; it appears with the
    /// first item. Signed in (`window.cardNavAccount`) it stays.
    public struct Notifications:
        Sendable,
        Hashable
    {
        /// A kind of notification: its key on items, its label on screen.
        public struct Category:
            Sendable,
            Hashable
        {
            public var key: String
            public var label: String

            public init(
                _ key: String,
                _ label: String
            ) {
                self.key = key
                self.label = label
            }
        }

        public struct Copy:
            Sendable,
            Hashable
        {
            public var title: String
            /// After the number in the bell's name ("Meldingen, 3 ongelezen").
            public var unread: String
            public var markAllRead: String
            public var empty: String
            /// The link to the inbox under the bell's items.
            public var all: String
            /// The chip on an urgent item.
            public var urgent: String
            /// The technical group's title after its number, one and many.
            public var technicalOne: String
            public var technicalMany: String
            public var technicalText: String
            /// For dates (`Intl.DateTimeFormat`).
            public var locale: String

            public init(
                title: String,
                unread: String,
                markAllRead: String,
                empty: String,
                all: String,
                urgent: String,
                technicalOne: String,
                technicalMany: String,
                technicalText: String,
                locale: String
            ) {
                self.title = title
                self.unread = unread
                self.markAllRead = markAllRead
                self.empty = empty
                self.all = all
                self.urgent = urgent
                self.technicalOne = technicalOne
                self.technicalMany = technicalMany
                self.technicalText = technicalText
                self.locale = locale
            }

            public static let dutch = Copy(
                title: "Meldingen",
                unread: "ongelezen",
                markAllRead: "Alles gelezen",
                empty: "Niets dat je aandacht nodig heeft.",
                all: "Alle meldingen",
                urgent: "Dringend",
                technicalOne: "technisch probleem opgetreden",
                technicalMany: "technische problemen opgetreden",
                technicalText: "Meld het aan ons ontwikkelteam, dan lossen we het op.",
                locale: "nl-NL"
            )

            public static let english = Copy(
                title: "Notifications",
                unread: "unread",
                markAllRead: "Mark all read",
                empty: "Nothing needs your attention.",
                all: "All notifications",
                urgent: "Urgent",
                technicalOne: "technical problem occurred",
                technicalMany: "technical problems occurred",
                technicalText: "Tell our developers and we'll fix it.",
                locale: "en-GB"
            )
        }

        public static let dutchCategories: [Category] = [
            .init("planning", "Planning"),
            .init("betaling", "Betaling"),
            .init("traject", "Traject"),
            .init("aanvraag", "Aanvraag"),
            .init("techniek", "Techniek"),
            .init("overig", "Overig"),
        ]

        public static let englishCategories: [Category] = [
            .init("planning", "Scheduling"),
            .init("betaling", "Payment"),
            .init("traject", "Programme"),
            .init("aanvraag", "Request"),
            .init("techniek", "Technical"),
            .init("overig", "Other"),
        ]

        public var copy: Copy
        /// The localStorage key of the read state; one per host's audience
        /// (a client's and the team's lists never mix).
        public var storageKey: String
        /// In this order in the inbox's filter and groups; `techniek` is
        /// where technical items go, `overig` where items without one go.
        public var categories: [Category]
        /// The inbox page, linked under the bell's items.
        public var inbox: String?
        /// The most items the bell shows; the inbox has the rest.
        public var limit: Int

        public init(
            copy: Copy = .dutch,
            storageKey: String = "card-nav-notifications-read",
            categories: [Category] = Notifications.dutchCategories,
            inbox: String? = nil,
            limit: Int = 6
        ) {
            self.copy = copy
            self.storageKey = storageKey
            self.categories = categories
            self.inbox = inbox
            self.limit = limit
        }

        /// `[{"key":…,"label":…}]` for the runtime.
        var categoriesJSON: String {
            "[" + categories.map { "{\"key\":\(Self.json($0.key)),\"label\":\(Self.json($0.label))}" }.joined(separator: ",") + "]"
        }

        static func json(
            _ text: String
        ) -> String {
            var out = "\""
            for scalar in text.unicodeScalars {
                switch scalar {
                case "\"": out += "\\\""
                case "\\": out += "\\\\"
                case "\n": out += "\\n"
                case "\r": out += "\\r"
                case "\t": out += "\\t"
                default:
                    if scalar.value < 0x20 {
                        let hex = String(scalar.value, radix: 16)
                        out += "\\u" + String(repeating: "0", count: 4 - hex.count) + hex
                    } else {
                        out.unicodeScalars.append(scalar)
                    }
                }
            }
            return out + "\""
        }
    }
}

// MARK: - Markup

extension CardNavigation {
    /// The bell and its card in the bar.
    func notificationsControl(
        _ notifications: Notifications
    ) -> any HTMLNode {
        notifications.control(id: menuID + "-notifications", account: account?.state ?? .signedOut)
    }
}

extension CardNavigation.Notifications {
    /// The bell and its card, for any header (`CardNavigation` places it in
    /// its bar; a docs header in its actions): `data-empty` until an item
    /// arrives, hidden then while `account` is signed out. With it go
    /// `stylesheet(narrow:)` and `script`, once per page.
    public func control(
        id cardID: String,
        account: CardNavigation.Account.State = .signedOut
    ) -> any HTMLNode {
        let e = CardNavigation.element
        let notifications = self
        let copy = notifications.copy
        var attributes: HTMLAttribute = [
            "class": e("notes"),
            "data-card-nav-notes": "",
            "data-card-nav-account": account.rawValue,
            "data-empty": "",
            "data-storage-key": notifications.storageKey,
            "data-locale": copy.locale,
            "data-title": copy.title,
            "data-unread": copy.unread,
            "data-urgent": copy.urgent,
            "data-all": copy.all,
            "data-limit": String(notifications.limit),
            "data-categories": notifications.categoriesJSON,
            "data-technical-one": copy.technicalOne,
            "data-technical-many": copy.technicalMany,
            "data-technical-text": copy.technicalText,
        ]
        if let inbox = notifications.inbox {
            attributes.merge(["data-inbox-link": inbox])
        }
        return HTML.div(attributes) {
            HTML.button(["type": "button", "class": e("bell"), "data-card-nav": "notes", "aria-expanded": "false", "aria-controls": cardID, "aria-label": copy.title, "title": copy.title]) {
                HTML.raw(CardNavigation.bellIcon)
                HTML.span(["class": e("count"), "data-card-nav-notes-count": "", "aria-hidden": "true", "hidden": ""]) {}
            }
            HTML.div(["id": cardID, "class": e("notes-card"), "role": "region", "aria-label": copy.title]) {
                HTML.div(["class": e("notes-head")]) {
                    HTML.p(["class": e("notes-title")]) { HTML.text(copy.title) }
                    HTML.button(["type": "button", "class": e("notes-all"), "data-card-nav": "notes-read", "hidden": ""]) { HTML.text(copy.markAllRead) }
                }
                HTML.ul(["class": e("notes-list"), "role": "list", "data-card-nav-notes-list": ""]) {}
                HTML.p(["class": e("notes-empty"), "data-card-nav-notes-empty": ""]) { HTML.text(copy.empty) }
                if let inbox = notifications.inbox {
                    HTML.a(inbox, ["class": e("notes-more"), "data-card-nav-notes-more": ""]) { HTML.text(copy.all) }
                }
            }
        }
    }

    /// The bell's runtime (`window.cardNavNotifications`).
    public static var script: JSScript {
        JSSource(CardNavigation.notificationsScript).as_inline_script()
    }
}

extension CardNavigation {
    static let bellIcon = #"<svg width="20" height="20" viewBox="0 0 24 24" aria-hidden="true"><path d="M6 16.5V11a6 6 0 0 1 12 0v5.5l1.5 2H4.5z" fill="none" stroke="currentColor" stroke-width="2" stroke-linejoin="round"/><path d="M10 21h4" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"/></svg>"#
}

// MARK: - Styles

extension CardNavigation {
    /// The bell, its counter and the card; read only when `notifications`
    /// is set.
    func notificationsCSS() -> CSSStyleSheet {
        Notifications.stylesheet(narrow: breakpoints.bar)
    }
}

extension CardNavigation.Notifications {
    /// The bell's rules, theme tokens only; below `narrow` (px) the card
    /// spans its header.
    public static func stylesheet(
        narrow: Int = 768
    ) -> CSSStyleSheet {
        func t(_ key: CSSTheme.Key) -> String { CSSTheme.value(key).description }
        func e(_ name: String) -> String { "." + CardNavigation.element(name) }
        func r(_ selector: String, _ body: String) -> CSSRule { themedRule(selector, body) }

        let ink = t(.color(.text))
        let mute = t(.color(.text_muted))
        let soft = "color-mix(in oklab, \(mute) 77%, \(ink))"
        let blue = t(.color(.brand))
        let card = t(.color(.surface_raised))
        let ground = t(.color(.surface))
        let line = t(.color(.border_subtle))
        let danger = t(.color(.danger))
        let onDanger = t(.color(.danger_contrast))
        let warning = t(.color(.warning))
        let pill = t(.radius(.pill))
        let rCard = t(.radius(.l))
        let rInner = t(.radius(.m))
        let font = t(.font(.body))
        let fast = t(.duration(.fast))
        let normal = t(.duration(.normal))
        let slow = t(.duration(.slow))
        let ease = t(.easing)
        let strong = t(.weight(.strong))
        let label = "font-family: \(t(.labelFont)); font-size: \(t(.labelSize)); font-weight: \(t(.labelWeight)); letter-spacing: \(t(.labelTracking)); text-transform: \(t(.labelCase))"

        return CSSStyleSheet(
            rules: [
                r(e("notes"), "position: relative; display: flex; align-items: center"),
                // it pops in only when it appears after the page's first paint, not on every page
                r(e("notes") + "[data-appear]", "animation: wc-card-nav-notes-in \(slow) \(ease)"),
                // signed out with nothing to say: no bell
                r(e("notes") + "[data-card-nav-account=\"signed-out\"][data-empty]", "display: none"),
                r(e("bell"), "position: relative; display: grid; place-items: center; width: 44px; height: 44px; padding: 0; border: 0; border-radius: 50%; background: transparent; color: \(ink); cursor: pointer; transition: background \(fast) \(ease)"),
                r(e("bell") + ":hover, " + e("bell") + "[aria-expanded=true]", "background: \(ground)"),
                r(e("bell") + " svg", "transform-origin: 50% 12%"),
                r(e("bell") + "[data-ring] svg", "animation: wc-card-nav-ring \(slow) \(ease) 2"),
                r(e("count"), "position: absolute; top: 3px; right: 1px; display: grid; place-items: center; min-width: 19px; height: 19px; padding: 0 5px; border-radius: \(pill); background: \(danger); color: \(onDanger); font: \(strong) .7rem/1 \(font); font-variant-numeric: tabular-nums; box-shadow: 0 0 0 2px \(card)"),
                r(e("count") + "[hidden]", "display: none"),
                r(e("count") + "[data-bump]", "animation: wc-card-nav-pop \(normal) \(ease)"),

                // the card: from the bell's top right corner
                r(e("notes-card"), "position: absolute; top: calc(100% + 10px); right: 0; z-index: 30; width: min(25rem, calc(100vw - 24px)); max-height: min(72vh, 34rem); display: flex; flex-direction: column; padding: 8px; border-radius: \(rCard); background: \(card); box-shadow: \(t(.shadow(.medium))), \(t(.shadow(.high))); visibility: hidden; opacity: 0; transform: translateY(-6px) scale(.97); transform-origin: top right; transition: opacity \(fast) ease, transform \(normal) \(ease), visibility 0s linear \(normal)"),
                r(e("notes-card") + ".is-open", "visibility: visible; opacity: 1; transform: none; transition-delay: 0s"),
                r(e("notes-head"), "display: flex; align-items: center; justify-content: space-between; gap: 12px; padding: 6px 8px 10px 12px; border-bottom: 1px solid \(line)"),
                r(e("notes-title"), "margin: 0; color: \(mute); \(label)"),
                r(e("notes-all"), "padding: 6px 10px; border: 0; border-radius: \(pill); background: transparent; color: \(blue); font: 500 .85rem \(font); cursor: pointer"),
                r(e("notes-all") + ":hover", "background: \(ground)"),
                r(e("notes-all") + "[hidden]", "display: none"),
                r(e("notes-list"), "display: grid; gap: 2px; margin: 0; padding: 6px 0 0; list-style: none; overflow-y: auto; overscroll-behavior: contain"),
                r(e("notes-list") + ":empty", "display: none"),
                r(e("notes-empty"), "margin: 0; padding: 18px 12px 14px; color: \(soft); font-size: .92rem; text-align: center"),
                r(e("notes-list") + ":not(:empty) + " + e("notes-empty"), "display: none"),
                r(e("notes-more"), "display: block; margin-top: 4px; padding: 11px 12px 6px; border-top: 1px solid \(line); color: \(blue); font: 500 .9rem \(font); text-align: center; text-decoration: none"),
                r(e("notes-more") + ":hover", "color: \(ink)"),

                // an item: the unread dot, its kind and time, title, a line; its actions under it
                r(e("note-row"), "display: grid; border-radius: \(rInner); transition: background \(fast) \(ease)"),
                r(e("note-row") + ":hover", "background: \(ground)"),
                r(e("note"), "display: grid; grid-template-columns: 10px minmax(0, 1fr); gap: 10px; width: 100%; padding: 10px 12px; border: 0; border-radius: \(rInner); background: transparent; color: \(ink); font: inherit; text-align: left; text-decoration: none; cursor: pointer"),
                r(e("note-dot"), "width: 8px; height: 8px; margin-top: 7px; border-radius: 50%; background: \(blue); opacity: 0; transform: scale(.4); transition: opacity \(normal) ease, transform \(normal) \(ease)"),
                r(e("note") + "[data-unread] " + e("note-dot"), "opacity: 1; transform: none"),
                r(e("note") + "[data-urgency=high][data-unread] " + e("note-dot"), "background: \(danger)"),
                r(e("note") + "[data-tone=technical] " + e("note-dot"), "background: \(warning)"),
                r(e("note-body"), "display: grid; gap: 2px; min-width: 0"),
                r(e("note-meta"), "display: flex; flex-wrap: wrap; gap: 4px 8px; align-items: baseline; color: \(mute); font-size: .78rem"),
                r(e("note-label"), "color: \(blue); \(label)"),
                r(e("note") + "[data-tone=technical] " + e("note-label"), "color: color-mix(in oklab, \(warning) 60%, \(ink))"),
                r(e("note-urgent"), "padding: 0 6px; border-radius: \(pill); background: color-mix(in oklab, \(danger) 14%, transparent); color: color-mix(in oklab, \(danger) 75%, \(ink)); font-weight: \(strong); font-size: .7rem; line-height: 1.5"),
                r(e("note-title"), "color: \(soft); font-size: .95rem; font-weight: 500; line-height: 1.3"),
                r(e("note") + "[data-unread] " + e("note-title"), "color: \(ink); font-weight: \(strong)"),
                r(e("note-text"), "overflow: hidden; display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; color: \(soft); font-size: .88rem; line-height: 1.35"),
                r(e("note-actions"), "display: flex; flex-wrap: wrap; gap: 6px; padding: 0 12px 10px 32px; margin-top: -4px"),
                r(e("note-action"), "display: inline-flex; align-items: center; min-height: 30px; padding: 4px 12px; border: 1px solid \(line); border-radius: \(pill); background: \(card); color: \(ink); font: 500 .82rem \(font); text-decoration: none; cursor: pointer; transition: background \(fast) \(ease), border-color \(fast) \(ease)"),
                r(e("note-action") + ":hover", "border-color: \(blue)"),
                r(e("note-action") + "[data-primary]", "border-color: transparent; background: \(t(.color(.action))); color: \(t(.color(.action_contrast)))"),
                r(e("note-action") + "[data-primary]:hover", "background: \(t(.color(.action_hover)))"),
            ],
            media: [
                // narrow: the card spans the bar, under it
                CSS.media(
                    "(max-width: \(narrow - 1)px)",
                    r(e("notes"), "position: static"),
                    r(e("notes-card"), "left: 0; right: 0; width: auto")
                ),
                CSS.media(
                    "(prefers-reduced-motion: reduce)",
                    r("\(e("notes"))[data-appear], \(e("bell"))[data-ring] svg, \(e("count"))[data-bump]", "animation: none"),
                    r("\(e("notes-card")), \(e("note-dot"))", "transition: none")
                ),
            ],
            keyframes: [
                CSS.keyframes("wc-card-nav-notes-in") {
                    CSS.from {
                        CSS.decl("opacity", "0")
                        CSS.decl("transform", "scale(.6)")
                    }
                    CSS.to {
                        CSS.decl("opacity", "1")
                        CSS.decl("transform", "none")
                    }
                },
                CSS.keyframes("wc-card-nav-pop") {
                    CSS.from { CSS.decl("transform", "scale(1)") }
                    CSS.pct(45) { CSS.decl("transform", "scale(1.3)") }
                    CSS.to { CSS.decl("transform", "scale(1)") }
                },
                CSS.keyframes("wc-card-nav-ring") {
                    CSS.from { CSS.decl("transform", "rotate(0)") }
                    CSS.pct(25) { CSS.decl("transform", "rotate(14deg)") }
                    CSS.pct(60) { CSS.decl("transform", "rotate(-10deg)") }
                    CSS.to { CSS.decl("transform", "rotate(0)") }
                },
            ]
        )
    }
}

// MARK: - Runtime

extension CardNavigation {
    /// `window.cardNavNotifications`: sources, read and resolved state, the
    /// bell; the inbox (`NotificationInbox`) reads the same store.
    static let notificationsScript = #"""
(() => {
  const roots = Array.from(document.querySelectorAll('[data-card-nav-notes]'));
  const first = roots[0];
  const conf = (name, fallback) => (first && first.getAttribute('data-' + name)) || fallback;
  const storageKey = conf('storage-key', 'card-nav-notifications-read');
  const locale = conf('locale', 'nl-NL');
  const limit = Math.max(1, parseInt(conf('limit', '6'), 10) || 6);
  const categories = (() => { try { return JSON.parse(conf('categories', '[]')) || []; } catch (_) { return []; } })();
  const categoryLabel = (key) => (categories.find((c) => c.key === key) || {}).label || '';
  const URGENCY = { high: 0, normal: 1, low: 2 };
  const sources = new Map();
  let lastUnread = -1;
  // items that come while the page loads (a feed, the page's own) just show;
  // the bell pops in only for what arrives later
  let settled = false;
  setTimeout(() => { settled = true; }, 1500);

  // read: { id: version } opened; seen: { "id@version": 1 } already shown
  // by a page (the bell rings only for what is new); resolved: { id:
  // version } handled here before the source says so
  const load = () => {
    try {
      const stored = JSON.parse(localStorage.getItem(storageKey) || '{}') || {};
      return { read: stored.read || {}, seen: stored.seen || {}, resolved: stored.resolved || {} };
    } catch (_) { return { read: {}, seen: {}, resolved: {} }; }
  };
  const state = load();
  const prune = (map) => {
    const keys = Object.keys(map);
    if (keys.length > 300) keys.slice(0, keys.length - 300).forEach((key) => { delete map[key]; });
  };
  const save = () => {
    prune(state.read);
    prune(state.seen);
    prune(state.resolved);
    try { localStorage.setItem(storageKey, JSON.stringify(state)); } catch (_) {}
  };
  const versionOf = (item) => String(item.version == null ? '' : item.version);
  const isRead = (item) => item.read === true || state.read[item.id] === versionOf(item);
  const isResolved = (item) => item.status === 'resolved' || state.resolved[item.id] === versionOf(item);
  const time = (item) => { const t = item.at ? Date.parse(item.at) : NaN; return isNaN(t) ? 0 : t; };

  const cleanAction = (a) => a && a.label ? {
    label: String(a.label), href: a.href ? String(a.href) : '', action: a.action ? String(a.action) : '', primary: a.primary === true,
  } : null;
  const cleanDetail = (d) => d && typeof d === 'object' ? {
    facts: Array.isArray(d.facts) ? d.facts.filter((f) => Array.isArray(f) && f.length === 2).map((f) => [String(f[0]), String(f[1])]) : [],
    body: d.body ? String(d.body) : '',
    code: d.code === true,
  } : null;
  const clean = (item, source) => {
    const tone = item.tone === 'technical' || item.tone === 'info' ? item.tone : 'attention';
    const category = item.category ? String(item.category) : tone === 'technical' ? 'techniek' : 'overig';
    return {
      id: String(item.id),
      version: item.version == null ? '' : String(item.version),
      title: String(item.title || ''),
      text: item.text ? String(item.text) : '',
      href: item.href ? String(item.href) : '',
      at: item.at || null,
      tone,
      category,
      label: item.label ? String(item.label) : categoryLabel(category),
      urgency: item.urgency === 'high' || item.urgency === 'low' ? item.urgency : 'normal',
      status: item.status === 'resolved' ? 'resolved' : 'open',
      read: item.read === true,
      actions: (Array.isArray(item.actions) ? item.actions : []).map(cleanAction).filter(Boolean),
      detail: cleanDetail(item.detail),
      source,
    };
  };
  const view = (item) => Object.assign({}, item, { unread: !isResolved(item) && !isRead(item), resolved: isResolved(item) });
  const order = (a, b) => (b.unread - a.unread) || (URGENCY[a.urgency] - URGENCY[b.urgency]) || (time(b) - time(a));

  /// every source's items, once each
  const all = () => {
    const items = [];
    const seen = new Set();
    sources.forEach((list) => list.forEach((item) => {
      if (seen.has(item.id)) return;
      seen.add(item.id);
      items.push(item);
    }));
    return items;
  };

  /// the bell's list: the open items, the technical ones folded into one
  const bellEntries = () => {
    const open = all().map(view).filter((item) => !item.resolved);
    const technical = open.filter((item) => item.tone === 'technical');
    const rest = open.filter((item) => item.tone !== 'technical');
    if (technical.length) {
      const latest = technical.slice().sort((a, b) => time(b) - time(a))[0];
      const n = technical.length;
      rest.push({
        id: 'technical',
        group: 'technical',
        members: technical,
        title: n + ' ' + (n === 1 ? conf('technical-one', 'technisch probleem opgetreden') : conf('technical-many', 'technische problemen opgetreden')),
        text: conf('technical-text', ''),
        label: categoryLabel('techniek') || 'Techniek',
        category: 'techniek',
        tone: 'technical',
        urgency: 'low',
        at: latest.at,
        href: '',
        actions: [],
        unread: technical.some((item) => item.unread),
        resolved: false,
      });
    }
    return rest.sort(order);
  };
  const membersOf = (entry) => entry.group ? entry.members : [entry];
  const find = (id) => {
    const key = String(id);
    if (key === 'technical') return bellEntries().find((entry) => entry.group) || null;
    const item = all().find((candidate) => candidate.id === key);
    return item ? view(item) : null;
  };
  const plain = (entry) => JSON.parse(JSON.stringify(entry));

  const announce = (name, detail) => document.dispatchEvent(new CustomEvent('card-nav:notifications-' + name, { detail }));
  const markRead = (items) => {
    const changed = items.filter((item) => !isRead(item));
    if (!changed.length) return;
    changed.forEach((item) => { state.read[item.id] = versionOf(item); });
    save();
    announce('read', { items: changed.map((item) => ({ id: item.id, version: versionOf(item), source: item.source })) });
  };

  const dateFormat = (() => {
    try {
      return {
        day: new Intl.DateTimeFormat(locale, { day: 'numeric', month: 'short' }),
        hour: new Intl.DateTimeFormat(locale, { hour: '2-digit', minute: '2-digit' }),
      };
    } catch (_) { return null; }
  })();
  const when = (item) => {
    const t = time(item);
    if (!t || !dateFormat) return '';
    const date = new Date(t);
    return date.toDateString() === new Date().toDateString() ? dateFormat.hour.format(date) : dateFormat.day.format(date);
  };

  const make = (tag, className, text) => {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text != null) node.textContent = text;
    return node;
  };

  /// runs an item's action: read, then the page's handler or the link
  const perform = (entry, act) => {
    markRead(membersOf(entry));
    if (act.action) announce('action', { item: plain(entry), action: act.action });
    render();
    return act.href || '';
  };
  const actionNode = (entry, act, className) => {
    const node = make(act.href ? 'a' : 'button', className, act.label);
    if (act.href) node.setAttribute('href', act.href); else node.setAttribute('type', 'button');
    if (act.primary) node.setAttribute('data-primary', '');
    if (act.action) node.setAttribute('data-action', act.action);
    node.addEventListener('click', () => { perform(entry, act); });
    return node;
  };

  const itemNode = (entry) => {
    const li = make('li', 'wc-card-nav__note-row');
    const node = make(entry.href ? 'a' : 'button', 'wc-card-nav__note');
    if (entry.href) node.setAttribute('href', entry.href); else node.setAttribute('type', 'button');
    node.setAttribute('data-note-id', entry.id);
    node.setAttribute('data-tone', entry.tone);
    node.setAttribute('data-category', entry.category);
    node.setAttribute('data-urgency', entry.urgency);
    if (entry.unread) node.setAttribute('data-unread', '');
    const dot = make('span', 'wc-card-nav__note-dot');
    dot.setAttribute('aria-hidden', 'true');
    const body = make('span', 'wc-card-nav__note-body');
    const stamp = when(entry);
    const urgent = entry.urgency === 'high';
    const meta = make('span', 'wc-card-nav__note-meta');
    if (entry.label) meta.appendChild(make('span', 'wc-card-nav__note-label', entry.label));
    if (urgent) meta.appendChild(make('span', 'wc-card-nav__note-urgent', conf('urgent', 'Dringend')));
    if (stamp) {
      const at = make('time', null, stamp);
      at.setAttribute('datetime', new Date(time(entry)).toISOString());
      meta.appendChild(at);
    }
    if (entry.label || urgent || stamp) body.appendChild(meta);
    body.appendChild(make('span', 'wc-card-nav__note-title', entry.title));
    if (entry.text) body.appendChild(make('span', 'wc-card-nav__note-text', entry.text));
    node.appendChild(dot);
    node.appendChild(body);
    node.addEventListener('click', () => {
      markRead(membersOf(entry));
      if (entry.group) {
        api.close();
        announce('group', { group: entry.group, items: plain(entry.members) });
      } else if (!entry.href) {
        announce('open', { item: plain(entry) });
      }
      render();
    });
    li.appendChild(node);
    if (entry.actions && entry.actions.length) {
      const bar = make('div', 'wc-card-nav__note-actions');
      entry.actions.slice(0, 2).forEach((act) => bar.appendChild(actionNode(entry, act, 'wc-card-nav__note-action')));
      li.appendChild(bar);
    }
    return li;
  };

  const render = () => {
    const entries = bellEntries();
    const unread = entries.filter((entry) => entry.unread).length;
    // something unread that no page has shown before: the bell rings
    const unseen = [];
    entries.forEach((entry) => membersOf(entry).forEach((item) => {
      const key = item.id + '@' + versionOf(item);
      if (item.unread && !state.seen[key]) unseen.push(key);
    }));
    const fresh = unseen.length > 0;
    if (fresh) {
      unseen.forEach((key) => { state.seen[key] = 1; });
      save();
    }
    const shown = entries.slice(0, limit);
    roots.forEach((root) => {
      if (settled && root.hasAttribute('data-empty') && entries.length) root.setAttribute('data-appear', '');
      root.toggleAttribute('data-empty', entries.length === 0);
      const list = root.querySelector('[data-card-nav-notes-list]');
      if (list) list.replaceChildren(...shown.map(itemNode));
      const more = root.querySelector('[data-card-nav-notes-more]');
      if (more) more.textContent = conf('all', 'Alle meldingen') + (entries.length > shown.length ? ' (' + entries.length + ')' : '');
      const count = root.querySelector('[data-card-nav-notes-count]');
      if (count) {
        count.textContent = unread > 99 ? '99+' : String(unread);
        count.toggleAttribute('hidden', unread === 0);
        if (unread !== lastUnread && lastUnread !== -1 && unread > 0) {
          count.removeAttribute('data-bump');
          void count.offsetWidth;
          count.setAttribute('data-bump', '');
        }
      }
      const readAll = root.querySelector('[data-card-nav="notes-read"]');
      if (readAll) readAll.toggleAttribute('hidden', unread === 0);
      const bell = root.querySelector('[data-card-nav="notes"]');
      if (bell) {
        const name = conf('title', 'Meldingen');
        bell.setAttribute('aria-label', unread ? name + ', ' + unread + ' ' + conf('unread', 'ongelezen') : name);
        if (fresh) {
          bell.removeAttribute('data-ring');
          void bell.offsetWidth;
          bell.setAttribute('data-ring', '');
        }
      }
    });
    if (unread !== lastUnread) announce('change', { unread, total: entries.length });
    lastUnread = unread;
    announce('update', { unread });
  };

  const cards = [];
  roots.forEach((root) => {
    const bell = root.querySelector('[data-card-nav="notes"]');
    const card = bell && document.getElementById(bell.getAttribute('aria-controls'));
    if (!bell || !card) return;
    const isOpen = () => bell.getAttribute('aria-expanded') === 'true';
    const close = (focus) => {
      if (!isOpen()) return;
      bell.setAttribute('aria-expanded', 'false');
      card.classList.remove('is-open');
      if (focus) bell.focus();
    };
    const open = () => {
      bell.setAttribute('aria-expanded', 'true');
      card.classList.add('is-open');
    };
    cards.push({ open, close });
    bell.addEventListener('click', () => { if (isOpen()) close(false); else open(); });
    bell.addEventListener('animationend', () => bell.removeAttribute('data-ring'));
    const count = root.querySelector('[data-card-nav-notes-count]');
    if (count) count.addEventListener('animationend', () => count.removeAttribute('data-bump'));
    const readAll = root.querySelector('[data-card-nav="notes-read"]');
    if (readAll) readAll.addEventListener('click', () => { api.readAll(); });
    document.addEventListener('click', (e) => {
      if (isOpen() && !card.contains(e.target) && !bell.contains(e.target)) close(false);
    }, true);
    document.addEventListener('keydown', (e) => { if (e.key === 'Escape') close(true); });
  });

  const api = {
    /// replaces a source's items
    set(source, items) {
      sources.set(String(source), (Array.isArray(items) ? items : []).filter((item) => item && item.id != null && item.title).map((item) => clean(item, String(source))));
      render();
    },
    clear(source) {
      sources.delete(String(source));
      render();
    },
    /// the bell's list (technical folded), or with `{ fold: false }` every
    /// item, resolved ones too: what the inbox shows
    items(options) {
      const list = options && options.fold === false ? all().map(view).sort(order) : bellEntries();
      return plain(list);
    },
    get(id) { const entry = find(id); return entry ? plain(entry) : null; },
    unread() { return bellEntries().filter((entry) => entry.unread).length; },
    read(id) {
      const entry = find(id);
      if (entry) { markRead(membersOf(entry)); render(); }
    },
    markUnread(id) {
      const entry = find(id);
      if (!entry) return;
      membersOf(entry).forEach((item) => { delete state.read[item.id]; });
      save();
      render();
    },
    readAll() {
      markRead(all().map(view).filter((item) => !item.resolved));
      render();
    },
    /// handled (or not) here; the source's own `status` still wins
    resolve(id, resolved) {
      const entry = find(id);
      if (!entry) return;
      const on = resolved !== false;
      membersOf(entry).forEach((item) => {
        if (on) state.resolved[item.id] = versionOf(item); else delete state.resolved[item.id];
      });
      save();
      announce('resolve', { items: membersOf(entry).map((item) => ({ id: item.id, version: versionOf(item), source: item.source, resolved: on })) });
      render();
    },
    /// runs an item's action by index; returns its link, if any
    perform(id, index) {
      const entry = find(id);
      const act = entry && entry.actions[index];
      return act ? perform(entry, act) : '';
    },
    categories() { return plain(categories); },
    categoryLabel,
    open() { cards.forEach((card) => card.open()); },
    close() { cards.forEach((card) => card.close(false)); },
  };
  window.cardNavNotifications = api;
  // a source that loaded first queued its items
  const queued = Array.isArray(window.cardNavNotificationsQueue) ? window.cardNavNotificationsQueue : [];
  window.cardNavNotificationsQueue = { push: (entry) => api.set(entry[0], entry[1]) };
  queued.forEach((entry) => api.set(entry[0], entry[1]));
  render();
  announce('ready', {});
})();
"""#
}
