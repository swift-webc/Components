import CSS

public extension DocsSite {
    /// Docs' own variables (`--background-color`, `--surface-color`, …)
    /// on the theme's roles, so every docs component and figure written
    /// against them follows the site's theme, light and dark, until each
    /// reads the roles itself.
    static var themeBridge: CSSStyleSheet {
        CSSStyleSheet(rules: [
            themedRule(
                ":root, [data-tone]",
                """
                --background-color: var(--wc-color-surface);
                --text-color: var(--wc-color-text);
                --muted-text-color: var(--wc-color-text-muted);
                --muted-text: var(--wc-color-text-muted);
                --border-color: var(--wc-color-border-subtle);
                --link-color: var(--wc-color-link);
                --header-bg-color: color-mix(in oklab, var(--wc-color-surface) 86%, transparent);
                --surface-color: var(--wc-color-surface-raised);
                --surface-soft-color: var(--wc-color-surface-soft);
                --code-bg-color: var(--wc-color-surface-soft);
                --hover-bg-color: color-mix(in oklab, var(--wc-color-text) 6%, transparent);
                --hover-text-color: var(--wc-color-text);
                --submenu-bg-color: var(--wc-color-surface-raised);
                --success: var(--wc-color-success);
                --warning: var(--wc-color-warning);
                --danger: var(--wc-color-danger);
                --project-hub-surface: var(--wc-color-surface-raised);
                --project-hub-soft: var(--wc-color-surface-soft);
                --project-hub-border: var(--wc-color-border-subtle);
                --project-hub-text: var(--wc-color-text);
                --project-hub-muted: var(--wc-color-text-muted);
                --hub-surface: var(--wc-color-surface-raised);
                --hub-surface-soft: var(--wc-color-surface-soft);
                --hub-border: var(--wc-color-border-subtle);
                --hub-text: var(--wc-color-text);
                --hub-muted: var(--wc-color-text-muted);
                --hub-shadow: var(--wc-shadow-medium)
                """
            ),
            themedRule(
                "html, body",
                """
                background: var(--wc-color-surface);
                color: var(--wc-color-text);
                font-family: var(--wc-font-body)
                """
            ),
            themedRule("code, pre, kbd, samp", "font-family: var(--wc-font-mono)"),
        ])
    }
}
