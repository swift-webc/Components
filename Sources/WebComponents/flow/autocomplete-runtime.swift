public extension Autocomplete {
    /// Enhances every `[data-wc-autocomplete]` field on the page (and any
    /// added later through `wcAutocomplete.enhance(root)`).
    ///
    /// Matching (lower scores first, at most `limit`): exact, prefix,
    /// substring, every typed word inside some word, the same without
    /// spaces, the letters in order (3+), then small typos (4+ letters:
    /// 1 edit up to 5 letters, else 2). Aliases match like options and
    /// show beside the option they lead to.
    ///
    /// Keys: arrows open the list and move through it, Enter takes the
    /// option moved to (never one the visitor did not choose), Escape and
    /// Tab close it, so does leaving the field. A pick sets the field and
    /// fires `input` and `change`.
    static let runtimeSource = #"""
    (() => {
        if (window.wcAutocomplete) return;

        const normalize = (value) => String(value || "")
            .normalize("NFD")
            .replace(/[̀-ͯ]/g, "")
            .toLowerCase()
            .replace(/[’'`]/g, "")
            .replace(/[^a-z0-9]+/g, " ")
            .trim()
            .replace(/\s+/g, " ");

        function isSubsequence(needle, haystack) {
            let index = 0;
            for (let i = 0; i < haystack.length && index < needle.length; i += 1) {
                if (haystack[i] === needle[index]) index += 1;
            }
            return index === needle.length;
        }

        function editDistance(a, b, max) {
            if (Math.abs(a.length - b.length) > max) return max + 1;
            let previous = Array.from({ length: b.length + 1 }, (_, j) => j);
            for (let i = 1; i <= a.length; i += 1) {
                const current = [i];
                let rowMin = i;
                for (let j = 1; j <= b.length; j += 1) {
                    current[j] = Math.min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
                    rowMin = Math.min(rowMin, current[j]);
                }
                if (rowMin > max) return max + 1;
                previous = current;
            }
            return previous[b.length];
        }

        function score(rawText, needle) {
            const text = normalize(rawText);
            if (!needle || !text) return null;
            if (text === needle) return 0;
            if (text.startsWith(needle)) return 10 + text.length - needle.length;
            if (text.includes(needle)) return 30 + text.indexOf(needle);

            const textTokens = text.split(" ");
            if (needle.split(" ").every((part) => textTokens.some((token) => token.includes(part)))) {
                return 45 + text.length - needle.length;
            }

            const compactText = text.replace(/ /g, "");
            const compactNeedle = needle.replace(/ /g, "");
            if (compactText.startsWith(compactNeedle)) return 55 + compactText.length - compactNeedle.length;
            if (compactText.includes(compactNeedle)) return 65 + compactText.indexOf(compactNeedle);
            if (compactNeedle.length >= 3 && isSubsequence(compactNeedle, compactText)) {
                return 85 + compactText.length - compactNeedle.length;
            }
            if (compactNeedle.length >= 4) {
                const max = compactNeedle.length <= 5 ? 1 : 2;
                const distance = Math.min(
                    editDistance(compactNeedle, compactText.slice(0, compactNeedle.length + max), max),
                    ...textTokens.map((token) => editDistance(compactNeedle, token, max))
                );
                if (distance <= max) return 105 + distance * 12 + text.length;
            }
            return null;
        }

        function matches(list, query) {
            const needle = normalize(query);
            if (!needle) return [];
            const best = new Map();
            const consider = (option, alias) => {
                const own = score(option, needle);
                const viaAlias = alias ? score(alias, needle) : null;
                const value = Math.min(own == null ? Infinity : own, viaAlias == null ? Infinity : viaAlias);
                if (!Number.isFinite(value)) return;
                const known = best.get(option);
                if (!known || value < known.score) {
                    best.set(option, { option, alias: viaAlias != null && (own == null || viaAlias < own) ? alias : null, score: value });
                }
            };
            Object.entries(list.aliases || {}).forEach(([alias, option]) => consider(option, alias));
            (list.options || []).forEach((option) => consider(option, null));
            return Array.from(best.values())
                .sort((a, b) => a.score - b.score || a.option.localeCompare(b.option, list.locale || "en"))
                .slice(0, list.limit || 12);
        }

        function listNamed(name) {
            const registered = window.wcAutocompleteLists && window.wcAutocompleteLists[name];
            if (registered) return registered;
            const element = Array.from(document.querySelectorAll("script[data-wc-autocomplete-list]"))
                .find((script) => script.getAttribute("data-wc-autocomplete-list") === name);
            if (!element) return null;
            try { return JSON.parse(element.textContent || "{}"); } catch (_) { return null; }
        }

        let counter = 0;

        function attach(input) {
            if (input.hasAttribute("data-wc-autocomplete-ready")) return;
            input.setAttribute("data-wc-autocomplete-ready", "");
            const name = input.getAttribute("data-wc-autocomplete");

            counter += 1;
            const listbox = document.createElement("ul");
            listbox.id = `${input.id || "wc-autocomplete-" + counter}-suggestions`;
            listbox.className = "wc-autocomplete__list";
            listbox.setAttribute("role", "listbox");
            listbox.hidden = true;
            // the list hangs under its own field: a parent that holds only the
            // field is its anchor; a parent shared with other fields (a form's
            // step) gets a wrapper around the field, or the list would open
            // under all of them
            let anchor = input.parentElement;
            if (anchor && anchor.children.length > 1) {
                const wrapper = document.createElement("div");
                anchor.insertBefore(wrapper, input);
                wrapper.appendChild(input);
                anchor = wrapper;
            }
            if (anchor) anchor.classList.add("wc-autocomplete");
            input.insertAdjacentElement("afterend", listbox);

            input.setAttribute("role", "combobox");
            input.setAttribute("aria-autocomplete", "list");
            input.setAttribute("aria-controls", listbox.id);
            input.setAttribute("aria-expanded", "false");
            input.setAttribute("autocomplete", "off");

            let current = [];
            let active = -1;
            let picking = false;

            const options = () => Array.from(listbox.querySelectorAll("[role='option']"));
            const isOpen = () => !listbox.hidden;

            function close() {
                listbox.hidden = true;
                input.setAttribute("aria-expanded", "false");
                input.removeAttribute("aria-activedescendant");
                active = -1;
            }

            function setActive(index) {
                const items = options();
                if (!items.length) return;
                active = (index + items.length) % items.length;
                items.forEach((item, position) => {
                    const on = position === active;
                    item.classList.toggle("is-active", on);
                    item.setAttribute("aria-selected", on ? "true" : "false");
                    if (on) {
                        input.setAttribute("aria-activedescendant", item.id);
                        if (typeof item.scrollIntoView === "function") item.scrollIntoView({ block: "nearest" });
                    }
                });
            }

            function render() {
                const list = listNamed(name);
                current = list ? matches(list, input.value) : [];
                listbox.textContent = "";
                active = -1;
                input.removeAttribute("aria-activedescendant");
                if (!current.length) {
                    close();
                    return;
                }
                current.forEach((match, index) => {
                    const item = document.createElement("li");
                    item.id = `${listbox.id}-option-${index}`;
                    item.className = "wc-autocomplete__option";
                    item.setAttribute("role", "option");
                    item.setAttribute("aria-selected", "false");
                    item.setAttribute("data-value", match.option);
                    item.textContent = match.option;
                    if (match.alias) {
                        const alias = document.createElement("span");
                        alias.className = "wc-autocomplete__alias";
                        alias.textContent = match.alias;
                        item.appendChild(alias);
                    }
                    listbox.appendChild(item);
                });
                listbox.hidden = false;
                input.setAttribute("aria-expanded", "true");
            }

            function pick(index) {
                const match = current[index];
                if (!match) return;
                input.value = match.option;
                close();
                picking = true;
                input.dispatchEvent(new Event("input", { bubbles: true }));
                input.dispatchEvent(new Event("change", { bubbles: true }));
                picking = false;
            }

            input.addEventListener("input", () => {
                if (!picking) render();
            });

            input.addEventListener("keydown", (event) => {
                switch (event.key) {
                    case "ArrowDown":
                        event.preventDefault();
                        if (!isOpen()) render();
                        if (isOpen()) setActive(active + 1);
                        break;
                    case "ArrowUp":
                        event.preventDefault();
                        if (!isOpen()) render();
                        if (isOpen()) setActive(active < 0 ? -1 : active - 1);
                        break;
                    case "Enter":
                        // only an option the visitor moved to; otherwise Enter does what it always does
                        if (isOpen() && active >= 0) {
                            event.preventDefault();
                            pick(active);
                        } else if (isOpen()) {
                            close();
                        }
                        break;
                    case "Escape":
                        if (isOpen()) {
                            event.preventDefault();
                            close();
                        }
                        break;
                    case "Tab":
                        close();
                        break;
                }
            });

            input.addEventListener("blur", close);

            // keep focus in the field (a tap would blur it first, closing the list)
            listbox.addEventListener("mousedown", (event) => event.preventDefault());
            listbox.addEventListener("click", (event) => {
                const item = event.target && event.target.closest ? event.target.closest("[role='option']") : null;
                if (item) pick(options().indexOf(item));
            });
        }

        function enhance(root) {
            (root || document).querySelectorAll("[data-wc-autocomplete]").forEach(attach);
        }

        window.wcAutocomplete = { enhance, matches, normalize };

        if (document.readyState === "loading") {
            document.addEventListener("DOMContentLoaded", () => enhance(document));
        } else {
            enhance(document);
        }
    })();
    """#
}
