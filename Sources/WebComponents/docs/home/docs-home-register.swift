import Constructors
import CSS
import HTML
import JS

public extension DocsHome {
    /// A list to look things up in: rows under headings, with a search
    /// field, filters and an order where the list needs them. A choice stays
    /// in the address (`?topic=pressure`), so a filtered list can be linked
    /// to. Without its script it is the whole list, in the order given.
    struct Register: DocsHomeBlock {
        static let block = "wc-docs-register"

        /// One thing to filter by. Few options stand side by side as
        /// buttons; more go in a menu.
        public struct Facet: Sendable {
            public struct Option: Sendable, Hashable {
                public let value: String
                public let label: String

                public init(
                    _ value: String,
                    _ label: String
                ) {
                    self.value = value
                    self.label = label
                }
            }

            public let id: String
            public let label: String
            public let options: [Option]

            public init(
                _ id: String,
                _ label: String,
                _ options: [Option]
            ) {
                self.id = id
                self.label = label
                self.options = options
            }
        }

        /// An order to choose: by the items' `keys`, `descending` for the
        /// newest or the most first.
        public struct Order: Sendable {
            public let id: String
            public let label: String
            public let descending: Bool

            public init(
                _ id: String,
                _ label: String,
                descending: Bool = false
            ) {
                self.id = id
                self.label = label
                self.descending = descending
            }
        }

        public struct Item: Sendable {
            public let content: HTMLFragment
            /// By facet id, the values it carries.
            public let values: [String: [String]]
            /// By order id, what it is ordered by; an item without one goes last.
            public let keys: [String: String]
            /// What the search reads.
            public let text: String

            public init(
                values: [String: [String]] = [:],
                keys: [String: String] = [:],
                text: String,
                _ content: HTMLFragment
            ) {
                self.values = values
                self.keys = keys
                self.text = text
                self.content = content
            }
        }

        public struct Group: Sendable {
            public let title: String?
            public let note: String?
            public let items: [Item]

            public init(
                _ title: String? = nil,
                note: String? = nil,
                items: [Item]
            ) {
                self.title = title
                self.note = note
                self.items = items
            }
        }

        public struct Copy: Sendable {
            /// Nil leaves the search field out.
            public var search: String?
            public var all: String
            public var order: String
            /// `{n}` of `{total}`.
            public var shown: String
            public var nothing: String

            public init(
                search: String?,
                all: String,
                order: String,
                shown: String,
                nothing: String
            ) {
                self.search = search
                self.all = all
                self.order = order
                self.shown = shown
                self.nothing = nothing
            }
        }

        /// More options than this go in a menu.
        static let buttons = 4

        /// Names the list for assistive technology.
        public let label: String
        public let groups: [Group]
        public let facets: [Facet]
        /// The first is the order the items are given in.
        public let orders: [Order]
        public let copy: Copy

        public init(
            _ label: String,
            groups: [Group],
            facets: [Facet] = [],
            orders: [Order] = [],
            copy: Copy
        ) {
            self.label = label
            self.groups = groups.filter { !$0.items.isEmpty }
            // one option is no choice
            self.facets = facets.filter { $0.options.count > 1 }
            self.orders = orders.count > 1 ? orders : []
            self.copy = copy
        }

        public var isEmpty: Bool { groups.isEmpty }

        private var total: Int { groups.reduce(0) { $0 + $1.items.count } }

        public var element: any HTMLNode {
            let b = Self.block
            return HTML.section(["class": b, "aria-label": label, "data-register": ""]) {
                if copy.search != nil || !facets.isEmpty || !orders.isEmpty {
                    controls
                }
                for group in groups {
                    HTML.section(["class": "\(b)__group", "data-register-group": ""]) {
                        if let title = group.title {
                            HTML.h2(["class": "\(b)__heading"]) { HTML.text(title) }
                        }
                        if let note = group.note {
                            HTML.p(["class": "\(b)__note"]) { HTML.text(note) }
                        }
                        HTML.ul(["class": "\(b)__items"]) {
                            for item in group.items {
                                HTML.li(attributes(item)) { item.content }
                            }
                        }
                    }
                }
                HTML.p(HTML.attrs(["class": "\(b)__nothing", "data-register-nothing": ""], .bool("hidden", true))) { HTML.text(copy.nothing) }
            }
        }

