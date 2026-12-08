import JS

extension CardNavigation {
    public var scripts: [JSScript] {
        [JSSource(Self.script).as_inline_script()] + (appearance.toggle().map { [$0.script] } ?? [])
    }

    /// "Meer" opens and closes its panel (outside click and Escape close
    /// it); the menu sheet closes when a link in it is followed.
    static let script = #"""
(() => {
  document.querySelectorAll('[data-card-nav="more"]').forEach((more) => {
    const panel = document.getElementById(more.getAttribute('aria-controls'));
    if (!panel) return;
    const isOpen = () => more.getAttribute('aria-expanded') === 'true';
    const close = (focus) => {
      if (!isOpen()) return;
      more.setAttribute('aria-expanded', 'false');
      panel.classList.remove('is-open');
      if (focus) more.focus();
    };
    more.addEventListener('click', () => {
      if (isOpen()) { close(false); return; }
      more.setAttribute('aria-expanded', 'true');
      panel.classList.add('is-open');
    });
    document.addEventListener('click', (e) => {
      if (isOpen() && !panel.contains(e.target) && !more.contains(e.target)) close(false);
    }, true);
    document.addEventListener('keydown', (e) => { if (e.key === 'Escape') close(true); });
  });
  document.querySelectorAll('[data-card-nav="menu"]').forEach((sheet) => {
    sheet.addEventListener('click', (e) => {
      const link = e.target instanceof Element ? e.target.closest('a[href]') : null;
      if (link && sheet.matches(':popover-open')) sheet.hidePopover();
    });
  });
})();
"""#
}
