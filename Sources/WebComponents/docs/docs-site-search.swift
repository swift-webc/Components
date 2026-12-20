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
        /// Where the site's text index is served (`textIndex(site:)`):
        /// fetched the first time the field is used, so the words inside
        /// the chapters are found too, not only their titles. Nil searches
        /// titles alone.
        public var textIndex: String?

        public init(
            entries: [Entry],
            label: String,
            placeholder: String,
            textIndex: String? = nil
        ) {
            self.entries = entries
            self.label = label
            self.placeholder = placeholder
            self.textIndex = textIndex
        }

        /// Every project, chapter and topic (an item with a header) of `site`.
        public init(
            site: DocsSite,
            label: String,
            placeholder: String,
            textIndex: String? = nil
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
            self.init(entries: entries, label: label, placeholder: placeholder, textIndex: textIndex)
        }

        /// The site's text as JSON, `[[href, text], …]`: each topic with a
        /// header under its own anchor, the rest of a chapter under the
        /// chapter. Served as a file beside the pages (`textIndex`).
        public static func textIndex(
            site: DocsSite
        ) -> String {
            var index: [[String]] = []
            for project in site.projects {
                for category in project.knowledgeBase.categories {
                    var rest: [String] = [category.description]
                    for section in category.sections {
                        for item in section.items {
                            let html = item.body().map { $0.render(options: .init(doctype: false, pretty: false), indent: 0) }.joined()
                            let text = ([item.summary] + [plainText(html)]).filter { !$0.isEmpty }.joined(separator: " ")
                            if item.header {
                                index.append([category.href + "#" + item.id, item.title + " " + text])
                            } else {
                                rest.append(item.title + " " + text)
                            }
                        }
                    }
                    index.append([category.href, rest.joined(separator: " ")])
                }
            }
            let data = (try? JSONSerialization.data(withJSONObject: index, options: [.withoutEscapingSlashes])) ?? Data("[]".utf8)
            return String(decoding: data, as: UTF8.self)
        }

        /// Markup as the words a reader sees.
        static func plainText(
            _ html: String
        ) -> String {
            var text = html.replacingOccurrences(of: "<(script|style)[^>]*>[\\s\\S]*?</\\1>", with: " ", options: .regularExpression)
            text = text.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            for (entity, character) in [("&nbsp;", " "), ("&amp;", "&"), ("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&#39;", "'"), ("&apos;", "'")] {
                text = text.replacingOccurrences(of: entity, with: character)
            }
            return text.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        }

        public static let block = "wc-docs-search"

        public var element: any HTMLNode {
            let block = Self.block
            let index = entries.map { [$0.title, $0.context, $0.href] }
            let json = (try? JSONSerialization.data(withJSONObject: index, options: [.withoutEscapingSlashes]))
                .map { String(decoding: $0, as: UTF8.self) } ?? "[]"

            var attributes: HTMLAttribute = ["class": block, "data-docs-site-search": ""]
            if let textIndex { attributes.merge(["data-docs-site-search-text": textIndex]) }
            return HTML.div(attributes) {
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
                const indexed = entries.map(([title, context, href]) => ({ title, context, href, hay: fold(title + ' ' + context), head: fold(title), text: '', words: '' }));
                let active = -1;
                let shown = [];

                // the chapters' words, fetched once on first use
                let loading = null;
                function loadText() {
                    const url = root.dataset.docsSiteSearchText;
                    if (!url || loading) return;
                    loading = fetch(url).then((response) => response.ok ? response.json() : []).then((pairs) => {
                        const byHref = new Map(indexed.map((entry) => [entry.href, entry]));
                        for (const [href, text] of pairs) {
                            const entry = byHref.get(href);
                            if (entry) { entry.text = text; entry.words = fold(text); }
                        }
                        if (input.value) render();
                    }).catch(() => {});
                }

                // the words around the first match, for a match in the text alone
                function snippet(entry, word) {
                    const at = entry.words.indexOf(word);
                    if (at < 0) return '';
                    const start = Math.max(0, at - 50);
                    const end = Math.min(entry.text.length, at + word.length + 70);
                    return (start > 0 ? '… ' : '') + entry.text.slice(start, end).trim() + (end < entry.text.length ? ' …' : '');
                }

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
                        .filter((entry) => words.every((word) => entry.hay.includes(word) || entry.words.includes(word)))
                        .map((entry) => {
                            const inTitle = words.every((word) => entry.hay.includes(word));
                            return { entry, inTitle, score: (entry.head.startsWith(words[0]) ? 0 : entry.head.includes(words[0]) ? 1 : 2) + (entry.context ? 0.5 : 0) + (inTitle ? 0 : 3) };
                        })
                        .sort((a, b) => a.score - b.score)
                        .slice(0, 8)
                        .map(({ entry, inTitle }) => Object.assign({}, entry, { snippet: inTitle ? '' : snippet(entry, words.find((word) => !entry.hay.includes(word)) || words[0]) }));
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
                        if (entry.snippet) {
                            const excerpt = document.createElement('span');
                            excerpt.className = 'wc-docs-search__snippet';
                            excerpt.textContent = entry.snippet;
                            link.append(excerpt);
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

                input.addEventListener('input', () => { loadText(); render(); });
                input.addEventListener('focus', () => { loadText(); if (input.value) render(); });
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
