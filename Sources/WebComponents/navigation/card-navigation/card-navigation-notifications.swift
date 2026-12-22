import CSS
import DSL
import HTML
import JS

extension CardNavigation {
    /// What needs the visitor's attention, at the right of the bar: a bell
    /// with the number of unread items in a circle, and a card that drops
    /// from it with the items, newest unread first. Toasts (feedback on what
    /// you just did) stay with `SiteNotifier`; these stay until read.
    ///
    /// A built page holds no items: sources fill them through
    /// `window.cardNavNotifications.set(source, items)`, each replacing its
    /// own (the server's feed, the page itself, the collected technical
    /// problems). An item is `{ id, version?, title, text?, href?, at?,
    /// tone?, label?, read? }`; `tone` is `attention` (default), `info` or
    /// `technical`. Technical items fold into one item that sends
    /// `card-nav:notifications-group` (`detail.group = "technical"`) when
    /// opened. Read state is per id and version (a new version is unread
    /// again), kept in localStorage under `storageKey`, and announced as
    /// `card-nav:notifications-read` (`detail.items`, `[{ id, version }]`)
    /// for the server to keep.
    ///
    /// Signed out and empty, the bell isn't shown; it appears with the
    /// first item. Signed in (`window.cardNavAccount`) it stays.
    public struct Notifications:
        Sendable,
        Hashable
    {
        public struct Copy:
            Sendable,
            Hashable
        {
            public var title: String
            /// After the number in the bell's name ("Meldingen, 3 ongelezen").
            public var unread: String
            public var markAllRead: String
            public var empty: String
            /// The technical group's title after its number, one and many.
            public var technicalOne: String
            public var technicalMany: String
            public var technicalText: String
            public var technicalLabel: String
            /// For dates (`Intl.DateTimeFormat`).
            public var locale: String

            public init(
                title: String,
                unread: String,
                markAllRead: String,
                empty: String,
                technicalOne: String,
                technicalMany: String,
                technicalText: String,
                technicalLabel: String,
                locale: String
            ) {
                self.title = title
                self.unread = unread
                self.markAllRead = markAllRead
                self.empty = empty
                self.technicalOne = technicalOne
                self.technicalMany = technicalMany
                self.technicalText = technicalText
                self.technicalLabel = technicalLabel
                self.locale = locale
            }

            public static let dutch = Copy(
                title: "Meldingen",
                unread: "ongelezen",
                markAllRead: "Alles gelezen",
                empty: "Niets dat je aandacht nodig heeft.",
                technicalOne: "technisch probleem opgetreden",
                technicalMany: "technische problemen opgetreden",
                technicalText: "Meld het aan ons ontwikkelteam, dan lossen we het op.",
                technicalLabel: "Techniek",
                locale: "nl-NL"
            )

            public static let english = Copy(
                title: "Notifications",
                unread: "unread",
                markAllRead: "Mark all read",
                empty: "Nothing needs your attention.",
                technicalOne: "technical problem occurred",
                technicalMany: "technical problems occurred",
                technicalText: "Tell our developers and we'll fix it.",
                technicalLabel: "Technical",
                locale: "en-GB"
            )
        }

        public var copy: Copy
        /// The localStorage key of the read state; one per host's audience
        /// (a client's and the team's lists never mix).
        public var storageKey: String

        public init(
            copy: Copy = .dutch,
            storageKey: String = "card-nav-notifications-read"
        ) {
            self.copy = copy
            self.storageKey = storageKey
        }
    }
}

// MARK: - Markup

