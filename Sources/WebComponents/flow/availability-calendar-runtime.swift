import JS

public extension AvailabilityCalendar {
    /// The calendar's runtime: registers the `availability` component with
    /// `FormFlow` (`window.wcFormFlowComponents`). It builds its DOM with
    /// `textContent` only, so no data reaches the page as markup.
    static var runtime: JSScript {
        JSSource(runtimeSource).as_inline_script()
    }

    static let runtimeSource = #"""
    (() => {
        const registry = (window.wcFormFlowComponents = window.wcFormFlowComponents || {});
        if (registry.availability) return;

        const DAY = 24 * 60 * 60 * 1000;
        const WEEKDAYS = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"];
        const pad = (number) => String(number).padStart(2, "0");
        const iso = (date) => `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;
        const parse = (value) => {
            const [year, month, day] = String(value).split("-").map(Number);
            return new Date(year, month - 1, day);
        };
        const daysText = (copy, days) => (days === 1 && copy.oneDay ? copy.oneDay : fill(copy.days, { days }));
        const fill = (template, values) =>
            String(template || "").replace(/\{(\w+)\}/g, (_, key) => (values[key] == null ? "" : String(values[key])));
        const get = (value, path) =>
            String(path || "").split(".").filter(Boolean).reduce((current, key) => (current == null ? undefined : current[key]), value);

        function make(tag, className, text) {
            const element = document.createElement(tag);
            if (className) element.setAttribute("class", className);
            if (text != null) element.textContent = text;
            return element;
        }

        registry.availability = (root, flow) => {
            const source = root.querySelector("script[data-wc-component-config]");
            const config = source ? JSON.parse(source.textContent || "{}") : {};
            const copy = config.copy || {};
            const block = "wc-availability";
            const $ = (selector) => root.querySelector(selector);

            const today = new Date();
            today.setHours(0, 0, 0, 0);

            const state = {
                year: today.getFullYear(),
                month: today.getMonth(),
                chosen: {},
                closed: new Set(),
                closedRules: [],
                sessions: 0,
                required: 0,
                format: "full",
                open: null,
            };

            // The draft lives in this tab only (sessionStorage), keyed by the
            // flow's id: never by the link's token, which is a credential.
            const storageKey = () => `${config.storageKey || "wc-availability"}:${(flow.root && flow.root.id) || "flow"}`;

            function storage() {
                try {
                    return window.sessionStorage || null;
                } catch (_) {
                    return null;
                }
            }

            // Drafts that earlier versions kept in localStorage under the token.
            function forgetLocalDrafts() {
                try {
                    const local = window.localStorage;
                    if (!local) return;
                    const prefix = `${config.storageKey || "wc-availability"}:`;
                    const stale = [];
                    for (let index = 0; index < local.length; index++) {
                        const key = local.key(index);
                        if (key && key.startsWith(prefix)) stale.push(key);
                    }
                    stale.forEach((key) => local.removeItem(key));
                } catch (_) {}
            }

            function load() {
                forgetLocalDrafts();
                try {
                    const stored = storage() && storage().getItem(storageKey());
                    if (stored) state.chosen = JSON.parse(stored) || {};
                } catch (_) {
                    state.chosen = {};
                }
            }

            function save() {
                try {
                    if (storage()) storage().setItem(storageKey(), JSON.stringify(state.chosen));
                } catch (_) {}
            }

            function clear() {
                try {
                    if (storage()) storage().removeItem(storageKey());
                } catch (_) {}
            }

            const total = () => Object.values(state.chosen).reduce((sum, slots) => sum + slots.length, 0);

            function closeWeekdays(rules) {
                const remaining = {};
                for (const rule of rules || []) {
                    if (rule && rule.weekday) remaining[String(rule.weekday).toLowerCase()] = rule.limit == null ? null : Number(rule.limit);
                }
                const closed = new Set();
                if (!Object.keys(remaining).length) return closed;

                for (let offset = 0; offset < (config.lookaheadDays || 365); offset++) {
                    const date = new Date(today.getTime());
                    date.setDate(today.getDate() + offset);
                    const weekday = WEEKDAYS[date.getDay()];
                    if (!(weekday in remaining)) continue;

                    const left = remaining[weekday];
                    if (left === null || left > 0) {
                        closed.add(iso(date));
                        if (left !== null) remaining[weekday] = left - 1;
                    }
                    if (Object.values(remaining).every((value) => value === 0)) break;
                }
                return closed;
            }

            function formatDate(value) {
                if (state.format === "iso") return value;
                const date = parse(value);
                const options = state.format === "full"
                    ? { weekday: "long", day: "numeric", month: "long", year: "numeric" }
                    : { day: "numeric", month: "long", year: "numeric" };
                try {
                    const parts = new Intl.DateTimeFormat(config.locale || "en-GB", options).formatToParts(date);
                    const part = (type) => (parts.find((item) => item.type === type) || {}).value || "";
                    const day = `${part("day")} ${part("month")}, ${part("year")}`;
                    return state.format === "full" ? `${part("weekday")}, ${day}` : day;
                } catch (_) {
                    return value;
                }
            }

            /// A day's full name ("maandag 1 december 2026") for its button.
            function dayName(value) {
                try {
                    return new Intl.DateTimeFormat(config.locale || "en-GB", { weekday: "long", day: "numeric", month: "long", year: "numeric" })
                        .format(parse(value));
                } catch (_) {
                    return value;
                }
            }

            function monthLabel() {
                try {
                    return new Intl.DateTimeFormat(config.locale || "en-GB", { month: "long", year: "numeric" })
                        .format(new Date(state.year, state.month, 1));
                } catch (_) {
                    return `${state.year}-${pad(state.month + 1)}`;
                }
            }

            function weekdayLabels() {
                const start = Number(config.weekStartsOn || 0);
                const labels = [];
                for (let index = 0; index < 7; index++) {
                    // 2023-01-01 was a Sunday
                    const date = new Date(2023, 0, 1 + ((start + index) % 7));
                    let label = WEEKDAYS[date.getDay()].slice(0, 2);
                    try {
                        label = new Intl.DateTimeFormat(config.locale || "en-GB", { weekday: "short" }).format(date);
                    } catch (_) {}
                    labels.push(label.replace(/\.$/, ""));
                }
                return labels;
            }

            /// Rebuilds the grid; a focused day keeps focus, and a described
            /// day (the flow's message) its description, on the rebuilt button.
            function renderCalendar() {
                $("[data-wc-month]").textContent = monthLabel();
                $("[data-wc-previous]").disabled =
                    state.year < today.getFullYear() || (state.year === today.getFullYear() && state.month <= today.getMonth());

                const grid = $("[data-wc-grid]");
                const active = document.activeElement;
                const focused = active && grid.contains(active) ? active.getAttribute("data-date") : null;
                const described = new Map(
                    Array.from(grid.querySelectorAll("[aria-describedby]")).map((day) => [day.getAttribute("data-date"), day.getAttribute("aria-describedby")])
                );

                grid.textContent = "";
                for (const label of weekdayLabels()) grid.appendChild(make("div", `${block}__weekday`, label));

                const start = Number(config.weekStartsOn || 0);
                const first = new Date(state.year, state.month, 1).getDay();
                const leading = (first - start + 7) % 7;
                const days = new Date(state.year, state.month + 1, 0).getDate();
                const last = new Date(today.getTime());
                last.setDate(today.getDate() + (config.lookaheadDays || 365));

                for (let index = 0; index < leading; index++) grid.appendChild(make("div", `${block}__blank`));

                for (let day = 1; day <= days; day++) {
                    const date = new Date(state.year, state.month, day);
                    const key = iso(date);
                    const cell = make("button", `${block}__day`, String(day));
                    cell.setAttribute("type", "button");
                    cell.setAttribute("data-date", key);
                    if (key === iso(today)) cell.setAttribute("aria-current", "date");

                    const name = dayName(key);
                    if (date < today || date > last || state.closed.has(key)) {
                        cell.disabled = true;
                        cell.setAttribute("disabled", "");
                        cell.classList.add("is-closed");
                        cell.setAttribute("aria-label", name);
                    } else {
                        const count = (state.chosen[key] || []).length;
                        if (count) cell.classList.add("is-chosen");
                        if (state.open === key) cell.classList.add("is-open");
                        // the chosen state is in the name, not only in the class's color
                        cell.setAttribute("aria-label", count ? fill(copy.chosenDay, { date: name, count }) : name);
                        cell.addEventListener("click", () => openDay(key));
                    }
                    if (described.has(key)) cell.setAttribute("aria-describedby", described.get(key));
                    grid.appendChild(cell);
                }

                if (focused) focusDay(focused);
            }

            function focusDay(key) {
                const button = $("[data-wc-grid]").querySelector(`[data-date="${key}"]`);
                if (!button || button.disabled) return false;
                button.focus();
                return true;
            }

            function openDay(key) {
                state.open = key;
                $("[data-wc-dialog-date]").textContent = formatDate(key);
                $("[data-wc-panel-message]").hidden = true;
                $("[data-wc-panel-message]").textContent = "";

                const slots = $("[data-wc-slots]");
                slots.textContent = "";
                const chosen = (state.chosen[key] || []).map((slot) => `${slot.from}-${slot.to}`);

                for (const slot of config.slots || []) {
                    const card = make("button", `${block}__slot`);
                    card.setAttribute("type", "button");
                    card.setAttribute("data-from", slot.from);
                    card.setAttribute("data-to", slot.to);
                    const pressed = chosen.includes(`${slot.from}-${slot.to}`);
                    card.setAttribute("aria-pressed", pressed ? "true" : "false");
                    card.appendChild(make("span", `${block}__slot-label`, slot.label));
                    card.appendChild(make("span", `${block}__slot-time`, `${slot.from} – ${slot.to}`));
                    card.addEventListener("click", () => {
                        card.setAttribute("aria-pressed", card.getAttribute("aria-pressed") === "true" ? "false" : "true");
                    });
                    slots.appendChild(card);
                }

                $("[data-wc-dialog]").hidden = false;
                renderCalendar();
                // focus moves into the panel; closing returns it to the day
                const firstSlot = slots.querySelector("button") || $("[data-wc-save]");
                if (firstSlot) firstSlot.focus();
            }

            function closeDay() {
                const key = state.open;
                state.open = null;
                $("[data-wc-dialog]").hidden = true;
                renderCalendar();
                if (key) focusDay(key);
            }

            function saveDay() {
                const key = state.open;
                if (!key) return;

                const picked = Array.from(root.querySelectorAll(`.${block}__slot`))
                    .filter((card) => card.getAttribute("aria-pressed") === "true")
                    .map((card) => ({ from: card.getAttribute("data-from"), to: card.getAttribute("data-to") }));

                const others = total() - (state.chosen[key] || []).length;
                const maximum = (config.requirement || {}).maximum || Infinity;
                if (others + picked.length > maximum) {
                    // in the panel, not a toast: none inside or behind a modal
                    const note = $("[data-wc-panel-message]");
                    note.textContent = `${copy.maximumTitle}. ${fill(copy.maximumMessage, { maximum })}`;
                    note.hidden = false;
                    return;
                }

                if (picked.length) state.chosen[key] = picked;
                else delete state.chosen[key];

                save();
                closeDay();
                renderSummary();
                flow.changed();
            }

            /// Removes one slot; focus goes to the remove button that took
            /// its place, else the previous one, else the count.
            function remove(key, from, to) {
                const before = Array.from(root.querySelectorAll(`.${block}__remove`));
                const index = before.findIndex((button) => button === document.activeElement);

                const slots = (state.chosen[key] || []).filter((slot) => !(slot.from === from && slot.to === to));
                if (slots.length) state.chosen[key] = slots;
                else delete state.chosen[key];
                save();
                renderCalendar();
                renderSummary();
                flow.changed();

                if (index < 0) return;
                const after = Array.from(root.querySelectorAll(`.${block}__remove`));
                const next = after[Math.min(index, after.length - 1)] || $("[data-wc-count]");
                if (next) next.focus();
            }

            function advice() {
                const spacing = config.spacing;
                if (!spacing || state.sessions <= 1 || total() < state.required) return null;

                const dates = Object.keys(state.chosen).filter((key) => state.chosen[key].length).sort();
                if (dates.length < 2) return null;

                const ideal = spacing.idealGapDays * (state.sessions - 1);
                const span = (parse(dates[dates.length - 1]) - parse(dates[0])) / DAY;
                const minimum = ideal * spacing.minimumFactor;
                if (span < minimum) {
                    return {
                        title: copy.tightTitle,
                        advice: copy.tightAdvice,
                        rows: [
                            [copy.selectionLabel, `${formatDate(dates[0])} – ${formatDate(dates[dates.length - 1])}`],
                            [copy.distanceLabel, daysText(copy, Math.round(span))],
                            [copy.minimumLabel, daysText(copy, Math.round(minimum))],
                        ],
                    };
                }

                const maximum = ideal * spacing.maximumFactor;
                for (let index = 1; index < dates.length; index++) {
                    const gap = (parse(dates[index]) - parse(dates[index - 1])) / DAY;
                    if (gap > maximum) {
                        return {
                            title: copy.wideTitle,
                            advice: copy.wideAdvice,
                            rows: [
                                [copy.selectionLabel, `${formatDate(dates[index - 1])} – ${formatDate(dates[index])}`],
                                [copy.distanceLabel, daysText(copy, Math.round(gap))],
                                [copy.maximumLabel, daysText(copy, Math.round(maximum))],
                            ],
                        };
                    }
                }
                return null;
            }

            function renderSummary() {
                const chosen = total();
                const count = $("[data-wc-count]");
                count.textContent = "";
                const status = chosen === 0 ? "is-empty" : chosen < state.required ? "is-short" : "is-enough";
                const parts = String(copy.count || "").split(/(\{\w+\})/);
                for (const part of parts) {
                    const match = part.match(/^\{(\w+)\}$/);
                    if (!match) {
                        if (part) count.appendChild(document.createTextNode(part));
                        continue;
                    }
                    const value = { chosen, required: state.required, sessions: state.sessions }[match[1]];
                    const number = make("strong", `${block}__number`, value == null ? "" : String(value));
                    if (match[1] === "chosen") number.classList.add(status);
                    count.appendChild(number);
                }

                const list = $("[data-wc-chosen]");
                list.textContent = "";
                for (const key of Object.keys(state.chosen).sort()) {
                    const group = make("div", `${block}__group`);
                    group.appendChild(make("div", `${block}__group-date`, formatDate(key)));
                    for (const slot of state.chosen[key]) {
                        const item = make("div", `${block}__item`);
                        const known = (config.slots || []).find((candidate) => candidate.from === slot.from && candidate.to === slot.to);
                        item.appendChild(make("span", `${block}__badge`, known ? known.id : "•"));
                        item.appendChild(make("span", `${block}__item-time`, fill(copy.slotLine, slot)));
                        const button = make("button", `${block}__remove`, "✕");
                        button.setAttribute("type", "button");
                        // every remove button names its own slot and date
                        button.setAttribute("aria-label", fill(copy.remove, { from: slot.from, to: slot.to, label: known ? known.label : "", date: formatDate(key) }));
                        button.addEventListener("click", () => remove(key, slot.from, slot.to));
                        item.appendChild(button);
                        group.appendChild(item);
                    }
                    list.appendChild(group);
                }

                const box = $("[data-wc-advice]");
                box.textContent = "";
                const found = advice();
                box.hidden = !found;
                if (found) {
                    box.appendChild(make("div", `${block}__advice-title`, found.title));
                    const rows = make("dl", `${block}__advice-rows`);
                    for (const [label, value] of found.rows) {
                        rows.appendChild(make("dt", null, label));
                        rows.appendChild(make("dd", null, value));
                    }
                    box.appendChild(rows);
                    const recommendation = make("p", `${block}__advice-text`);
                    recommendation.appendChild(make("strong", null, `${copy.adviceLabel}: `));
                    recommendation.appendChild(document.createTextNode(found.advice));
                    box.appendChild(recommendation);
                    box.appendChild(make("p", `${block}__advice-note`, copy.adviceNote));
                }
            }

            function bind() {
                $("[data-wc-previous]").addEventListener("click", () => {
                    state.month -= 1;
                    if (state.month < 0) { state.month = 11; state.year -= 1; }
                    renderCalendar();
                    // the arrow disables itself on the first month: focus stays in the header
                    if ($("[data-wc-previous]").disabled) $("[data-wc-next]").focus();
                });
                $("[data-wc-next]").addEventListener("click", () => {
                    state.month += 1;
                    if (state.month > 11) { state.month = 0; state.year += 1; }
                    renderCalendar();
                });
                $("[data-wc-save]").addEventListener("click", saveDay);
                $("[data-wc-close]").addEventListener("click", closeDay);
                $("[data-wc-dialog]").addEventListener("click", (event) => {
                    if (event.target === $("[data-wc-dialog]")) closeDay();
                });
                $("[data-wc-dialog]").addEventListener("keydown", (event) => {
                    if (event.key !== "Escape") return;
                    event.preventDefault();
                    closeDay();
                });
                $("[data-wc-reset]").addEventListener("click", () => {
                    if (!window.confirm(copy.resetConfirm || "")) return;
                    state.chosen = {};
                    save();
                    renderCalendar();
                    renderSummary();
                    flow.changed();
                });
                root.querySelectorAll("[data-wc-date-format]").forEach((button) => {
                    button.addEventListener("click", () => {
                        state.format = button.getAttribute("data-wc-date-format");
                        root.querySelectorAll("[data-wc-date-format]").forEach((other) => {
                            other.setAttribute("aria-pressed", other === button ? "true" : "false");
                        });
                        renderSummary();
                    });
                });
            }

            return {
                ready(data) {
                    const requirement = config.requirement || {};
                    state.sessions = Number(get(data, requirement.sessionsPath) || 0);
                    state.required = Math.ceil(state.sessions * (requirement.perSession || 1));
                    state.closedRules = config.closedWeekdaysPath ? get(data, config.closedWeekdaysPath) || [] : [];
                    state.closed = closeWeekdays(state.closedRules);
                    load();
                    bind();
                    renderCalendar();
                    renderSummary();
                },
                valid() {
                    const chosen = total();
                    const maximum = (config.requirement || {}).maximum || Infinity;
                    return chosen >= state.required && chosen <= maximum && chosen > 0;
                },
                /// What to do, with the count: "Kies minstens 4 tijdslots in de kalender."
                invalidMessage() {
                    const maximum = (config.requirement || {}).maximum || Infinity;
                    if (total() > maximum) return fill(copy.maximumMessage, { maximum });
                    return fill(copy.invalid, { required: Math.max(state.required, 1) });
                },
                /// The control the flow focuses (and describes) when the choice is short.
                focusTarget() {
                    const days = Array.from(root.querySelectorAll(`.${block}__day`));
                    return days.find((day) => !day.disabled) || $("[data-wc-next]");
                },
                value() {
                    const value = {};
                    for (const key of Object.keys(state.chosen).sort()) value[key] = state.chosen[key];
                    return value;
                },
                sent() {
                    clear();
                },
                state,
            };
        };
    })();
    """#
}
