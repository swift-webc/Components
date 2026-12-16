import JS

/// How far the reader is in a chapter, for the chrome to show:
/// `--docs-read` (0…1) on `<html>` for a progress line,
/// `data-docs-scrolled` on `<html>` once the hero is out of view, and the
/// chapter with the minutes left ("Kern · nog 4 min") in every
/// `[data-docs-reading-now]`. It reads the hero's `data-docs-reading-*`
/// (`DocsScrollDocument` writes them); without a hero it does nothing.
public enum DocsReadingProgressScript {
    public static var script: JSScript {
        JSSource(source).as_inline_script()
    }

    static let source = #"""
    (() => {
        if (window.__docsReadingProgress) return;
        window.__docsReadingProgress = true;

        function init() {
            const root = document.documentElement;
            const hero = document.querySelector('[data-docs-reading-hero]');
            const body = hero && (hero.closest('[data-wc-docs-scroll-document]') || hero.parentElement);
            if (!hero || !body) return;

            const title = hero.dataset.docsReadingTitle || '';
            const minutes = Number(hero.dataset.docsReadingMinutes || 0);
            const template = hero.dataset.docsReadingLeft || '{n} min';
            let frame = 0;

            function update() {
                frame = 0;
                const box = body.getBoundingClientRect();
                const span = Math.max(1, box.height - window.innerHeight);
                const read = Math.min(1, Math.max(0, -box.top / span));
                root.style.setProperty('--docs-read', read.toFixed(4));
                root.toggleAttribute('data-docs-scrolled', hero.getBoundingClientRect().bottom < 72);

                const left = Math.max(1, Math.ceil(minutes * (1 - read)));
                const text = title + ' · ' + template.replace('{n}', String(left));
                document.querySelectorAll('[data-docs-reading-now]').forEach((node) => {
                    if (node.textContent !== text) node.textContent = text;
                });
            }

            function schedule() {
                if (!frame) frame = requestAnimationFrame(update);
            }

            window.addEventListener('scroll', schedule, { passive: true });
            window.addEventListener('resize', schedule);
            update();
        }

        if (document.readyState === 'loading') {
            document.addEventListener('DOMContentLoaded', init);
        } else {
            init();
        }
    })();
    """#
}