extension CardNavigation {
    /// The bell and its card; `data-empty` until an item arrives.
    func notificationsControl(
        _ notifications: Notifications
    ) -> any HTMLNode {
        let e = Self.element
        let cardID = menuID + "-notifications"
        let copy = notifications.copy
        return HTML.div(
            [
                "class": e("notes"),
                "data-card-nav-notes": "",
                "data-card-nav-account": account?.state.rawValue ?? Account.State.signedOut.rawValue,
                "data-empty": "",
                "data-storage-key": notifications.storageKey,
                "data-locale": copy.locale,
                "data-title": copy.title,
                "data-unread": copy.unread,
                "data-technical-one": copy.technicalOne,
                "data-technical-many": copy.technicalMany,
                "data-technical-text": copy.technicalText,
                "data-technical-label": copy.technicalLabel,
            ]
        ) {
            HTML.button(["type": "button", "class": e("bell"), "data-card-nav": "notes", "aria-expanded": "false", "aria-controls": cardID, "aria-label": copy.title, "title": copy.title]) {
                HTML.raw(Self.bellIcon)
                HTML.span(["class": e("count"), "data-card-nav-notes-count": "", "aria-hidden": "true", "hidden": ""]) {}
            }
            HTML.div(["id": cardID, "class": e("notes-card"), "role": "region", "aria-label": copy.title]) {
                HTML.div(["class": e("notes-head")]) {
                    HTML.p(["class": e("notes-title")]) { HTML.text(copy.title) }
                    HTML.button(["type": "button", "class": e("notes-all"), "data-card-nav": "notes-read", "hidden": ""]) { HTML.text(copy.markAllRead) }
                }
                HTML.ul(["class": e("notes-list"), "role": "list", "data-card-nav-notes-list": ""]) {}
                HTML.p(["class": e("notes-empty"), "data-card-nav-notes-empty": ""]) { HTML.text(copy.empty) }
            }
        }
    }

    static let bellIcon = #"<svg width="20" height="20" viewBox="0 0 24 24" aria-hidden="true"><path d="M6 16.5V11a6 6 0 0 1 12 0v5.5l1.5 2H4.5z" fill="none" stroke="currentColor" stroke-width="2" stroke-linejoin="round"/><path d="M10 21h4" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"/></svg>"#
}

// MARK: - Styles

