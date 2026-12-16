import Constructors
import JS

public struct DocsMobileTOCMenuScript: ReusableComponent {
    public init() {}

    public var nodes: ReusableComponentNodes {
        .init(
            scripts: [
                JSSource(Self.source).as_inline_script()
            ]
        )
    }

    private static let source = #"""
    (() => {
        if (window.docsMobileTOC?.initialized) return;

        const mobileQuery = '(max-width: 1200px)';
        const storagePrefix = 'docs-mobile-menu:v1:';

        function isMobile() {
            return window.matchMedia(mobileQuery).matches;
        }

        function buttons() {
            return Array.from(
                document.querySelectorAll('[data-docs-mobile-menu-button], #menu-btn')
            );
        }

        /// A sidebar with a drawer (`data-docs-mobile-menu-drawer`) is
        /// opened through that drawer, a modal dialog.
        function resolve(element) {
            const drawerID = element?.getAttribute?.('data-docs-mobile-menu-drawer');
            return (drawerID && document.getElementById(drawerID)) || element || null;
        }

        function targetFor(button) {
            const id = button?.getAttribute('aria-controls');

            if (id) {
                const explicit = document.getElementById(id);

                if (explicit) {
                    return resolve(explicit);
                }
            }

            return resolve(document.getElementById('toc'));
        }

        function buttonForTarget(target) {
            if (!target?.id) return null;

            return document.querySelector(
                `[data-docs-mobile-menu-button][aria-controls="${target.id}"], #menu-btn[aria-controls="${target.id}"]`
            );
        }

        function targets() {
            const explicit = Array.from(
                document.querySelectorAll('[data-docs-mobile-menu-target]')
            ).map(resolve);

            const toc = resolve(document.getElementById('toc'));

            if (toc && !explicit.includes(toc)) {
                explicit.push(toc);
            }

            return Array.from(new Set(explicit));
        }

        function stateKey(target) {
            const id = target?.id || 'drawer';
            const path = window.location.pathname || '/';

            return `${storagePrefix}${path}#${id}`;
        }

        function readStoredState(target) {
            try {
                const value = localStorage.getItem(stateKey(target));

                if (value === 'open') return true;
                if (value === 'closed') return false;
            } catch (_) {}

            return null;
        }

        function writeStoredState(target, isOpen) {
            if (!target || !isMobile()) return;

            try {
                localStorage.setItem(
                    stateKey(target),
                    isOpen ? 'open' : 'closed'
                );
            } catch (_) {}
        }

        function shouldOpenOnDesktop(target) {
            if (!target) return false;

            if (target.dataset.docsMobileMenuDesktopOpen === 'true') {
                return true;
            }

            // a drawer that says it stays closed on desktop does, whatever its id
            // (a modal opened by mistake makes the whole page inert)
            if (target.dataset.docsMobileMenuDesktopOpen === 'false') {
                return false;
            }

            return target.id === 'toc';
        }

        function defaultMobileOpen(target) {
            if (!target) return false;

            return target.dataset.docsMobileMenuMobileDefaultOpen === 'true';
        }

        function isDialog(target) {
            return typeof HTMLDialogElement !== 'undefined' && target instanceof HTMLDialogElement;
        }

        function preferredMobileOpen(target) {
            // a modal drawer never reopens by itself on load
            if (isDialog(target)) return false;

            const stored = readStoredState(target);

            if (stored !== null) {
                return stored;
            }

            return defaultMobileOpen(target);
        }

        function setOpen(target, isOpen, options = {}) {
            if (!target) return;

            const open = Boolean(isOpen);

            if (isDialog(target)) {
                // the dialog's own state; its `close` event syncs the rest
                if (open && !target.open) target.showModal();
                if (!open && target.open) target.close();
            } else {
                target.setAttribute('aria-hidden', open ? 'false' : 'true');
            }

            target.classList.toggle('open', open);
            target.classList.toggle('is-open', open);

            const button = buttonForTarget(target);

            if (button) {
                button.classList.toggle('open', open && isMobile());
                button.setAttribute('aria-expanded', open && isMobile() ? 'true' : 'false');
            }

            if (options.persist !== false) {
                writeStoredState(target, open);
            }
        }

        function closeTarget(target) {
            setOpen(target, false);
        }

        function closeAll() {
            for (const target of targets()) {
                if (!isMobile() && shouldOpenOnDesktop(target)) {
                    setOpen(target, true, { persist: false });
                } else {
                    setOpen(target, false);
                }
            }
        }

        function syncButtons() {
            for (const button of buttons()) {
                const target = targetFor(button);
                const hasTarget = Boolean(target);

                // the button controls what it opens: the drawer, not its sidebar
                if (target?.id && button.getAttribute('aria-controls') !== target.id) {
                    button.setAttribute('aria-controls', target.id);
                }
                const shouldShow = hasTarget && isMobile();

                button.toggleAttribute('hidden', !shouldShow);
                button.setAttribute('aria-hidden', shouldShow ? 'false' : 'true');

                if (!shouldShow) {
                    button.classList.remove('open');
                    button.setAttribute('aria-expanded', 'false');
                }
            }
        }

        function sync() {
            syncButtons();

            for (const target of targets()) {
                if (isMobile()) {
                    setOpen(
                        target,
                        preferredMobileOpen(target),
                        { persist: false }
                    );
                } else if (shouldOpenOnDesktop(target)) {
                    setOpen(target, true, { persist: false });
                } else {
                    setOpen(target, false, { persist: false });
                }
            }
        }

        function toggleFromButton(button) {
            const target = targetFor(button);

            if (!target) return;

            setOpen(
                target,
                isDialog(target) ? !target.open : !target.classList.contains('open')
            );
        }

        /// Esc, a click outside or the close button close a dialog drawer;
        /// its button then shows closed and takes the focus back.
        function bindDialogs() {
            for (const target of targets()) {
                if (!isDialog(target) || target.dataset.docsMobileMenuBound) continue;
                target.dataset.docsMobileMenuBound = '';

                target.addEventListener('close', () => {
                    setOpen(target, false);
                    // a link closed it: focus goes where the link leads
                    if (target.dataset.docsMobileMenuClosedByLink !== undefined) {
                        delete target.dataset.docsMobileMenuClosedByLink;
                        return;
                    }
                    const button = buttonForTarget(target);
                    if (button && !button.hidden) button.focus();
                });

                target.addEventListener('click', (event) => {
                    if (event.target.closest?.('[data-docs-mobile-menu-close]')) {
                        target.close();
                        return;
                    }
                    if (event.target !== target) return;
                    const box = target.getBoundingClientRect();
                    const outside = event.clientX < box.left || event.clientX > box.right
                        || event.clientY < box.top || event.clientY > box.bottom;
                    if (outside) target.close();
                });
            }
        }

        function bind() {
            document.addEventListener('click', (event) => {
                const button = event.target.closest?.('[data-docs-mobile-menu-button], #menu-btn');

                if (button) {
                    event.preventDefault();
                    toggleFromButton(button);
                    return;
                }

                const targetLink = event.target.closest?.('[data-docs-mobile-menu-target] a, #toc a');

                if (targetLink && isMobile()) {
                    const target = resolve(targetLink.closest?.('[data-docs-mobile-menu-target], #toc'));
                    if (isDialog(target) && target.open) target.dataset.docsMobileMenuClosedByLink = '';
                    closeTarget(target);
                }
            }, true);

            document.addEventListener('keydown', (event) => {
                if (event.key === 'Escape') {
                    closeAll();
                }
            });

            window.addEventListener('resize', sync);
        }

        function init() {
            bind();
            bindDialogs();
            sync();
        }

        window.docsMobileTOC = {
            initialized: true,
            init,
            sync,
            close: closeAll,
            toggle() {
                const first = buttons()[0];

                if (first) {
                    toggleFromButton(first);
                }
            }
        };

        if (document.readyState === 'loading') {
            document.addEventListener('DOMContentLoaded', init);
        } else {
            init();
        }
    })();
    """#
}
