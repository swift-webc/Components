import JS

extension StandardNavigation {
    /// The "Meer" panel (click, outside click and Esc close it, focus goes
    /// back to its button), the submenu toggles (in the panel and the
    /// menu), and links in the menu close it (a same-page anchor would
    /// leave it open). The menu itself is a popover and needs no script to
    /// open or close.
    public var scripts: [JSScript] {
        [
            JS.source(Self.scriptSource).as_inline_script(
                .init(
                    defer_loading: true
                )
            )
        ]
    }

    static let scriptSource = """
    (function () {
        "use strict";

        function initPanel(trigger) {
            var panel = document.getElementById(trigger.getAttribute("aria-controls"));
            if (!panel) return;

            function isOpen() {
                return trigger.getAttribute("aria-expanded") === "true";
            }

            function close(restoreFocus) {
                if (!isOpen()) return;
                trigger.setAttribute("aria-expanded", "false");
                panel.classList.remove("is-open");
                document.removeEventListener("click", onDocumentClick, true);
                document.removeEventListener("keydown", onKeyDown);
                if (restoreFocus) trigger.focus();
            }

            function open() {
                trigger.setAttribute("aria-expanded", "true");
                panel.classList.add("is-open");
                document.addEventListener("click", onDocumentClick, true);
                document.addEventListener("keydown", onKeyDown);
            }

            function onDocumentClick(event) {
                if (!panel.contains(event.target) && !trigger.contains(event.target)) close(false);
            }

            function onKeyDown(event) {
                if (event.key === "Escape") close(true);
            }

            trigger.addEventListener("click", function () {
                if (isOpen()) close(false); else open();
            });
        }

        function initToggle(toggle) {
            toggle.addEventListener("click", function () {
                var group = document.getElementById(toggle.getAttribute("aria-controls"));
                if (!group) return;
                var expanded = toggle.getAttribute("aria-expanded") === "true";
                toggle.setAttribute("aria-expanded", String(!expanded));
                group.hidden = expanded;
            });
        }

        function initMenu(menu) {
            menu.addEventListener("click", function (event) {
                var link = event.target instanceof Element ? event.target.closest("a[href]") : null;
                if (link && typeof menu.hidePopover === "function" && menu.matches(":popover-open")) {
                    menu.hidePopover();
                }
            });
        }

        function init() {
            document.querySelectorAll('[data-site-nav="more"]').forEach(initPanel);
            document.querySelectorAll('[data-site-nav="toggle"]').forEach(initToggle);
            document.querySelectorAll('[data-site-nav="menu"]').forEach(initMenu);
        }

        if (document.readyState === "loading") {
            document.addEventListener("DOMContentLoaded", init);
        } else {
            init();
        }
    }());
    """
}
