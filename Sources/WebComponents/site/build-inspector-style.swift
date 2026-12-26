import Constructors
import CSS
import DSL

extension BuildInspector {
    // MARK: - Styles

    /// System font; every colour from `appearance`'s theme roles, in its
    /// scheme. The palette sits on the inspector's own root, so it doesn't
    /// follow (or touch) the page's theme: a light-only page still gets a
    /// dark inspector when the system is dark.
    static func stylesheet(
        _ appearance: Appearance
    ) -> CSSStyleSheet {
        CSSStyleSheet(
            rules: [
                palette(appearance),
                CSS.rule(
                    ".wc-inspector-document",
                    CSS.decl("background", "var(--wci-page)"),
                    CSS.decl("color", "var(--wci-ink)")
                ),
                CSS.rule(
                    ".wc-inspector",
                    CSS.decl("font", "13px/1.5 -apple-system, BlinkMacSystemFont, \"Segoe UI\", sans-serif"),
                    CSS.decl("color", "var(--wci-ink)"),
                    CSS.decl("text-align", "left")
                ),
                CSS.rule(
                    ".wc-inspector *, .wc-inspector *::before, .wc-inspector *::after",
                    CSS.decl("box-sizing", "border-box")
                ),
                CSS.rule(
                    ".wc-inspector a",
                    CSS.decl("color", "var(--wci-link)"),
                    CSS.decl("text-decoration", "none")
                ),
                CSS.rule(
                    ".wc-inspector a:hover",
                    CSS.decl("text-decoration", "underline")
                ),
                CSS.rule(
                    ".wc-inspector code",
                    CSS.decl("font", "12px/1.4 ui-monospace, SFMono-Regular, Menlo, monospace")
                ),
                CSS.rule(
                    ".wc-inspector__muted",
                    CSS.decl("color", "var(--wci-muted)")
                ),
                CSS.rule(
                    ".wc-inspector__icon",
                    CSS.decl("flex", "0 0 auto")
                ),

                // the launcher, beside whatever docks in the corner
                CSS.rule(
                    ".wc-inspector__launcher",
                    CSS.decl("position", "fixed"),
                    CSS.decl("left", "calc(max(1rem, env(safe-area-inset-left)) + var(--wc-dock-bottom-left, 0px))"),
                    CSS.decl("bottom", "max(1rem, env(safe-area-inset-bottom))"),
                    CSS.decl("z-index", "2147483000"),
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "8px"),
                    CSS.decl("height", "36px"),
                    CSS.decl("padding", "0 14px"),
                    CSS.decl("border", "0"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("background", "var(--wci-ink)"),
                    CSS.decl("color", "var(--wci-surface)"),
                    CSS.decl("font", "600 12px/1 -apple-system, BlinkMacSystemFont, \"Segoe UI\", sans-serif"),
                    CSS.decl("cursor", "pointer"),
                    CSS.decl("box-shadow", "0 6px 20px rgba(0, 0, 0, 0.22)")
                ),
                CSS.rule(
                    ".wc-inspector__launcher-dot",
                    CSS.decl("width", "8px"),
                    CSS.decl("height", "8px"),
                    CSS.decl("border-radius", "50%"),
                    CSS.decl("background", "var(--wci-passed)")
                ),
                CSS.rule(
                    ".wc-inspector__launcher--blocking .wc-inspector__launcher-dot",
                    CSS.decl("background", "var(--wci-failed)")
                ),
                CSS.rule(
                    ".wc-inspector__launcher-count",
                    CSS.decl("min-width", "18px"),
                    CSS.decl("padding", "3px 6px"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("background", "var(--wci-failed)"),
                    CSS.decl("text-align", "center")
                ),
                // script errors: the warning colour, beside the blocking count
                CSS.rule(".wc-inspector__launcher-count--runtime", CSS.decl("background", "var(--wci-warning)")),
                CSS.rule(".wc-inspector__launcher-count[hidden]", CSS.decl("display", "none")),
                CSS.rule(
                    ".wc-inspector__states",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "4px"),
                    CSS.decl("margin", "6px 0"),
                    CSS.decl("padding", "0"),
                    CSS.decl("list-style", "none")
                ),

                // the panel
                CSS.rule(
                    ".wc-inspector__panel",
                    CSS.decl("position", "fixed"),
                    CSS.decl("inset", "auto auto calc(max(1rem, env(safe-area-inset-bottom)) + 46px) calc(max(1rem, env(safe-area-inset-left)) + var(--wc-dock-bottom-left, 0px))"),
                    CSS.decl("width", "min(640px, calc(100vw - 2rem))"),
                    CSS.decl("max-height", "min(84vh, 860px)"),
                    CSS.decl("margin", "0"),
                    CSS.decl("padding", "0"),
                    CSS.decl("overflow", "auto"),
                    CSS.decl("overscroll-behavior", "contain"),
                    CSS.decl("border", "1px solid var(--wci-line)"),
                    CSS.decl("border-radius", "14px"),
                    CSS.decl("background", "var(--wci-surface)"),
                    CSS.decl("color", "var(--wci-ink)"),
                    CSS.decl("box-shadow", "0 24px 64px rgba(0, 0, 0, 0.24)")
                ),
                CSS.rule(
                    ".wc-inspector--page",
                    CSS.decl("display", "block"),
                    CSS.decl("max-width", "1180px"),
                    CSS.decl("margin", "0 auto"),
                    CSS.decl("padding", "24px 20px 72px")
                ),
                CSS.rule(
                    ".wc-inspector__head",
                    CSS.decl("position", "sticky"),
                    CSS.decl("top", "0"),
                    CSS.decl("z-index", "1"),
                    CSS.decl("display", "flex"),
                    CSS.decl("flex-wrap", "wrap"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("justify-content", "space-between"),
                    CSS.decl("gap", "10px"),
                    CSS.decl("padding", "12px 16px"),
                    CSS.decl("border-bottom", "1px solid var(--wci-line)"),
                    CSS.decl("background", "var(--wci-soft)")
                ),
                CSS.rule(
                    ".wc-inspector--page .wc-inspector__head",
                    CSS.decl("position", "static"),
                    CSS.decl("border", "1px solid var(--wci-line)"),
                    CSS.decl("border-radius", "12px")
                ),
                CSS.rule(
                    ".wc-inspector__identity",
                    CSS.decl("display", "flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "8px"),
                    CSS.decl("min-width", "0")
                ),
                CSS.rule(
                    ".wc-inspector__host",
                    CSS.decl("margin", "0"),
                    CSS.decl("font-weight", "700"),
                    CSS.decl("font-size", "14px"),
                    CSS.decl("white-space", "nowrap")
                ),
                CSS.rule(
                    ".wc-inspector__env",
                    CSS.decl("padding", "2px 8px"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("background", "var(--wci-info-soft)"),
                    CSS.decl("color", "var(--wci-info)"),
                    CSS.decl("font-size", "11px"),
                    CSS.decl("font-weight", "600"),
                    CSS.decl("text-transform", "uppercase"),
                    CSS.decl("letter-spacing", "0.04em")
                ),
                CSS.rule(
                    ".wc-inspector__actions, .wc-inspector__row-actions",
                    CSS.decl("display", "flex"),
                    CSS.decl("flex-wrap", "wrap"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "6px")
                ),
                CSS.rule(
                    ".wc-inspector__row-actions",
                    CSS.decl("margin", "10px 0 4px")
                ),
                CSS.rule(
                    ".wc-inspector__action",
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "6px"),
                    CSS.decl("height", "30px"),
                    CSS.decl("padding", "0 10px"),
                    CSS.decl("border", "1px solid var(--wci-line)"),
                    CSS.decl("border-radius", "8px"),
                    CSS.decl("background", "var(--wci-surface)"),
                    CSS.decl("color", "var(--wci-ink)"),
                    CSS.decl("font", "500 12px/1 -apple-system, BlinkMacSystemFont, \"Segoe UI\", sans-serif"),
                    CSS.decl("white-space", "nowrap"),
                    CSS.decl("cursor", "pointer"),
                    CSS.decl("transition", "background-color 0.12s ease, border-color 0.12s ease")
                ),
                CSS.rule(
                    ".wc-inspector a.wc-inspector__action",
                    CSS.decl("color", "var(--wci-ink)"),
                    CSS.decl("text-decoration", "none")
                ),
                CSS.rule(
                    ".wc-inspector__action:hover",
                    CSS.decl("background", "var(--wci-soft)"),
                    CSS.decl("border-color", "var(--wci-quiet)")
                ),
                CSS.rule(
                    ".wc-inspector__action--icon",
                    CSS.decl("width", "30px"),
                    CSS.decl("padding", "0"),
                    CSS.decl("justify-content", "center")
                ),
                CSS.rule(
                    ".wc-inspector__action.is-copied",
                    CSS.decl("border-color", "var(--wci-passed)"),
                    CSS.decl("color", "var(--wci-passed)")
                ),
                CSS.rule(
                    ".wc-inspector__body",
                    CSS.decl("padding", "4px 16px 12px")
                ),

                // the overview: three figures per build
                CSS.rule(
                    ".wc-inspector__overview",
                    CSS.decl("display", "grid"),
                    CSS.decl("grid-template-columns", "repeat(auto-fit, minmax(240px, 1fr))"),
                    CSS.decl("gap", "10px"),
                    CSS.decl("margin", "12px 0 6px")
                ),
                CSS.rule(
                    ".wc-inspector__build",
                    CSS.decl("padding", "10px 12px"),
                    CSS.decl("border", "1px solid var(--wci-line)"),
                    CSS.decl("border-radius", "12px")
                ),
                CSS.rule(
                    ".wc-inspector__build-title",
                    CSS.decl("margin", "0 0 8px")
                ),
                CSS.rule(
                    ".wc-inspector__figures",
                    CSS.decl("display", "flex"),
                    CSS.decl("justify-content", "space-around"),
                    CSS.decl("gap", "8px"),
                    CSS.decl("margin", "0"),
                    CSS.decl("padding", "0"),
                    CSS.decl("list-style", "none")
                ),
                CSS.rule(
                    ".wc-inspector__figure",
                    CSS.decl("display", "grid"),
                    CSS.decl("justify-items", "center"),
                    CSS.decl("gap", "4px"),
                    CSS.decl("--wci-tone", "var(--wci-muted)")
                ),
                CSS.rule(".wc-inspector__figure--failed", CSS.decl("--wci-tone", "var(--wci-failed)")),
                CSS.rule(".wc-inspector__figure--warning", CSS.decl("--wci-tone", "var(--wci-warning)")),
                CSS.rule(".wc-inspector__figure--passed", CSS.decl("--wci-tone", "var(--wci-passed)")),
                CSS.rule(".wc-inspector__figure--quiet", CSS.decl("--wci-tone", "var(--wci-quiet)")),
                CSS.rule(
                    ".wc-inspector__ring",
                    CSS.decl("display", "grid"),
                    CSS.decl("place-items", "center"),
                    CSS.decl("width", "48px"),
                    CSS.decl("height", "48px"),
                    CSS.decl("border", "3px solid var(--wci-tone)"),
                    CSS.decl("border-radius", "50%"),
                    CSS.decl("color", "var(--wci-tone)"),
                    CSS.decl("font-size", "17px"),
                    CSS.decl("font-weight", "700"),
                    CSS.decl("font-variant-numeric", "tabular-nums")
                ),
                CSS.rule(
                    ".wc-inspector__figure-label",
                    CSS.decl("color", "var(--wci-muted)"),
                    CSS.decl("font-size", "11px"),
                    CSS.decl("text-transform", "uppercase"),
                    CSS.decl("letter-spacing", "0.04em")
                ),

                // sections
                CSS.rule(
                    ".wc-inspector__section",
                    CSS.decl("padding", "8px 0"),
                    CSS.decl("border-top", "1px solid var(--wci-divider)")
                ),
                CSS.rule(
                    ".wc-inspector__section > summary, .wc-inspector__section > h2",
                    CSS.decl("margin", "0"),
                    CSS.decl("padding", "6px 0"),
                    CSS.decl("font-size", "13px"),
                    CSS.decl("font-weight", "700"),
                    CSS.decl("cursor", "pointer")
                ),
                CSS.rule(
                    ".wc-inspector--page .wc-inspector__section > h2",
                    CSS.decl("font-size", "16px"),
                    CSS.decl("cursor", "default")
                ),
                CSS.rule(
                    ".wc-inspector__facts",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "4px"),
                    CSS.decl("margin", "4px 0")
                ),
                CSS.rule(
                    ".wc-inspector__fact",
                    CSS.decl("display", "grid"),
                    CSS.decl("grid-template-columns", "96px 1fr"),
                    CSS.decl("gap", "10px")
                ),
                CSS.rule(
                    ".wc-inspector__fact dt",
                    CSS.decl("color", "var(--wci-muted)")
                ),
                CSS.rule(
                    ".wc-inspector__fact dd",
                    CSS.decl("margin", "0"),
                    CSS.decl("overflow-wrap", "anywhere")
                ),
                CSS.rule(
                    ".wc-inspector__group",
                    CSS.decl("margin", "8px 0 0")
                ),
                CSS.rule(
                    ".wc-inspector__group-title",
                    CSS.decl("margin", "8px 0 4px"),
                    CSS.decl("font-weight", "600")
                ),

                // findings
                CSS.rule(
                    ".wc-inspector__findings",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "4px"),
                    CSS.decl("margin", "0"),
                    CSS.decl("padding", "0"),
                    CSS.decl("list-style", "none")
                ),
                CSS.rule(
                    ".wc-inspector__finding",
                    CSS.decl("display", "flex"),
                    CSS.decl("flex-wrap", "wrap"),
                    CSS.decl("align-items", "baseline"),
                    CSS.decl("gap", "6px"),
                    CSS.decl("padding", "6px 10px"),
                    CSS.decl("border-left", "3px solid var(--wci-line)"),
                    CSS.decl("border-radius", "0 8px 8px 0"),
                    CSS.decl("background", "var(--wci-soft)"),
                    CSS.decl("overflow-wrap", "anywhere")
                ),
                CSS.rule(".wc-inspector__finding--error", CSS.decl("border-left-color", "var(--wci-failed)")),
                CSS.rule(".wc-inspector__finding--warning", CSS.decl("border-left-color", "var(--wci-warning)")),
                CSS.rule(".wc-inspector__finding--notice", CSS.decl("border-left-color", "var(--wci-quiet)")),
                CSS.rule(".wc-inspector__finding--fixed", CSS.decl("border-left-color", "var(--wci-passed)"), CSS.decl("color", "var(--wci-muted)")),
                CSS.rule(
                    ".wc-inspector__page-changes",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "6px"),
                    CSS.decl("margin", "0"),
                    CSS.decl("padding", "0"),
                    CSS.decl("list-style", "none")
                ),
                CSS.rule(
                    ".wc-inspector__page-change",
                    CSS.decl("padding", "6px 10px"),
                    CSS.decl("border-radius", "8px"),
                    CSS.decl("background", "var(--wci-soft)")
                ),
                CSS.rule(
                    ".wc-inspector__page-change.is-current",
                    CSS.decl("outline", "2px solid var(--wci-info-soft)")
                ),
                CSS.rule(
                    ".wc-inspector__change-lines",
                    CSS.decl("margin", "4px 0 0"),
                    CSS.decl("padding-left", "16px"),
                    CSS.decl("color", "var(--wci-muted)")
                ),
                CSS.rule(
                    ".wc-inspector__finding code, .wc-inspector__finding-page",
                    CSS.decl("font-weight", "600")
                ),

                // checks
                CSS.rule(
                    ".wc-inspector__checks",
                    CSS.decl("display", "grid"),
                    CSS.decl("gap", "2px"),
                    CSS.decl("margin", "4px 0"),
                    CSS.decl("padding", "0"),
                    CSS.decl("list-style", "none")
                ),
                CSS.rule(
                    ".wc-inspector__check-row",
                    CSS.decl("display", "grid"),
                    CSS.decl("grid-template-columns", "22px 1fr auto"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "10px"),
                    CSS.decl("padding", "6px 8px"),
                    CSS.decl("border-radius", "8px"),
                    CSS.decl("cursor", "pointer"),
                    CSS.decl("list-style", "none")
                ),
                CSS.rule(
                    ".wc-inspector__check-row::-webkit-details-marker",
                    CSS.decl("display", "none")
                ),
                CSS.rule(
                    ".wc-inspector__check-row:hover",
                    CSS.decl("background", "var(--wci-soft)")
                ),
                CSS.rule(
                    ".wc-inspector__check-text",
                    CSS.decl("display", "grid"),
                    CSS.decl("min-width", "0")
                ),
                CSS.rule(
                    ".wc-inspector__check-detail",
                    CSS.decl("padding", "2px 8px 10px 40px")
                ),
                CSS.rule(
                    ".wc-inspector__status",
                    CSS.decl("display", "grid"),
                    CSS.decl("place-items", "center"),
                    CSS.decl("width", "22px"),
                    CSS.decl("height", "22px"),
                    CSS.decl("border-radius", "50%"),
                    CSS.decl("color", "var(--wci-on-tone)")
                ),
                CSS.rule(".wc-inspector__status--failed", CSS.decl("background", "var(--wci-failed)")),
                CSS.rule(".wc-inspector__status--warning", CSS.decl("background", "var(--wci-warning)")),
                CSS.rule(".wc-inspector__status--passed", CSS.decl("background", "var(--wci-passed)")),
                CSS.rule(".wc-inspector__status--skipped", CSS.decl("background", "var(--wci-quiet)")),
                CSS.rule(
                    ".wc-inspector__area",
                    CSS.decl("margin", "12px 0 2px"),
                    CSS.decl("color", "var(--wci-muted)"),
                    CSS.decl("font-size", "11px"),
                    CSS.decl("font-weight", "700"),
                    CSS.decl("text-transform", "uppercase"),
                    CSS.decl("letter-spacing", "0.05em")
                ),
                CSS.rule(
                    ".wc-inspector__status .wc-inspector__icon",
                    CSS.decl("width", "14px"),
                    CSS.decl("height", "14px")
                ),
                CSS.rule(
                    ".wc-inspector__check-counts",
                    CSS.decl("display", "flex"),
                    CSS.decl("gap", "4px")
                ),
                CSS.rule(
                    ".wc-inspector__pill",
                    CSS.decl("padding", "2px 8px"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("font-size", "11px"),
                    CSS.decl("font-weight", "600"),
                    CSS.decl("white-space", "nowrap"),
                    CSS.decl("background", "var(--wci-divider)"),
                    CSS.decl("color", "var(--wci-muted)")
                ),
                CSS.rule(".wc-inspector__pill--failed", CSS.decl("background", "var(--wci-failed-soft)"), CSS.decl("color", "var(--wci-failed)")),
                CSS.rule(".wc-inspector__pill--warning", CSS.decl("background", "var(--wci-warning-soft)"), CSS.decl("color", "var(--wci-warning)")),
                CSS.rule(".wc-inspector__pill--passed", CSS.decl("background", "var(--wci-passed-soft)"), CSS.decl("color", "var(--wci-passed)")),

                // site tree
                CSS.rule(
                    ".wc-inspector__tree",
                    CSS.decl("margin", "2px 0"),
                    CSS.decl("padding-left", "16px"),
                    CSS.decl("list-style", "none"),
                    CSS.decl("border-left", "1px solid var(--wci-divider)")
                ),
                CSS.rule(
                    ".wc-inspector__node",
                    CSS.decl("display", "flex"),
                    CSS.decl("flex-wrap", "wrap"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("gap", "6px"),
                    CSS.decl("padding", "2px 0")
                ),
                CSS.rule(
                    ".wc-inspector__node a[aria-current=\"page\"]",
                    CSS.decl("font-weight", "700"),
                    CSS.decl("color", "var(--wci-ink)")
                ),
                CSS.rule(
                    ".wc-inspector__absent",
                    CSS.decl("color", "var(--wci-muted)")
                ),
                CSS.rule(
                    ".wc-inspector__badge",
                    CSS.decl("padding", "0 7px"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("font-size", "11px"),
                    CSS.decl("background", "var(--wci-divider)"),
                    CSS.decl("color", "var(--wci-muted)")
                ),
                CSS.rule(".wc-inspector__badge--internal", CSS.decl("background", "var(--wci-warning-soft)"), CSS.decl("color", "var(--wci-warning)")),
                CSS.rule(".wc-inspector__badge--unlisted", CSS.decl("background", "var(--wci-info-soft)"), CSS.decl("color", "var(--wci-info)")),
                CSS.rule(".wc-inspector__badge--excluded", CSS.decl("background", "var(--wci-accent-soft)"), CSS.decl("color", "var(--wci-accent)")),

                // the dashboard's page table
                CSS.rule(
                    ".wc-inspector__table-wrap",
                    CSS.decl("overflow-x", "auto")
                ),
                CSS.rule(
                    ".wc-inspector__table",
                    CSS.decl("width", "100%"),
                    CSS.decl("border-collapse", "collapse")
                ),
                CSS.rule(
                    ".wc-inspector__table th, .wc-inspector__table td",
                    CSS.decl("padding", "6px 10px"),
                    CSS.decl("border-bottom", "1px solid var(--wci-divider)"),
                    CSS.decl("text-align", "left"),
                    CSS.decl("vertical-align", "top")
                ),
                CSS.rule(
                    ".wc-inspector__table th",
                    CSS.decl("color", "var(--wci-muted)"),
                    CSS.decl("font-weight", "600"),
                    CSS.decl("text-transform", "capitalize")
                ),
                CSS.rule(
                    ".wc-inspector__href",
                    CSS.decl("display", "block"),
                    CSS.decl("color", "var(--wci-muted)"),
                    CSS.decl("font-size", "11px")
                ),
                CSS.rule(".wc-inspector__cell-ok", CSS.decl("color", "var(--wci-passed)")),
                CSS.rule(".wc-inspector__cell-findings", CSS.decl("color", "var(--wci-warning)")),
            ]
        )
    }

    // MARK: - Script

    /// Copies the report (`/_build/report.json`), or this page's part of it
    /// (the page and its findings in both builds), as pretty JSON. The
    /// clipboard gets a pending item in the click itself (Safari allows a
    /// write only there) that the request then fills; without that API, the
    /// text is written once it arrives, or a hidden textarea copies it.
    static let script = """
    (function () {
        "use strict";

        function part(data, button) {
            if (button.getAttribute("data-inspector-copy") !== "page") return data;
            var href = button.getAttribute("data-href");
            function only(list) {
                return (list || []).filter(function (finding) { return finding.page === href; });
            }
            return {
                host: data.host,
                environment: data.environment,
                page: (data.pages || []).filter(function (page) { return page.href === href; })[0] || null,
                findings: only(data.findings),
                publicFindings: data.publicFindings ? only(data.publicFindings) : null
            };
        }

        function fallback(text) {
            var area = document.createElement("textarea");
            area.value = text;
            area.setAttribute("readonly", "");
            area.style.position = "fixed";
            area.style.opacity = "0";
            document.body.appendChild(area);
            area.select();
            var done = false;
            try { done = document.execCommand("copy"); } catch (error) { done = false; }
            area.remove();
            if (!done) throw new Error("copy failed");
        }

        function copy(text) {
            if (navigator.clipboard && window.isSecureContext) {
                if (window.ClipboardItem && navigator.clipboard.write) {
                    return navigator.clipboard.write([
                        new ClipboardItem({
                            "text/plain": text.then(function (value) { return new Blob([value], { type: "text/plain" }); })
                        })
                    ]);
                }
                return text.then(function (value) { return navigator.clipboard.writeText(value); });
            }
            return text.then(fallback);
        }

        document.addEventListener("click", function (event) {
            var button = event.target instanceof Element ? event.target.closest("[data-inspector-copy]") : null;
            if (!button) return;
            var label = button.querySelector(".wc-inspector__copy-label") || button;
            var original = label.getAttribute("data-label") || label.textContent;
            label.setAttribute("data-label", original);
            var text = fetch("\(Site.Inspection.reportHref)", { cache: "no-store" })
                .then(function (response) { return response.json(); })
                .then(function (data) { return JSON.stringify(part(data, button), null, 2) + "\\n"; });
            copy(text).then(
                function () { label.textContent = "Copied"; button.classList.add("is-copied"); },
                function () { label.textContent = "Copy failed"; }
            ).then(function () {
                setTimeout(function () {
                    label.textContent = original;
                    button.classList.remove("is-copied");
                }, 1600);
            });
        });

        // what `runtime` collected: script errors and analytics events
        function esc(text) {
            return String(text).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; });
        }
        function clock(at) {
            return new Date(at).toTimeString().slice(0, 8);
        }
        function renderRuntime() {
            var log = window.__wcInspector;
            if (!log) return;
            var count = document.querySelector("[data-inspector-errors]");
            if (count) { count.hidden = !log.errors.length; count.textContent = String(log.errors.length); }
            var errorsTitle = document.querySelector("[data-inspector-errors-title]");
            if (errorsTitle) errorsTitle.textContent = "Runtime (" + (log.errors.length ? log.errors.length + " error" + (log.errors.length === 1 ? "" : "s") : "no errors") + ")";
            var eventsTitle = document.querySelector("[data-inspector-events-title]");
            if (eventsTitle) eventsTitle.textContent = "Events (" + log.events.length + ")";
            var errors = document.querySelector("[data-inspector-errors-list]");
            if (errors) errors.innerHTML = log.errors.length
                ? log.errors.map(function (e) {
                    return '<li class="wc-inspector__finding wc-inspector__finding--error"><code>' + esc(e.kind) + '</code><span>' + esc(e.message) + '</span>'
                        + (e.source ? '<span class="wc-inspector__muted">' + esc(e.source) + '</span>' : '') + '</li>';
                }).join("")
                : '<li class="wc-inspector__muted">No script errors since this page loaded.</li>';
            var events = document.querySelector("[data-inspector-events-list]");
            if (events) events.innerHTML = log.events.length
                ? log.events.slice().reverse().map(function (e) {
                    return '<li class="wc-inspector__finding wc-inspector__finding--notice"><code>' + esc(e.name) + '</code><span>' + esc(JSON.stringify(e.data)) + '</span>'
                        + '<span class="wc-inspector__muted">' + clock(e.at) + '</span></li>';
                }).join("")
                : '<li class="wc-inspector__muted">No events yet: click through the page.</li>';
        }
        if (window.__wcInspector) {
            window.__wcInspector.onchange = renderRuntime;
            renderRuntime();
        }

        // the states: back to none (the saved state is the tab's)
        document.addEventListener("click", function (event) {
            var button = event.target instanceof Element ? event.target.closest("[data-inspector-clear-state]") : null;
            if (!button) return;
            try { sessionStorage.clear(); } catch (error) {}
            location.href = location.pathname;
        });
    }());
    """

    /// Inline in the head of every inspected page, before its own scripts:
    /// collects script errors (thrown, rejected, `console.error`, a script
    /// or stylesheet that failed to load) and the analytics events
    /// (`window.analytics.track`, wrapped when the analytics script sets
    /// it) in `window.__wcInspector`, which the panel shows. Test builds
    /// only: nothing of it is in a public build (`build.leak`).
    static let runtime = """
    (function () {
        "use strict";
        if (window.__wcInspector) return;
        var log = window.__wcInspector = { errors: [], events: [], onchange: null };
        function changed() { if (log.onchange) { try { log.onchange(); } catch (error) {} } }
        function note(kind, message, source) {
            log.errors.push({ kind: kind, message: String(message == null ? "" : message).slice(0, 500), source: source || "", at: Date.now() });
            changed();
        }
        window.addEventListener("error", function (event) {
            var target = event.target;
            if (target && target !== window && (target.src || target.href)) { note("load", "Failed to load " + (target.src || target.href)); return; }
            note("error", event.message, (event.filename || "") + (event.lineno ? ":" + event.lineno + ":" + event.colno : ""));
        }, true);
        window.addEventListener("unhandledrejection", function (event) {
            var reason = event.reason;
            note("rejection", reason && reason.message ? reason.message : reason);
        });
        var original = console.error;
        console.error = function () {
            try {
                note("console", Array.prototype.map.call(arguments, function (part) {
                    if (part && part.message) return part.message;
                    if (typeof part === "string") return part;
                    try { return JSON.stringify(part); } catch (error) { return String(part); }
                }).join(" "));
            } catch (error) {}
            return original.apply(console, arguments);
        };
        function wrap(api) {
            if (!api || api.__wcWatched || typeof api.track !== "function") return api;
            var track = api.track;
            api.track = function (name, data) {
                log.events.push({ name: name, data: data || {}, at: Date.now() });
                changed();
                return track.apply(this, arguments);
            };
            api.__wcWatched = true;
            return api;
        }
        var current = window.analytics;
        try {
            Object.defineProperty(window, "analytics", {
                configurable: true,
                get: function () { return current; },
                set: function (value) { current = wrap(value); }
            });
        } catch (error) {}
        wrap(current);
    }());
    """
}
