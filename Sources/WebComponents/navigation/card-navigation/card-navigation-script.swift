import JS

extension CardNavigation {
    public var scripts: [JSScript] {
        [JSSource(Self.script).as_inline_script()] + (notifications == nil ? [] : [JSSource(Self.notificationsScript).as_inline_script()]) + (appearance.toggle().map { [$0.script] } ?? [])
    }

    /// "Meer" opens and closes its panel (outside click and Escape close
    /// it). The menu sheet becomes a manual popover so its close can be
    /// animated in every browser: the close button, a followed link, a
    /// backdrop click and Escape slide it out (`data-closing`), then hide it.
    /// Without the script it is a plain auto popover that closes at once.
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
  // the account: the initials open their menu (outside click and Escape
  // close it); the site's session check calls cardNavAccount
  document.querySelectorAll('[data-card-nav="account"]').forEach((button) => {
    const menu = document.getElementById(button.getAttribute('aria-controls'));
    if (!menu) return;
    const isOpen = () => button.getAttribute('aria-expanded') === 'true';
    const close = (focus) => {
      if (!isOpen()) return;
      button.setAttribute('aria-expanded', 'false');
      menu.classList.remove('is-open');
      if (focus) button.focus();
    };
    button.addEventListener('click', () => {
      if (isOpen()) { close(false); return; }
      button.setAttribute('aria-expanded', 'true');
      menu.classList.add('is-open');
    });
    document.addEventListener('click', (e) => {
      if (isOpen() && !menu.contains(e.target) && !button.contains(e.target)) close(false);
    }, true);
    document.addEventListener('keydown', (e) => { if (e.key === 'Escape') close(true); });
  });
  window.cardNavAccount = (person) => {
    document.querySelectorAll('[data-card-nav-account]').forEach((node) => {
      node.setAttribute('data-card-nav-account', person ? 'signed-in' : 'signed-out');
    });
    document.querySelectorAll('[data-card-nav-initials]').forEach((node) => { node.textContent = person ? person.initials : ''; });
    document.querySelectorAll('[data-card-nav-name]').forEach((node) => { node.textContent = person ? person.name : ''; });
  };
  document.querySelectorAll('[data-card-nav="sign-out"]').forEach((button) => {
    button.addEventListener('click', () => document.dispatchEvent(new CustomEvent('card-nav:sign-out')));
  });
  const still = matchMedia('(prefers-reduced-motion: reduce)');
  document.querySelectorAll('[data-card-nav="menu"]').forEach((sheet) => {
    let timer = 0;
    const isOpen = () => sheet.matches(':popover-open');
    const finish = () => {
      clearTimeout(timer);
      sheet.removeAttribute('data-closing');
      if (isOpen()) sheet.hidePopover();
    };
    const close = () => {
      if (!isOpen() || sheet.hasAttribute('data-closing')) return;
      if (still.matches) { finish(); return; }
      sheet.setAttribute('data-closing', '');
      const seconds = parseFloat(getComputedStyle(sheet).transitionDuration) || 0;
      timer = setTimeout(finish, seconds * 1000 + 80);
    };
    sheet.setAttribute('popover', 'manual');
    sheet.addEventListener('transitionend', (e) => {
      if (e.target === sheet && e.propertyName === 'translate' && sheet.hasAttribute('data-closing')) finish();
    });
    sheet.addEventListener('toggle', (e) => {
      if (e.newState === 'closed') { clearTimeout(timer); sheet.removeAttribute('data-closing'); }
    });
    sheet.addEventListener('click', (e) => {
      const target = e.target instanceof Element ? e.target : null;
      if (!target) return;
      if (target === sheet) {
        const r = sheet.getBoundingClientRect();
        if (e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom) close();
        return;
      }
      if (target.closest('[popovertargetaction="hide"]')) { e.preventDefault(); close(); return; }
      if (target.closest('a[href]')) close();
    });
    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape' && isOpen()) { e.preventDefault(); close(); }
    });
  });
})();
"""#
}