extension CardNavigation {
    /// The bell, its counter and the card; read only when `notifications`
    /// is set.
    func notificationsCSS() -> CSSStyleSheet {
        func t(_ key: CSSTheme.Key) -> String { CSSTheme.value(key).description }
        func e(_ name: String) -> String { "." + Self.element(name) }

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
        let b = breakpoints

        return CSSStyleSheet(
            rules: [
                r(e("notes"), "position: relative; display: flex; align-items: center; animation: wc-card-nav-notes-in \(slow) \(ease)"),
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
                r(e("notes-card"), "position: absolute; top: calc(100% + 10px); right: 0; z-index: 30; width: min(24rem, calc(100vw - 24px)); max-height: min(70vh, 32rem); display: flex; flex-direction: column; padding: 8px; border-radius: \(rCard); background: \(card); box-shadow: \(t(.shadow(.medium))), \(t(.shadow(.high))); visibility: hidden; opacity: 0; transform: translateY(-6px) scale(.97); transform-origin: top right; transition: opacity \(fast) ease, transform \(normal) \(ease), visibility 0s linear \(normal)"),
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

                // an item: the unread dot, its kind and time, title, a line
                r(e("note"), "display: grid; grid-template-columns: 10px minmax(0, 1fr); gap: 10px; width: 100%; padding: 10px 12px; border: 0; border-radius: \(rInner); background: transparent; color: \(ink); font: inherit; text-align: left; text-decoration: none; cursor: pointer; transition: background \(fast) \(ease)"),
                r(e("note") + ":hover", "background: \(ground)"),
                r(e("note-dot"), "width: 8px; height: 8px; margin-top: 7px; border-radius: 50%; background: \(blue); opacity: 0; transform: scale(.4); transition: opacity \(normal) ease, transform \(normal) \(ease)"),
                r(e("note") + "[data-unread] " + e("note-dot"), "opacity: 1; transform: none"),
                r(e("note") + "[data-tone=technical] " + e("note-dot"), "background: \(warning)"),
                r(e("note-body"), "display: grid; gap: 2px; min-width: 0"),
                r(e("note-meta"), "display: flex; gap: 8px; align-items: baseline; color: \(mute); font-size: .78rem"),
                r(e("note-label"), "color: \(blue); \(label)"),
                r(e("note") + "[data-tone=technical] " + e("note-label"), "color: color-mix(in oklab, \(warning) 60%, \(ink))"),
                r(e("note-title"), "color: \(soft); font-size: .95rem; font-weight: 500; line-height: 1.3"),
                r(e("note") + "[data-unread] " + e("note-title"), "color: \(ink); font-weight: \(strong)"),
                r(e("note-text"), "overflow: hidden; display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; color: \(soft); font-size: .88rem; line-height: 1.35"),
            ],
            media: [
                // narrow: the card spans the bar, under it
                CSS.media(
                    "(max-width: \(b.bar - 1)px)",
                    r(e("notes"), "position: static"),
                    r(e("notes-card"), "left: 0; right: 0; width: auto")
                ),
                CSS.media(
                    "(prefers-reduced-motion: reduce)",
                    r("\(e("notes")), \(e("bell"))[data-ring] svg, \(e("count"))[data-bump]", "animation: none"),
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
    /// `window.cardNavNotifications`: sources, read state, rendering, the
    /// bell's card.
    static let notificationsScript = #"""
(() => {
  const roots = Array.from(document.querySelectorAll('[data-card-nav-notes]'));
  const first = roots[0];
  const conf = (name, fallback) => (first && first.getAttribute('data-' + name)) || fallback;
  const storageKey = conf('storage-key', 'card-nav-notifications-read');
  const locale = conf('locale', 'nl-NL');
  const sources = new Map();
  let lastUnread = -1;

  // { read: { id: version }, seen: { "id@version": 1 } }: read is what the
  // visitor opened; seen is what a page already showed, so the bell rings
  // only for what is new, not each time a feed arrives after the paint
  const load = () => {
    try {
      const stored = JSON.parse(localStorage.getItem(storageKey) || '{}') || {};
      return { read: stored.read || {}, seen: stored.seen || {} };
    } catch (_) { return { read: {}, seen: {} }; }
  };
  const state = load();
  const readState = state.read;
  const prune = (map) => {
    const keys = Object.keys(map);
    if (keys.length > 300) keys.slice(0, keys.length - 300).forEach((key) => { delete map[key]; });
  };
  const saveRead = () => {
    prune(state.read);
    prune(state.seen);
    try { localStorage.setItem(storageKey, JSON.stringify(state)); } catch (_) {}
  };
  const versionOf = (item) => String(item.version == null ? '' : item.version);
  const isRead = (item) => item.read === true || readState[item.id] === versionOf(item);
  const time = (item) => { const t = item.at ? Date.parse(item.at) : NaN; return isNaN(t) ? 0 : t; };

  const clean = (item, source) => ({
    id: String(item.id),
    version: item.version == null ? '' : String(item.version),
    title: String(item.title || ''),
    text: item.text ? String(item.text) : '',
    href: item.href ? String(item.href) : '',
    at: item.at || null,
    tone: item.tone === 'technical' || item.tone === 'info' ? item.tone : 'attention',
    label: item.label ? String(item.label) : '',
    read: item.read === true,
    source,
  });

  /// every source's items, the technical ones folded into one
  const merged = () => {
    const all = [];
    const seen = new Set();
    sources.forEach((items) => items.forEach((item) => {
      if (seen.has(item.id)) return;
      seen.add(item.id);
      all.push(item);
    }));
    const technical = all.filter((item) => item.tone === 'technical');
    const rest = all.filter((item) => item.tone !== 'technical').map((item) => Object.assign({}, item, { unread: !isRead(item) }));
    if (technical.length) {
      const latest = technical.slice().sort((a, b) => time(b) - time(a))[0];
      const n = technical.length;
      rest.push({
        id: 'technical',
        group: 'technical',
        members: technical,
        title: n + ' ' + (n === 1 ? conf('technical-one', 'technisch probleem opgetreden') : conf('technical-many', 'technische problemen opgetreden')),
        text: conf('technical-text', ''),
        label: conf('technical-label', 'Techniek'),
        tone: 'technical',
        at: latest.at,
        href: '',
        unread: technical.some((item) => !isRead(item)),
      });
    }
    return rest.sort((a, b) => (b.unread - a.unread) || (time(b) - time(a)));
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

  const markRead = (items) => {
    const changed = items.filter((item) => !isRead(item));
    if (!changed.length) return;
    changed.forEach((item) => { readState[item.id] = versionOf(item); });
    saveRead();
    document.dispatchEvent(new CustomEvent('card-nav:notifications-read', {
      detail: { items: changed.map((item) => ({ id: item.id, version: versionOf(item), source: item.source })) },
    }));
  };
  const membersOf = (entry) => entry.group ? entry.members : [entry];

  const itemNode = (entry) => {
    const li = document.createElement('li');
    const node = document.createElement(entry.href ? 'a' : 'button');
    node.className = 'wc-card-nav__note';
    if (entry.href) node.setAttribute('href', entry.href); else node.setAttribute('type', 'button');
    node.setAttribute('data-note-id', entry.id);
    node.setAttribute('data-tone', entry.tone);
    if (entry.unread) node.setAttribute('data-unread', '');
    const dot = document.createElement('span');
    dot.className = 'wc-card-nav__note-dot';
    dot.setAttribute('aria-hidden', 'true');
    const body = document.createElement('span');
    body.className = 'wc-card-nav__note-body';
    const stamp = when(entry);
    if (entry.label || stamp) {
      const meta = document.createElement('span');
      meta.className = 'wc-card-nav__note-meta';
      if (entry.label) {
        const label = document.createElement('span');
        label.className = 'wc-card-nav__note-label';
        label.textContent = entry.label;
        meta.appendChild(label);
      }
      if (stamp) {
        const at = document.createElement('time');
        at.setAttribute('datetime', new Date(time(entry)).toISOString());
        at.textContent = stamp;
        meta.appendChild(at);
      }
      body.appendChild(meta);
    }
    const title = document.createElement('span');
    title.className = 'wc-card-nav__note-title';
    title.textContent = entry.title;
    body.appendChild(title);
    if (entry.text) {
      const text = document.createElement('span');
      text.className = 'wc-card-nav__note-text';
      text.textContent = entry.text;
      body.appendChild(text);
    }
    node.appendChild(dot);
    node.appendChild(body);
    node.addEventListener('click', () => {
      markRead(membersOf(entry));
      if (entry.group) {
        api.close();
        document.dispatchEvent(new CustomEvent('card-nav:notifications-group', { detail: { group: entry.group, items: entry.members.slice() } }));
      } else if (!entry.href) {
        document.dispatchEvent(new CustomEvent('card-nav:notifications-open', { detail: { item: entry } }));
      }
      render();
    });
    li.appendChild(node);
    return li;
  };

  const render = () => {
    const entries = merged();
    const unread = entries.filter((entry) => entry.unread).length;
    // something unread that no page has shown before: the bell rings
    const unseen = [];
    entries.forEach((entry) => membersOf(entry).forEach((item) => {
      const key = item.id + '@' + versionOf(item);
      if (!isRead(item) && !state.seen[key]) unseen.push(key);
    }));
    const fresh = unseen.length > 0;
    if (fresh) {
      unseen.forEach((key) => { state.seen[key] = 1; });
      saveRead();
    }
    roots.forEach((root) => {
      root.toggleAttribute('data-empty', entries.length === 0);
      const list = root.querySelector('[data-card-nav-notes-list]');
      if (list) list.replaceChildren(...entries.map(itemNode));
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
      const all = root.querySelector('[data-card-nav="notes-read"]');
      if (all) all.toggleAttribute('hidden', unread === 0);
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
    if (unread !== lastUnread) {
      document.dispatchEvent(new CustomEvent('card-nav:notifications-change', { detail: { unread, total: entries.length } }));
    }
    lastUnread = unread;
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
    cards.push({ open, close, isOpen });
    bell.addEventListener('click', () => { if (isOpen()) close(false); else open(); });
    bell.addEventListener('animationend', () => bell.removeAttribute('data-ring'));
    const count = root.querySelector('[data-card-nav-notes-count]');
    if (count) count.addEventListener('animationend', () => count.removeAttribute('data-bump'));
    const all = root.querySelector('[data-card-nav="notes-read"]');
    if (all) all.addEventListener('click', () => { api.readAll(); });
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
    /// the list as shown, with `unread`
    items() { return merged().map((entry) => Object.assign({}, entry)); },
    unread() { return merged().filter((entry) => entry.unread).length; },
    read(id) {
      const entry = merged().find((candidate) => candidate.id === String(id));
      if (entry) { markRead(membersOf(entry)); render(); }
    },
    readAll() {
      markRead(merged().flatMap(membersOf));
      render();
    },
    open() { cards.forEach((card) => card.open()); },
    close() { cards.forEach((card) => card.close(false)); },
  };
  window.cardNavNotifications = api;
  // a source that loaded first queued its items
  const queued = Array.isArray(window.cardNavNotificationsQueue) ? window.cardNavNotificationsQueue : [];
  window.cardNavNotificationsQueue = { push: (entry) => api.set(entry[0], entry[1]) };
  queued.forEach((entry) => api.set(entry[0], entry[1]));
  render();
})();
"""#
}
