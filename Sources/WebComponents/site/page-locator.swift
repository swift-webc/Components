import HTML

/// Copies where something on a page is: its address, the words selected,
/// and the line it is written on (`DocsSource`, where the build shows it).
/// For the pages only we see; the build decides which ones get the script.
///
/// Select text, or hold Option and click a figure or any other element: a
/// button appears beside it. Nothing shows until then. It lives in a shadow
/// root, so neither the page's styles nor its own reach the other.
///
/// With a remarks service, "Comment" stands beside it for who the service
/// lets in: a box for a remark on that place. Option-M shows the open
/// remarks as marks beside the words they are about, each opening its
/// thread. What others wrote is set as text, never as HTML.
public enum PageLocator {
    /// On the script's element, so a check can look for it.
    public static let marker = "data-page-locator"

    /// Loads the script from `src`. `remarks` is the service's path on the
    /// page's own host; without it there is only copying.
    public static func element(
        src: String,
        remarks: String? = nil
    ) -> any HTMLNode {
        var attributes: HTMLAttribute = ["src": src, "defer": "", marker: ""]
        if let remarks {
            attributes.merge(["data-remarks": remarks])
        }
        return HTML.el(.script, attributes) { [] }
    }

    public static let source = #"""
(() => {
    "use strict";

    const QUOTE = 280;
    const script = document.currentScript || document.querySelector("script[data-page-locator]");
    const service = script && script.getAttribute("data-remarks");
    const SHOWN = "page-remarks-shown";

    let root = null, host = null, bar = null, copyButton = null, commentButton = null, panel = null;
    let marksHost = null, marks = null;
    let place = null, timer = 0, allowed = false, remarks = [];

    const squeeze = (text) => (text || "").replace(/\s+/g, " ").trim();
    // a selection has line breaks between blocks where the page's text has nothing
    const strip = (text) => (text || "").replace(/\s+/g, "");
    const elementOf = (node) => node && node.nodeType === 1 ? node : node && node.parentElement;

    function make(tag, attributes, text) {
        const element = document.createElement(tag);
        for (const name in attributes || {}) element.setAttribute(name, attributes[name]);
        if (text !== undefined) element.textContent = text;
        return element;
    }

    // ---- places

    // a little of the item's text on either side of the selection
    function around(item, range) {
        try {
            const before = range.cloneRange();
            before.selectNodeContents(item);
            before.setEnd(range.startContainer, range.startOffset);
            const after = range.cloneRange();
            after.selectNodeContents(item);
            after.setStart(range.endContainer, range.endOffset);
            return { before: squeeze(before.toString()).slice(-60), after: squeeze(after.toString()).slice(0, 60) };
        } catch (_) {
            return {};
        }
    }

    // the nearest item or section, else whatever has an id
    function locate(element, text, range) {
        const item = element.closest("[data-docs-section]") || element.closest("[id]");
        const written = element.closest("[data-source]");
        return Object.assign({
            address: location.origin + location.pathname + location.search + (item && item.id ? "#" + item.id : ""),
            path: location.pathname,
            item: item && item.id || null,
            quote: squeeze(text),
            source: written ? written.getAttribute("data-source") : null,
        }, item && range ? around(item, range) : {});
    }

    const short = (text) => text.length > QUOTE ? text.slice(0, QUOTE).trimEnd() + "…" : text;
    const lines = (place) =>
        [place.address, place.quote && '"' + short(place.quote) + '"', place.source].filter(Boolean).join("\n");

    // what a clicked element is called: a figure's caption, a picture's alt
    function name(element) {
        const figure = element.closest("figure");
        const caption = figure && figure.querySelector("figcaption");
        return (caption && caption.textContent)
            || element.getAttribute("alt") || element.getAttribute("aria-label") || element.textContent;
    }

    // the element a remark is about now; `changed` when its words are gone
    function find(remark) {
        const at = remark.place;
        const item = at.item ? document.getElementById(at.item) : document.querySelector("main") || document.body;
        if (!item) return { element: document.querySelector("main") || document.body, changed: true };
        const words = at.quote ? strip(at.quote.text) : "";
        if (!words) return { element: item, changed: false };
        const has = (element) => strip(element.textContent).includes(words);
        if (!has(item)) {
            // a figure without a caption was named by its alt or label
            const named = [...item.querySelectorAll("[alt], [aria-label]")]
                .find((element) => strip(element.getAttribute("alt") || element.getAttribute("aria-label")) === words);
            return named ? { element: named, changed: false } : { element: item, changed: true };
        }
        let element = item;
        for (let inside = item; inside; inside = [...element.children].find(has)) element = inside;
        return { element, changed: false };
    }

    // ---- the service

    async function load() {
        try {
            const response = await fetch(service + "?path=" + encodeURIComponent(location.pathname), { headers: { Accept: "application/json" } });
            if (!response.ok) return;
            remarks = await response.json();
            allowed = true;
            draw();
        } catch (_) { /* no service: copying still works */ }
    }

    async function send(body) {
        const response = await fetch(service, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify(body),
        });
        if (!response.ok) throw new Error(await response.text() || "not saved (" + response.status + ")");
        const remark = await response.json();
        const at = remarks.findIndex((one) => one.id === remark.id);
        if (at < 0) remarks.push(remark); else remarks[at] = remark;
        draw();
        return remark;
    }

    // ---- what is kept in the browser: an unsent text, marks on or off

    const kept = {
        get(key) { try { return localStorage.getItem(key) || ""; } catch (_) { return ""; } },
        set(key, value) { try { value ? localStorage.setItem(key, value) : localStorage.removeItem(key); } catch (_) { /* private window */ } },
    };

    // ---- the bar and the panel

    const STYLE =
        ":host{position:static}"
        + "*{box-sizing:border-box}"
        + ".bar,.panel{position:fixed;z-index:2147483000}"
        + ".bar{display:flex;gap:6px}"
        + "[hidden]{display:none!important}"
        + "button,select{font:500 13px/1 system-ui,sans-serif;padding:9px 12px;border:1px solid rgb(255 255 255/.18);"
        + "border-radius:8px;background:#1d1d1f;color:#fff;cursor:pointer}"
        + ".bar button{box-shadow:0 4px 16px rgb(0 0 0/.28)}"
        + "button:focus-visible,select:focus-visible,textarea:focus-visible{outline:2px solid #6ea8ff;outline-offset:2px}"
        + ".panel{width:min(420px,calc(100vw - 16px));max-height:min(520px,calc(100vh - 16px));overflow:auto;padding:14px;"
        + "border:1px solid rgb(255 255 255/.14);border-radius:12px;background:#1d1d1f;color:#f5f5f7;"
        + "font:400 14px/1.45 system-ui,sans-serif;box-shadow:0 12px 40px rgb(0 0 0/.4)}"
        + ".quote{margin:0 0 10px;padding-left:10px;border-left:2px solid #6ea8ff;color:#c7c7cc;overflow-wrap:anywhere}"
        + ".entry{margin:0 0 10px;white-space:pre-wrap;overflow-wrap:anywhere}"
        + ".who{display:block;color:#a1a1a6;font-size:12px}"
        + ".note{margin:8px 0 0;color:#a1a1a6;font-size:12px}"
        + ".error{margin:8px 0 0;color:#ff9f8f}"
        + "textarea{width:100%;min-height:92px;padding:10px;border:1px solid rgb(255 255 255/.18);border-radius:8px;"
        + "background:#111113;color:#f5f5f7;font:400 16px/1.45 system-ui,sans-serif;resize:vertical}"
        + ".row{display:flex;flex-wrap:wrap;gap:8px;margin-top:10px}"
        + ".main{background:#0a6cff}";

    function build() {
        host = make("div", { "data-page-locator-bar": "" });
        root = host.attachShadow({ mode: "open" });
        bar = make("div", { class: "bar" });
        commentButton = make("button", { type: "button", "data-comment": "" }, "Comment");
        copyButton = make("button", { type: "button", "data-copy": "" }, "Copy location");
        for (const button of [commentButton, copyButton]) {
            // keeps the selection while the button is pressed
            button.addEventListener("pointerdown", (event) => event.preventDefault());
        }
        commentButton.addEventListener("click", () => { if (place) compose(place); });
        copyButton.addEventListener("click", async () => {
            if (!place) return;
            const text = lines(place);
            try {
                await navigator.clipboard.writeText(text);
                copyButton.textContent = "Copied";
                clearTimeout(timer);
                timer = setTimeout(hide, 900);
            } catch (_) {
                window.prompt("Copy the location", text);
                hide();
            }
        });
        bar.append(commentButton, copyButton);
        panel = make("div", { class: "panel", role: "dialog", "aria-label": "Remark" });
        panel.hidden = true;
        // the page's own shortcuts stay out of what is typed here
        for (const type of ["keydown", "keyup", "keypress"]) {
            panel.addEventListener(type, (event) => {
                event.stopPropagation();
                if (type === "keydown" && event.key === "Escape") shut();
            });
        }
        root.append(make("style", {}, STYLE), bar, panel);
        document.body.append(host);
    }

    function position(element, box, width, height) {
        element.style.top = Math.max(8, Math.min(box.bottom + 8, window.innerHeight - height)) + "px";
        element.style.left = Math.max(8, Math.min(box.left, window.innerWidth - width)) + "px";
    }

    let box = { left: 0, bottom: 0 };

    function show(found, at) {
        if (!host) build();
        clearTimeout(timer);
        place = found;
        box = { left: at.left, bottom: at.bottom };
        copyButton.textContent = "Copy location";
        commentButton.hidden = !allowed;
        bar.style.display = "";
        position(bar, box, allowed ? 240 : 140, 44);
    }

    function hide() {
        place = null;
        if (bar) bar.style.display = "none";
    }

    function open(...parts) {
        if (!host) build();
        hide();
        panel.replaceChildren(...parts);
        panel.hidden = false;
        position(panel, box, 436, 340);
        const field = panel.querySelector("textarea");
        if (field) field.focus();
    }

    function shut() {
        if (panel) panel.hidden = true;
    }

    // a text field that keeps what is unsent; Command-Return runs `submit`
    function field(key, label, submit) {
        const text = make("textarea", { "aria-label": label, placeholder: label });
        text.value = kept.get(key);
        text.addEventListener("input", () => kept.set(key, text.value));
        text.addEventListener("keydown", (event) => {
            if (event.key === "Enter" && (event.metaKey || event.ctrlKey)) {
                event.preventDefault();
                submit();
            }
        });
        return text;
    }

    // runs `work` once at a time and says what went wrong
    function guarded(error, buttons, work) {
        return async () => {
            if (buttons[0].disabled) return;
            for (const button of buttons) button.disabled = true;
            error.textContent = "";
            try {
                await work();
            } catch (problem) {
                error.textContent = problem && problem.message || "Not saved";
            }
            for (const button of buttons) button.disabled = false;
        };
    }

    function compose(at) {
        const key = "page-remark:" + at.path + "#" + (at.item || "");
        const kind = make("select", { "aria-label": "Kind" });
        for (const value of ["comment", "question", "correction"]) {
            kind.append(make("option", { value }, value[0].toUpperCase() + value.slice(1)));
        }
        const error = make("p", { class: "error", role: "alert" });
        const save = make("button", { type: "button", class: "main", "data-send": "" }, "Save");
        const cancel = make("button", { type: "button" }, "Cancel");
        const submit = guarded(error, [save], async () => {
            await send({
                action: "made",
                text: text.value,
                kind: kind.value || "comment",
                path: at.path,
                item: at.item,
                quote: at.quote ? { text: at.quote.slice(0, 2000), before: at.before, after: at.after } : null,
                source: at.source,
            });
            kept.set(key, "");
            shut();
        });
        const text = field(key, "Your remark", submit);
        save.addEventListener("click", submit);
        cancel.addEventListener("click", shut);
        const row = make("div", { class: "row" });
        row.append(kind, save, cancel);
        const parts = at.quote ? [make("p", { class: "quote" }, short(at.quote))] : [];
        open(...parts, text, row, error, make("p", { class: "note" }, "⌘↩ saves. Esc closes and keeps the text. ⌥M shows the open remarks."));
    }

    const VERB = { made: "", answered: "", proposed: "proposes closing", closed: "closed it", reopened: "opened it again" };

    function thread(remark, changed) {
        const key = "page-remark:" + remark.id;
        const parts = [];
        if (remark.place.quote) parts.push(make("p", { class: "quote" }, short(remark.place.quote.text)));
        if (changed) parts.push(make("p", { class: "note" }, "The text has changed since."));
        for (const entry of remark.thread) {
            const line = make("p", { class: "entry" });
            const when = new Date(entry.at);
            line.append(
                make("span", { class: "who" }, [entry.by, VERB[entry.action], when.toLocaleString([], { dateStyle: "medium", timeStyle: "short" })].filter(Boolean).join(" · ")),
                make("span", {}, entry.text || "")
            );
            parts.push(line);
        }
        const error = make("p", { class: "error", role: "alert" });
        const answer = make("button", { type: "button", class: "main", "data-answer": "" }, "Answer");
        const close = make("button", { type: "button", "data-close": "" }, "Close remark");
        const cancel = make("button", { type: "button" }, "Cancel");
        const act = (action) => guarded(error, [answer, close], async () => {
            const now = await send({ action, id: remark.id, text: text.value || null });
            kept.set(key, "");
            if (now.status === "closed") shut(); else thread(now, changed);
        });
        const text = field(key, "Answer, or what was done", act("answered"));
        answer.addEventListener("click", act("answered"));
        close.addEventListener("click", act("closed"));
        cancel.addEventListener("click", shut);
        const row = make("div", { class: "row" });
        row.append(answer, close, cancel);
        open(make("p", { class: "note" }, remark.id + " · " + remark.kind), ...parts, text, row, error);
    }

    // ---- the marks

    const MARKS =
        ":host{position:absolute;top:0;left:0;width:0;height:0}"
        + "button{position:absolute;z-index:2147482000;min-width:26px;height:26px;padding:0 7px;border:0;border-radius:13px;"
        + "background:#0a6cff;color:#fff;font:600 11px/26px system-ui,sans-serif;cursor:pointer;white-space:nowrap}"
        + "button.changed{background:#8e5a00}"
        + "button:focus-visible{outline:2px solid #6ea8ff;outline-offset:2px}";

    function draw() {
        if (marks) marks.replaceChildren();
        if (!allowed || !kept.get(SHOWN)) return;
        if (!marksHost) {
            marksHost = make("div", { "data-page-remarks": "" });
            const inside = marksHost.attachShadow({ mode: "open" });
            marks = make("div", {});
            inside.append(make("style", {}, MARKS), marks);
            document.body.append(marksHost);
        }
        const origin = marksHost.getBoundingClientRect();
        const taken = {};
        for (const remark of remarks.filter((one) => one.status === "open")) {
            const { element, changed } = find(remark);
            const at = element.getBoundingClientRect();
            const row = Math.round(at.top);
            const beside = (taken[row] = (taken[row] || 0) + 1) - 1;
            const mark = make("button", { type: "button", "aria-label": "Remark " + remark.id }, remark.id);
            if (changed) mark.className = "changed";
            mark.style.top = at.top - origin.top + "px";
            mark.style.left = Math.max(0, Math.min(at.right + 8, window.innerWidth - 48)) - origin.left - beside * 40 + "px";
            mark.addEventListener("click", () => {
                const now = mark.getBoundingClientRect();
                box = { left: now.left, bottom: now.bottom };
                thread(remark, changed);
            });
            marks.append(mark);
        }
    }

    // ---- the page

    const ours = (event) => (host && event.target === host) || (marksHost && event.target === marksHost);

    function selected() {
        const selection = window.getSelection();
        if (!selection || selection.isCollapsed || !selection.rangeCount || !squeeze(selection.toString())) return hide();
        const range = selection.getRangeAt(0);
        const start = elementOf(range.startContainer);
        if (!start || start.closest("input, textarea, [contenteditable]")) return hide();
        show(locate(start, selection.toString(), range), range.getBoundingClientRect());
    }

    document.addEventListener("pointerup", (event) => {
        // the selection is settled only after the event
        if (!ours(event) && !event.altKey) setTimeout(selected, 0);
    });
    document.addEventListener("keyup", (event) => {
        if (ours(event)) return;
        if (event.key === "Escape") hide();
        else if (event.shiftKey || event.key === "Shift") selected();
    });
    document.addEventListener("keydown", (event) => {
        if (!allowed || !event.altKey || event.code !== "KeyM" || event.metaKey || event.ctrlKey) return;
        const target = elementOf(event.target);
        if (target && target.closest("input, textarea, select, [contenteditable]")) return;
        event.preventDefault();
        kept.set(SHOWN, kept.get(SHOWN) ? "" : "1");
        draw();
    });
    document.addEventListener("click", (event) => {
        if (!event.altKey || ours(event)) return;
        const element = elementOf(event.target);
        if (!element) return;
        event.preventDefault();
        event.stopPropagation();
        show(locate(element, name(element)), { left: event.clientX, bottom: event.clientY });
    }, true);
    window.addEventListener("scroll", hide, { passive: true });
    window.addEventListener("resize", draw);
    window.addEventListener("load", draw);
    if (service) load();
})();
"""#
}
