import Constructors
import CSS
import HTML
import JS

public extension DocsHome {
    /// A register whose rows wait for a person's judgement: each can be
    /// marked, with a remark, and the marks are copied out as lines
    /// (`entry-id: stands`) for whoever edits the site. They are kept in the
    /// reader's browser until then; the page itself changes nothing.
    ///
    /// A row takes part by carrying `controls(for:copy:)`.
    struct Assess: DocsHomeBlock {
        static let block = "wc-docs-assess"

        public struct Copy: Sendable {
            public var stands: String
            public var fails: String
            public var remark: String
            /// `{n}` marked.
            public var marked: String
            public var copy: String
            public var copied: String
            public var clear: String
            /// Says where the marks are kept and what to do with them.
            public var about: String

            public init(
                stands: String,
                fails: String,
                remark: String,
                marked: String,
                copy: String,
                copied: String,
                clear: String,
                about: String
            ) {
                self.stands = stands
                self.fails = fails
                self.remark = remark
                self.marked = marked
                self.copy = copy
                self.copied = copied
                self.clear = clear
                self.about = about
            }
        }

        public let register: Register
        /// Keeps this sheet's marks apart from another's in the browser.
        public let key: String
        public let copy: Copy

        public init(
            _ register: Register,
            key: String,
            copy: Copy
        ) {
            self.register = register
            self.key = key
            self.copy = copy
        }

        public var isEmpty: Bool { register.isEmpty }
        public var inner: [any DocsHomeBlock] { [register] }

        public var element: any HTMLNode {
            let b = Self.block
            return HTML.div(["class": b, "data-assess": key]) {
                HTML.p(["class": "\(b)__about"]) { HTML.text(copy.about) }
                register.element
                HTML.div(HTML.attrs(["class": "\(b)__bar", "data-assess-bar": ""], .bool("hidden", true))) {
                    HTML.span(["aria-live": "polite", "data-assess-count": copy.marked]) {}
                    HTML.button(["type": "button", "class": "\(b)__copy", "data-assess-copy": copy.copied]) { HTML.text(copy.copy) }
                    HTML.button(["type": "button", "data-assess-clear": ""]) { HTML.text(copy.clear) }
                    // where the browser refuses the clipboard, the lines to copy by hand
                    HTML.textarea(HTML.attrs(["class": "\(b)__lines", "readonly": "", "rows": "6", "aria-label": copy.copy, "data-assess-lines": ""], .bool("hidden", true))) {}
                }
            }
        }

        /// The marks of one row; hidden until the script runs.
        public static func controls(
            for id: String,
            _ copy: Copy
        ) -> any HTMLNode {
            HTML.div(HTML.attrs(["class": "\(block)__controls", "data-assess-entry": id], .bool("hidden", true))) {
                HTML.button(["type": "button", "value": "stands", "aria-pressed": "false"]) { HTML.text(copy.stands) }
                HTML.button(["type": "button", "value": "does not stand", "aria-pressed": "false"]) { HTML.text(copy.fails) }
                HTML.input(["type": "text", "placeholder": copy.remark, "aria-label": copy.remark])
            }
        }