        /// Hidden until the script runs: they do nothing without it.
        private var controls: any HTMLNode {
            let b = Self.block
            return HTML.div(HTML.attrs(["class": "\(b)__controls", "data-register-controls": ""], .bool("hidden", true))) {
                if let search = copy.search {
                    HTML.input(["class": "\(b)__search", "type": "search", "placeholder": search, "aria-label": search, "data-register-search": ""])
                }
                for facet in facets {
                    if facet.options.count > Self.buttons {
                        menu(facet.label, ["data-register-facet": facet.id], [.init("", copy.all)] + facet.options)
                    } else {
                        HTML.div(["class": "\(b)__choice", "role": "group", "aria-label": facet.label, "data-register-facet": facet.id]) {
                            HTML.span(["class": "\(b)__label", "aria-hidden": "true"]) { HTML.text(facet.label) }
                            for option in [Facet.Option("", copy.all)] + facet.options {
                                HTML.button(["type": "button", "value": option.value, "aria-pressed": option.value.isEmpty ? "true" : "false"]) { HTML.text(option.label) }
                            }
                        }
                    }
                }
                if !orders.isEmpty {
                    menu(copy.order, ["data-register-order": ""], orders.map { .init($0.descending ? "-\($0.id)" : $0.id, $0.label) })
                }
                HTML.p(["class": "\(b)__shown", "aria-live": "polite", "data-register-shown": copy.shown]) {
                    HTML.text(copy.shown.replacing("{n}", with: "\(total)").replacing("{total}", with: "\(total)"))
                }
            }
        }

        private func menu(
            _ label: String,
            _ attributes: HTMLAttribute,
            _ options: [Facet.Option]
        ) -> any HTMLNode {
            HTML.label(["class": "\(Self.block)__menu"]) {
                HTML.span(["class": "\(Self.block)__label"]) { HTML.text(label) }
                HTML.select(attributes) {
                    for option in options {
                        HTML.option(["value": option.value]) { HTML.text(option.label) }
                    }
                }
            }
        }

        private func attributes(
            _ item: Item
        ) -> HTMLAttribute {
            var attributes: HTMLAttribute = ["class": "\(Self.block)__item", "data-register-item": item.text]
            for facet in facets {
                attributes.merge(["data-facet-\(facet.id)": (item.values[facet.id] ?? []).joined(separator: " ")])
            }
            // one key may be ordered both ways
            for id in Set(orders.map(\.id)).sorted() {
                attributes.merge(["data-key-\(id)": item.keys[id] ?? ""])
            }
            return attributes
        }

