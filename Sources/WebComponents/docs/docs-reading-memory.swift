import JS

/// Where the reader stopped, kept in the browser (`localStorage`, one key
/// per site): a chapter page with `ContentsRail` records its title, the
/// topic in view and how far down it is; `DocsHome` offers it back as
/// "continue". Nothing leaves the browser. A chapter read to the end is
/// forgotten, so the home only offers what is unfinished.
public struct DocsReadingMemory: Sendable {
    public let key: String

    public init(
        key: String
    ) {
        self.key = key
    }

    /// On a chapter page: record the place as the reader scrolls, and on
    /// leaving the page.
    public var recordScript: JSScript {
        JSSource(Self.recordSource.replacingOccurrences(of: "__KEY__", with: Self.quoted(key))).as_inline_script()
    }

    static func quoted(
        _ key: String
    ) -> String {
        "'" + key.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "'", with: "\\'") + "'"
    }

    static let recordSource = #"""
    (() => {
      const key = __KEY__;
      const rail = document.querySelector('[data-contents]');
      if (!rail || !window.localStorage) return;
      const heading = document.querySelector('main h1, h1');
      const title = (heading ? heading.textContent : document.title).trim();
      let last = 0;
      const save = () => {
        const max = document.documentElement.scrollHeight - innerHeight;
        const read = max > 0 ? Math.min(1, Math.max(0, scrollY / max)) : 1;
        try {
          if (read > 0.97) { localStorage.removeItem(key); return; }
          if (read < 0.03) return;
          const current = rail.querySelector('[data-contents-target][aria-current]');
          const now = rail.querySelector('[data-contents-now]');
          localStorage.setItem(key, JSON.stringify({
            href: location.pathname,
            title,
            section: now ? now.textContent.trim() : '',
            target: current ? current.dataset.contentsTarget : '',
            read: Math.round(read * 100) / 100,
            at: Date.now(),
          }));
        } catch (_) {}
      };
      addEventListener('scroll', () => {
        const time = Date.now();
        if (time - last < 1000) return;
        last = time;
        save();
      }, { passive: true });
      addEventListener('pagehide', save);
    })();
    """#

    /// On the home: the stored place, into the `continue` card (which
    /// then takes the featured card's place); nothing when there is none
    /// or it is this page.
    static let readSource = #"""
    (() => {
      const card = document.querySelector('[data-docs-continue]');
      if (!card || !window.localStorage) return;
      let place = null;
      try { place = JSON.parse(localStorage.getItem(card.dataset.docsContinue) || 'null'); } catch (_) {}
      if (!place || !place.href || place.href === location.pathname) return;
      card.setAttribute('href', place.href + (place.target ? '#' + place.target : ''));
      card.querySelector('[data-docs-continue-title]').textContent = place.title || '';
      const section = card.querySelector('[data-docs-continue-section]');
      section.textContent = place.section || '';
      section.hidden = !place.section;
      const read = card.querySelector('[data-docs-continue-read]');
      read.textContent = read.dataset.template.replace('{percent}', Math.round((place.read || 0) * 100));
      card.hidden = false;
      const featured = document.querySelector('[data-docs-featured]');
      if (featured) featured.hidden = true;
    })();
    """#
}
