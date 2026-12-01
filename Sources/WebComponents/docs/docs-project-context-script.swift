import Constructors
import JS

public struct DocsProjectContextNavScript: ReusableComponent {
    public init() {}

    public var nodes: ReusableComponentNodes {
        .init(
            scripts: [
                JSSource(Self.source).as_inline_script()
            ]
        )
    }

    /// Places the projects popover under its button; opening, Esc and
    /// light dismiss are the popover's own.
    private static let source = #"""
    (() => {
        if (window.wcDocsProjectContextNav?.initialized) return;

        const menuSelector = '[data-docs-project-menu]';

        function buttonFor(menu) {
            return menu.id ? document.querySelector(`[popovertarget="${menu.id}"]`) : null;
        }

        function place(menu) {
            const button = buttonFor(menu);
            if (!button) return;

            const box = button.getBoundingClientRect();
            menu.style.top = `${Math.round(box.bottom)}px`;
            menu.style.right = `${Math.max(8, Math.round(window.innerWidth - box.right))}px`;
        }

        function openMenus() {
            return Array.from(document.querySelectorAll(menuSelector))
                .filter((menu) => menu.matches(':popover-open'));
        }

        function init() {
            document.querySelectorAll(menuSelector).forEach((menu) => {
                menu.addEventListener('beforetoggle', (event) => {
                    if (event.newState === 'open') place(menu);
                });
            });

            const update = () => openMenus().forEach(place);
            window.addEventListener('resize', update);
            window.addEventListener('scroll', update, { passive: true });
        }

        window.wcDocsProjectContextNav = {
            initialized: true,
            init
        };

        if (document.readyState === 'loading') {
            document.addEventListener('DOMContentLoaded', init);
        } else {
            init();
        }
    })();
    """#
}