        public static func stylesheet() -> CSSStyleSheet {
            let b = "." + block
            let control = "min-height: 36px; padding: 5px 13px; border: 1px solid \(Ink.line); border-radius: 999px; background: \(Ink.raised); color: \(Ink.text); font: inherit; font-size: \(Ink.small)"
            return CSSStyleSheet(
                rules: [
                    themedRule(b, "display: grid; grid-template-columns: minmax(0, 1fr); gap: 20px; min-width: 0"),
                    themedRule("\(b) [hidden]", "display: none"),
                    themedRule("\(b)__about", "margin: 0; max-width: var(--wc-measure, 44rem); color: \(Ink.soft)"),
                    themedRule("\(b)__text", "max-width: var(--wc-measure, 44rem)"),
                    themedRule("\(b)__text p", "margin: 8px 0 0; line-height: 1.55"),
                    themedRule("\(b)__text summary", "margin-top: 8px; width: fit-content; cursor: pointer; color: \(Ink.soft); font-size: \(Ink.small)"),
                    themedRule("\(b)__controls", "display: flex; flex-wrap: wrap; gap: 8px; margin-top: 12px"),
                    themedRule("\(b)__controls input", "\(control); flex: 1 1 14rem; min-width: 0; max-width: 28rem"),
                    themedRule("\(b)__controls button, \(b)__bar button", "\(control); cursor: pointer"),
                    themedRule("\(b)__controls button:hover, \(b)__bar button:hover", "border-color: \(Ink.accent)"),
                    themedRule("\(b)__controls button[aria-pressed=true]", "border-color: \(Ink.accent); background: color-mix(in oklab, \(Ink.accent) 16%, transparent); font-weight: \(Ink.strong)"),
                    themedRule("\(b)__bar", "position: sticky; bottom: 12px; z-index: 2; display: flex; flex-wrap: wrap; align-items: center; gap: 10px; padding: 10px 16px; border: 1px solid \(Ink.line); border-radius: var(--wc-radius-m, 12px); background: \(Ink.raised); color: \(Ink.text); font-size: \(Ink.small)"),
                    themedRule("\(b)__bar span", "margin-inline-end: auto; font-variant-numeric: tabular-nums"),
                    themedRule("\(b)__lines", "flex-basis: 100%; box-sizing: border-box; width: 100%; font: inherit; font-size: \(Ink.small); color: \(Ink.text); background: transparent; border: 1px solid \(Ink.line)"),
                    themedRule("\(b)__controls :focus-visible, \(b)__bar :focus-visible, \(b)__text summary:focus-visible", Ink.focus),
                ]
            )
        }

        public static func scripts() -> [JSScript] {
            [JSSource(source).as_inline_script()]
        }

        static let source = #"""
(() => {
  document.querySelectorAll('[data-assess]').forEach((root) => {
    if (root.__wcAssess) return;
    root.__wcAssess = true;
    const key = 'wc-assess:' + root.dataset.assess;
    const bar = root.querySelector('[data-assess-bar]');
    const count = bar.querySelector('[data-assess-count]');
    const copy = bar.querySelector('[data-assess-copy]');
    const lines = bar.querySelector('[data-assess-lines]');
    const label = copy.textContent;
    const rows = [...root.querySelectorAll('[data-assess-entry]')].map((el) => ({
      el, id: el.dataset.assessEntry, buttons: [...el.querySelectorAll('button')], note: el.querySelector('input'),
    }));
    let marks = {};
    try { marks = JSON.parse(localStorage.getItem(key)) || {}; } catch { marks = {}; }
    // an entry that is gone has been dealt with
    const known = new Set(rows.map((r) => r.id));
    Object.keys(marks).forEach((id) => { if (!known.has(id)) delete marks[id]; });
    const text = () => rows.filter((r) => marks[r.id])
      .map((r) => r.id + ': ' + [marks[r.id].mark, marks[r.id].note].filter(Boolean).join(' - ')).join('\n');
    const show = () => {
      rows.forEach((r) => {
        const held = marks[r.id] || {};
        r.buttons.forEach((b) => b.setAttribute('aria-pressed', String(b.value === held.mark)));
        if (document.activeElement !== r.note) r.note.value = held.note || '';
      });
      const n = Object.keys(marks).length;
      bar.hidden = n === 0;
      count.textContent = count.dataset.assessCount.replace('{n}', n);
      copy.textContent = label;
      lines.hidden = true;
    };
    const change = (id, part) => {
      const next = { ...marks[id], ...part };
      if (next.mark || next.note) marks[id] = next; else delete marks[id];
      try { localStorage.setItem(key, JSON.stringify(marks)); } catch { /* kept for this visit only */ }
      show();
    };
    rows.forEach((r) => {
      r.el.hidden = false;
      r.buttons.forEach((b) => b.addEventListener('click', () => change(r.id, { mark: marks[r.id]?.mark === b.value ? '' : b.value })));
      r.note.addEventListener('input', () => change(r.id, { note: r.note.value.trim() }));
    });
    copy.addEventListener('click', async () => {
      try {
        await navigator.clipboard.writeText(text());
        copy.textContent = copy.dataset.assessCopy;
      } catch {
        lines.value = text();
        lines.hidden = false;
        lines.select();
      }
    });
    bar.querySelector('[data-assess-clear]').addEventListener('click', () => {
      marks = {};
      try { localStorage.removeItem(key); } catch { /* nothing was kept */ }
      show();
    });
    show();
  });
})();
"""#
    }
}
