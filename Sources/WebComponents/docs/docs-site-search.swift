import Foundation
import HTML

public extension DocsSite {
    /// The header's search, as the Kennisbank concept has it: a field that
    /// finds the site's chapters and their topics (`#topic` anchors) as you
    /// type. The index is the site's own model, in the page as JSON; `/`
    /// focuses the field, arrows move through the results, Enter opens one,
    /// Escape closes. Styled by `DocsSite.chromeStylesheet(header:)`.
    struct Search: Sendable {
        public struct Entry: Sendable, Equatable {
            public var title: String
            /// Where it sits: the project, or project · chapter.
            public var context: String
            public var href: String

            public init(
                title: String,
                context: String,
                href: String
            ) {
                self.title = title
                self.context = context
                self.href = href
            }
        }

        public var entries: [Entry]
        public var label: String
        public var placeholder: String

        public init(
            entries: [Entry],
            label: String,
            placeholder: String
        ) {
            self.entries = entries
            self.label = label
            self.placeholder = placeholder
        }

        /// Every project, chapter and topic (an item with a header) of `site`.
        public init(
            site: DocsSite,
            label: String,
            placeholder: String
        ) {
            var entries: [Entry] = []
            for project in site.projects {
                entries.append(.init(title: project.label, context: "", href: project.href))
                for category in project.knowledgeBase.categories {
                    entries.append(.init(title: category.label, context: project.label, href: category.href))
                    for section in category.sections {
                        for item in section.items where item.header {
                            entries.append(.init(title: item.title, context: project.label + " · " + category.label, href: category.href + "#" + item.id))
                        }
                    }
                }
            }
            self.init(entries: entries, label: label, placeholder: placeholder)
        }

        public static let block = "wc-docs-search"

        public var element: any HTMLNode {
            let block = Self.block
            let index = entries.map { [$0.title, $0.context, $0.href] }
            let json = (try? JSONSerialization.data(withJSONObject: index, options: [.withoutEscapingSlashes]))
                .map { String(decoding: $0, as: UTF8.self) } ?? "[]"

            return HTML.div(["class": block, "data-docs-site-search": ""]) {
                HTML.label(["class": "\(block)__label", "for": "docs-site-search"]) { HTML.text(label) }
                HTML.input([
                    "id": "docs-site-search",
                    "class": "\(block)__input",
                    "type": "search",
                    "placeholder": placeholder,
                    "autocomplete": "off",
                    "spellcheck": "false",
                    "role": "combobox",
                    "aria-expanded": "false",
                    "aria-controls": "docs-site-search-results",
                    "aria-autocomplete": "list",
                ])
                HTML.el(.kbd, ["class": "\(block)__key", "aria-hidden": "true"]) { HTML.text("/") }
                HTML.el(.ul, ["id": "docs-site-search-results", "class": "\(block)__results", "role": "listbox", "aria-label": label, "hidden": ""]) {}
                HTML.raw("<script type=\"application/json\" data-docs-site-search-index>" + json.replacingOccurrences(of: "</", with: "<\\/") + "</script>")
                HTML.raw("<script>" + Self.script + "</script>")
            }
        }

        static let script = #"""
        (() => {
            if (window.__docsSiteSearch) return;
            window.__docsSiteSearch = true;

            function init() {
                const root = document.querySelector('[data-docs-site-search]');
                if (!root) return;
                const input = root.querySelector('input');
                const list = root.querySelector('[role="listbox"]');
                let entries = [];
                try { entries = JSON.parse(root.querySelector('[data-docs-site-search-index]').textContent || '[]'); } catch (_) {}
                const fold = (text) => text.toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '');
                const indexed = entries.map(([title, context, href]) => ({ title, context, href, hay: fold(title + ' ' + context), head: fold(title) }));
                let active = -1;
                let shown = [];

                function close() {
                    list.hidden = true;
                    input.setAttribute('aria-expanded', 'false');
                    input.removeAttribute('aria-activedescendant');
                    active = -1;
                }

                function mark(index) {
                    active = index;
                    list.querySelectorAll('[role="option"]').forEach((option, i) => {
                        option.setAttribute('aria-selected', i === index ? 'true' : 'false');
                        if (i === index) input.setAttribute('aria-activedescendant', option.id);
                    });
                }

                function render() {
                    const words = fold(input.value).split(/\s+/).filter(Boolean);
                    if (!words.length) { close(); list.replaceChildren(); return; }
                    shown = indexed
                        .filter((entry) => words.every((word) => entry.hay.includes(word)))
                        .map((entry) => ({ entry, score: (entry.head.startsWith(words[0]) ? 0 : entry.head.includes(words[0]) ? 1 : 2) + (entry.context ? 0.5 : 0) }))
                        .sort((a, b) => a.score - b.score)
                        .slice(0, 8)
                        .map(({ entry }) => entry);
                    list.replaceChildren(...shown.map((entry, i) => {
                        const item = document.createElement('li');
                        item.id = 'docs-site-search-option-' + i;
                        item.setAttribute('role', 'option');
                        item.setAttribute('aria-selected', 'false');
                        const link = document.createElement('a');
                        link.href = entry.href;
                        link.tabIndex = -1;
                        const title = document.createElement('span');
                        title.className = 'wc-docs-search__title';
                        title.textContent = entry.title;
                        link.append(title);
                        if (entry.context) {
                            const context = document.createElement('span');
                            context.className = 'wc-docs-search__context';
                            context.textContent = entry.context;
                            link.append(context);
                        }
                        item.append(link);
                        return item;
                    }));
                    if (!shown.length) {
                        const empty = document.createElement('li');
                        empty.className = 'wc-docs-search__empty';
                        empty.textContent = '—';
                        list.replaceChildren(empty);
                    }
                    list.hidden = false;
                    input.setAttribute('aria-expanded', 'true');
                    mark(shown.length ? 0 : -1);
                }

                input.addEventListener('input', render);
                input.addEventListener('focus', () => { if (input.value) render(); });
                input.addEventListener('keydown', (event) => {
                    if (event.key === 'ArrowDown' && shown.length) { event.preventDefault(); mark((active + 1) % shown.length); }
                    else if (event.key === 'ArrowUp' && shown.length) { event.preventDefault(); mark((active - 1 + shown.length) % shown.length); }
                    else if (event.key === 'Enter' && active >= 0) { event.preventDefault(); window.location.href = shown[active].href; }
                    else if (event.key === 'Escape') { close(); input.blur(); }
                });
                document.addEventListener('click', (event) => { if (!root.contains(event.target)) close(); });
                document.addEventListener('keydown', (event) => {
                    const typing = event.target.closest && event.target.closest('input, textarea, select, [contenteditable="true"]');
                    if (event.key === '/' && !typing && !event.metaKey && !event.ctrlKey) { event.preventDefault(); input.focus(); }
                });
            }

            if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init);
            else init();
        })();
        """#
    }
}
