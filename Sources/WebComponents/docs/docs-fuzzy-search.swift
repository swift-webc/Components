import Constructors
import CSS
import HTML
import JS

public struct DocsFuzzySearchScript: ReusableComponent {
    public init() {}

    public var nodes: ReusableComponentNodes {
        .init(
            scripts: [
                JSSource(Self.source).as_inline_script()
            ]
        )
    }

    public static let block = "wc-docs-search"

    /// A search field with a visible label and a polite status that says
    /// how many items match, or that none do and what to try. The page's
    /// `[data-docs-search]` group holds the items it filters.
    public static func field(
        id: String,
        className: String,
        label: String,
        placeholder: String,
        button: String?,
        lexicon: DocsLexicon
    ) -> any HTMLNode {
        HTML.el(.search, ["class": "\(block) \(className)"]) {
            HTML.label(["for": id, "class": "\(block)__label"]) {
                HTML.text(label)
            }

            HTML.div(["class": "\(block)__row"]) {
                HTML.input([
                    "id": id,
                    "type": "search",
                    "placeholder": placeholder,
                    "autocomplete": "off",
                    "data-docs-search-input": ""
                ])

                if let button {
                    HTML.button(["type": "button"]) {
                        HTML.text(button)
                    }
                }
            }

            HTML.p([
                "class": "\(block)__status",
                "role": "status",
                "data-docs-search-status": "",
                "data-docs-search-none": lexicon.searchNoResults,
                "data-docs-search-one": lexicon.searchOneResult,
                "data-docs-search-many": lexicon.searchResults
            ]) {}
        }
    }

    public static func stylesheet() -> CSSStyleSheet {
        CSSStyleSheet(
            rules: [
                CSS.rule(
                    "[data-docs-search-item][hidden], .docs-hub-card[hidden], .docs-project-card[hidden]",
                    CSS.decl("display", "none")
                ),

                CSS.rule(
                    ".\(block)__label",
                    CSS.decl("display", "block"),
                    CSS.decl("margin", "0 0 8px"),
                    CSS.decl("font-weight", "650"),
                    CSS.decl("font-size", ".92rem")
                ),

                CSS.rule(
                    ".\(block)__row",
                    CSS.decl("display", "flex"),
                    CSS.decl("gap", "8px")
                ),

                // present from load (a live region), so it only reserves a line
                CSS.rule(
                    ".\(block)__status",
                    CSS.decl("min-height", "1.5em"),
                    CSS.decl("margin", "8px 0 0"),
                    CSS.decl("font-size", ".9rem"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color, inherit))")
                )
            ]
        )
    }

    private static let source = #"""
    (() => {
        if (window.wcDocsFuzzySearch?.initialized) return;

        function normalize(value) {
            return String(value || '')
                .toLowerCase()
                .normalize('NFD')
                .replace(/[\u0300-\u036f]/g, '')
                .replace(/[^a-z0-9]+/g, ' ')
                .trim();
        }

        function compact(value) {
            return normalize(value).replace(/\s+/g, '');
        }

        function scoreNeedleAgainstHaystack(needle, haystack) {
            if (!needle) return 1;

            const n = normalize(needle);
            const h = normalize(haystack);
            const cn = compact(needle);
            const ch = compact(haystack);

            if (!n || !h) return 0;

            if (h === n) return 100;
            if (h.startsWith(n)) return 92;
            if (h.includes(n)) return 82;
            if (ch.includes(cn)) return 76;

            const tokens = n.split(/\s+/).filter(Boolean);
            if (!tokens.length) return 0;

            let tokenHits = 0;
            let tokenScore = 0;

            for (const token of tokens) {
                if (h.includes(token)) {
                    tokenHits += 1;
                    tokenScore += token.length <= 2 ? 8 : 16;
                }
            }

            let sequenceScore = 0;
            let cursor = 0;

            for (const char of cn) {
                const index = ch.indexOf(char, cursor);

                if (index < 0) {
                    sequenceScore -= 2;
                    continue;
                }

                sequenceScore += index === cursor ? 3 : 1;
                cursor = index + 1;
            }

            const coverage = tokenHits / tokens.length;
            return Math.max(0, Math.round((coverage * 44) + tokenScore + sequenceScore));
        }

        function collectGroups(root) {
            const explicit = Array.from(root.querySelectorAll('[data-docs-search]'));

            if (explicit.length) {
                return explicit;
            }

            const fallback = [];

            const projectInput = root.querySelector('.docs-project-hub__search input');
            if (projectInput) {
                fallback.push(projectInput.closest('main') || root);
            }

            const hubInput = root.querySelector('.docs-hub-search input');
            if (hubInput) {
                fallback.push(hubInput.closest('main') || root);
            }

            return Array.from(new Set(fallback));
        }

        function findInput(group) {
            return group.querySelector('[data-docs-search-input], .docs-project-hub__search input, .docs-hub-search input');
        }

        function collectItems(group) {
            return Array.from(
                group.querySelectorAll('[data-docs-search-item], .docs-project-card, .docs-hub-card')
            );
        }

        function itemText(item) {
            return item.getAttribute('data-docs-search-text') || item.textContent || '';
        }

        function applySearch(group, query) {
            const items = collectItems(group);
            const hasQuery = normalize(query).length > 0;
            let visibleCount = 0;

            items.forEach((item) => {
                const score = hasQuery ? scoreNeedleAgainstHaystack(query, itemText(item)) : 1;
                const visible = !hasQuery || score > 18;

                item.hidden = !visible;
                item.setAttribute('data-docs-search-score', String(score));

                if (visible) {
                    visibleCount += 1;
                }
            });

            group.setAttribute('data-docs-search-empty', visibleCount === 0 ? 'true' : 'false');
            announce(group, hasQuery, visibleCount);
        }

        /// The polite status: the count, or "no results" with what to try;
        /// empty without a query. Debounced, so typing isn't read per key.
        function announce(group, hasQuery, count) {
            const status = group.querySelector('[data-docs-search-status]');
            if (!status) return;

            clearTimeout(status.docsSearchTimer);
            status.docsSearchTimer = setTimeout(() => {
                if (!hasQuery) {
                    status.textContent = '';
                } else if (count === 0) {
                    status.textContent = status.getAttribute('data-docs-search-none') || '';
                } else if (count === 1) {
                    status.textContent = status.getAttribute('data-docs-search-one') || '1';
                } else {
                    status.textContent = (status.getAttribute('data-docs-search-many') || '{count}')
                        .replace('{count}', String(count));
                }
            }, hasQuery ? 400 : 0);
        }

        function bindGroup(group) {
            if (group.dataset.docsSearchBound === 'true') return;

            const input = findInput(group);
            if (!input) return;

            group.dataset.docsSearchBound = 'true';

            input.addEventListener('input', () => {
                applySearch(group, input.value);
            });

            applySearch(group, input.value || '');
        }

        function init(root = document) {
            collectGroups(root).forEach(bindGroup);
        }

        window.wcDocsFuzzySearch = {
            initialized: true,
            init,
            score: scoreNeedleAgainstHaystack
        };

        if (document.readyState === 'loading') {
            document.addEventListener('DOMContentLoaded', () => init());
        } else {
            init();
        }
    })();
    """#
}