        public static func stylesheet() -> CSSStyleSheet {
            let b = "." + block
            let control = "min-height: 38px; border: 1px solid \(Ink.line); background: \(Ink.raised); color: \(Ink.text); font: inherit; font-size: \(Ink.small)"
            return CSSStyleSheet(
                rules: [
                    themedRule(b, "display: grid; grid-template-columns: minmax(0, 1fr); gap: 28px; min-width: 0"),
                    themedRule("\(b)__controls", "display: flex; flex-wrap: wrap; align-items: end; gap: 12px 18px"),
                    themedRule("\(b)__controls[hidden], \(b) [hidden]", "display: none"),
                    themedRule("\(b)__search", "\(control); flex: 1 1 16rem; min-width: 0; padding: 8px 14px; border-radius: 999px"),
                    themedRule("\(b)__menu", "display: grid; gap: 4px; min-width: 0"),
                    themedRule("\(b)__menu select", "\(control); max-width: min(100%, 18rem); padding: 6px 10px; border-radius: var(--wc-radius-m, 10px)"),
                    themedRule("\(b)__label", "color: \(Ink.soft); font-size: \(Ink.tiny)"),
                    themedRule("\(b)__choice", "display: flex; flex-wrap: wrap; gap: 6px"),
                    themedRule("\(b)__choice \(b)__label", "flex-basis: 100%; margin-bottom: -2px"),
                    themedRule("\(b)__choice button", "\(control); padding: 6px 13px; border-radius: 999px; cursor: pointer"),
                    themedRule("\(b)__choice button:hover", "border-color: \(Ink.accent)"),
                    themedRule("\(b)__choice button[aria-pressed=true]", "border-color: \(Ink.accent); background: color-mix(in oklab, \(Ink.accent) 16%, transparent); font-weight: \(Ink.strong)"),
                    themedRule("\(b)__search:focus-visible, \(b)__menu select:focus-visible, \(b)__choice button:focus-visible, \(b) a:focus-visible, \(b) summary:focus-visible", Ink.focus),
                    themedRule("\(b)__shown", "flex-basis: 100%; margin: 0; color: \(Ink.soft); font-size: \(Ink.small); font-variant-numeric: tabular-nums"),
                    themedRule("\(b)__group", "display: grid; grid-template-columns: minmax(0, 1fr); gap: 4px; min-width: 0"),
                    themedRule("\(b)__heading", "margin: 0; font-size: var(--wc-size-xl, 1.5rem)"),
                    themedRule("\(b)__note, \(b)__nothing", "margin: 0; color: \(Ink.soft); font-size: \(Ink.small)"),
                    themedRule("\(b)__items", "list-style: none; margin: 8px 0 0; padding: 0; border-top: 1px solid \(Ink.line)"),
                    themedRule("\(b)__item", "margin: 0; padding: 14px 0; border-bottom: 1px solid \(Ink.line)"),
                    // a row's parts, for whoever fills it
                    themedRule("\(b)__title", "color: \(Ink.text); font-weight: \(Ink.strong); text-decoration: none; overflow-wrap: anywhere"),
                    themedRule("a\(b)__title:hover", "text-decoration: underline; text-underline-offset: .18em"),
                    themedRule("\(b)__title--large", "font-size: var(--wc-size-l, 1.15rem); line-height: 1.3"),
                    themedRule("\(b)__lead", "margin: 4px 0 0; max-width: var(--wc-measure, 44rem); color: \(Ink.soft)"),
                    themedRule("\(b)__facts", "display: flex; flex-wrap: wrap; gap: 2px 14px; margin: 4px 0 0; color: \(Ink.soft); font-size: \(Ink.small)"),
                    themedRule("\(b)__sides", "display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 21rem), 1fr)); gap: 12px 28px; margin: 12px 0 0"),
                    themedRule("\(b)__side", "min-width: 0; padding-top: 8px; border-top: 2px solid \(Ink.line); font-size: \(Ink.small)"),
                    themedRule("\(b)__side--supports", "border-top-color: \(Ink.accent)"),
                    themedRule("\(b)__side--contradicts", "border-top-color: var(--wc-color-warning, \(Ink.accent))"),
                    // what limits it, under both sides
                    themedRule("\(b)__side--qualifies", "grid-column: 1 / -1; border-top-width: 1px"),
                    themedRule("\(b)__side strong", "font-weight: \(Ink.strong)"),
                    themedRule("\(b)__side ul", "list-style: none; margin: 4px 0 0; padding: 0"),
                    themedRule("\(b)__side li", "margin: 5px 0; line-height: 1.4"),
                    themedRule("\(b)__side a, \(b)__cited a", "color: var(--wc-color-link, \(Ink.text)); text-decoration-thickness: 1px; text-underline-offset: .18em"),
                    themedRule("\(b)__cited", "margin: 6px 0 0; color: \(Ink.soft); font-size: \(Ink.small)"),
                    themedRule("\(b)__cited summary", "cursor: pointer; width: fit-content"),
                    themedRule("\(b)__cited ul", "list-style: none; margin: 4px 0 0; padding: 0 0 0 1rem"),
                    themedRule("\(b)__cited li", "margin: 4px 0"),
                ]
            )
        }

