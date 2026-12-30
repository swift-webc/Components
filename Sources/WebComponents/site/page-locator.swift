import HTML

/// Copies where something on a page is: its address, the words selected,
/// and the line it is written on (`DocsSource`, where the build shows it).
/// For the pages only we see; the build decides which ones get the script.
///
/// Select text, or hold Option and click a figure or any other element: a
/// button appears beside it. Nothing shows until then. It lives in a shadow
/// root, so neither the page's styles nor its own reach the other.
public enum PageLocator {
    /// On the script's element, so a check can look for it.
    public static let marker = "data-page-locator"

    /// Loads the script from `src`.
    public static func element(
        src: String
    ) -> any HTMLNode {
        HTML.el(.script, ["src": src, "defer": "", marker: ""]) { [] }
    }

    public static let source = #"""
(() => {
    "use strict";

    const QUOTE = 280;
    let host = null, button = null, place = null, timer = 0;

    const squeeze = (text) => (text || "").replace(/\s+/g, " ").trim();
    const elementOf = (node) => node && node.nodeType === 1 ? node : node && node.parentElement;

    // the nearest item or section, else whatever has an id
    function locate(element, text) {
        const item = element.closest("[data-docs-section]") || element.closest("[id]");
        const written = element.closest("[data-source]");
        const quote = squeeze(text);
        return {
            address: location.origin + location.pathname + location.search + (item && item.id ? "#" + item.id : ""),
            quote: quote.length > QUOTE ? quote.slice(0, QUOTE).trimEnd() + "…" : quote,
            source: written ? written.getAttribute("data-source") : "",
        };
    }

    const lines = (place) =>
        [place.address, place.quote && '"' + place.quote + '"', place.source].filter(Boolean).join("\n");

    // what a clicked element is called: a figure's caption, a picture's alt
    function name(element) {
        const figure = element.closest("figure");
        const caption = figure && figure.querySelector("figcaption");
        return (caption && caption.textContent)
            || element.getAttribute("alt") || element.getAttribute("aria-label") || element.textContent;
    }

    async function copy(text) {
        try {
            await navigator.clipboard.writeText(text);
            return true;
        } catch (_) {
            return false;
        }
    }

    function build() {
        host = document.createElement("div");
        host.setAttribute("data-page-locator-bar", "");
        const root = host.attachShadow({ mode: "open" });
        const style = document.createElement("style");
        style.textContent =
            ":host{position:fixed;z-index:2147483000}"
            + "button{font:500 13px/1 system-ui,sans-serif;padding:9px 12px;border:1px solid rgb(255 255 255/.18);"
            + "border-radius:8px;background:#1d1d1f;color:#fff;cursor:pointer;box-shadow:0 4px 16px rgb(0 0 0/.28)}"
            + "button:focus-visible{outline:2px solid #6ea8ff;outline-offset:2px}";
        button = document.createElement("button");
        button.type = "button";
        // keeps the selection while the button is pressed
        button.addEventListener("pointerdown", (event) => event.preventDefault());
        button.addEventListener("click", async () => {
            if (!place) return;
            const text = lines(place);
            if (await copy(text)) {
                button.textContent = "Copied";
                clearTimeout(timer);
                timer = setTimeout(hide, 900);
            } else {
                window.prompt("Copy the location", text);
                hide();
            }
        });
        root.append(style, button);
        document.body.append(host);
    }

    function show(found, box) {
        if (!host) build();
        clearTimeout(timer);
        place = found;
        button.textContent = "Copy location";
        host.hidden = false;
        host.style.display = "";
        const top = box.bottom + 8;
        host.style.top = Math.max(8, Math.min(top, window.innerHeight - 44)) + "px";
        host.style.left = Math.max(8, Math.min(box.left, window.innerWidth - 140)) + "px";
    }

    function hide() {
        place = null;
        if (host) host.style.display = "none";
    }

    const ours = (event) => host && event.target === host;

    function selected() {
        const selection = window.getSelection();
        if (!selection || selection.isCollapsed || !selection.rangeCount || !squeeze(selection.toString())) return hide();
        const range = selection.getRangeAt(0);
        const start = elementOf(range.startContainer);
        if (!start || start.closest("input, textarea, [contenteditable]")) return hide();
        show(locate(start, selection.toString()), range.getBoundingClientRect());
    }

    document.addEventListener("pointerup", (event) => {
        // the selection is settled only after the event
        if (!ours(event) && !event.altKey) setTimeout(selected, 0);
    });
    document.addEventListener("keyup", (event) => {
        if (event.key === "Escape") hide();
        else if (event.shiftKey || event.key === "Shift") selected();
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
})();
"""#
}