        public static func scripts() -> [JSScript] {
            [JSSource(source).as_inline_script()]
        }

        static let source = #"""
(() => {
  const fold = (text) => text.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '');
  document.querySelectorAll('[data-register]').forEach((root) => {
    if (root.__wcRegister) return;
    root.__wcRegister = true;
    const controls = root.querySelector('[data-register-controls]');
    if (!controls) return;
    const groups = [...root.querySelectorAll('[data-register-group]')];
    const items = [...root.querySelectorAll('[data-register-item]')].map((el) => ({ el, list: el.parentElement, text: fold(el.dataset.registerItem) }));
    const search = controls.querySelector('[data-register-search]');
    const order = controls.querySelector('[data-register-order]');
    const shown = controls.querySelector('[data-register-shown]');
    const nothing = root.querySelector('[data-register-nothing]');
    const facets = [...controls.querySelectorAll('[data-register-facet]')].map((el) => {
      const buttons = [...el.querySelectorAll('button')];
      const facet = { id: el.dataset.registerFacet, el, buttons, value: '' };
      facet.has = (value) => (buttons.length ? buttons : [...el.options]).some((o) => o.value === value);
      facet.set = (value) => {
        facet.value = value;
        if (buttons.length) buttons.forEach((b) => b.setAttribute('aria-pressed', String(b.value === value)));
        else el.value = value;
      };
      return facet;
    });
    const first = order ? order.value : '';
    const apply = () => {
      const words = search ? fold(search.value).split(/\s+/).filter(Boolean) : [];
      let n = 0;
      items.forEach((item) => {
        const on = words.every((w) => item.text.includes(w))
          && facets.every((f) => !f.value || (item.el.getAttribute('data-facet-' + f.id) || '').split(' ').includes(f.value));
        item.el.hidden = !on;
        if (on) n += 1;
      });
      groups.forEach((g) => { g.hidden = [...g.querySelectorAll('[data-register-item]')].every((el) => el.hidden); });
      if (nothing) nothing.hidden = n > 0;
      if (shown) shown.textContent = shown.dataset.registerShown.replace('{n}', n).replace('{total}', items.length);
    };
    const arrange = () => {
      if (!order) return;
      const down = order.value.startsWith('-');
      const key = 'data-key-' + order.value.replace(/^-/, '');
      const sorted = order.value === first ? items : [...items].sort((a, b) => {
        const [x, y] = [a.el.getAttribute(key) || '', b.el.getAttribute(key) || ''];
        if (!x || !y) return x === y ? 0 : x ? -1 : 1;
        return x.localeCompare(y, undefined, { numeric: true }) * (down ? -1 : 1);
      });
      sorted.forEach((item) => item.list.appendChild(item.el));
    };
    const keep = () => {
      const url = new URL(location.href);
      const put = (name, value) => { if (value) url.searchParams.set(name, value); else url.searchParams.delete(name); };
      if (search) put('q', search.value.trim());
      facets.forEach((f) => put(f.id, f.value));
      if (order) put('order', order.value === first ? '' : order.value);
      history.replaceState(history.state, '', url);
    };
    const asked = new URL(location.href).searchParams;
    if (search && asked.get('q')) search.value = asked.get('q');
    facets.forEach((f) => {
      const value = asked.get(f.id);
      if (value && f.has(value)) f.set(value);
      f.buttons.forEach((b) => b.addEventListener('click', () => { f.set(b.value); apply(); keep(); }));
      if (!f.buttons.length) f.el.addEventListener('change', () => { f.set(f.el.value); apply(); keep(); });
    });
    if (order) {
      const value = asked.get('order');
      if (value && [...order.options].some((o) => o.value === value)) order.value = value;
      order.addEventListener('change', () => { arrange(); keep(); });
    }
    if (search) search.addEventListener('input', () => { apply(); keep(); });
    controls.hidden = false;
    arrange();
    apply();
  });
})();
"""#
    }
}
