import Constructors
import CSS
import HTML
import JS

public struct DocsThemeToggle: SelectableComponent {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-docs-theme-toggle"

    public let id: String
    public let lexicon: DocsLexicon
    public let labelStyle: DocsThemeToggleLabelStyle
    public let includeStyles: Bool
    public let includeScript: Bool

    public init(
        id: String = "dark-mode-toggle",
        lexicon: DocsLexicon = .english,
        labelStyle: DocsThemeToggleLabelStyle? = nil,
        includeStyles: Bool = true,
        includeScript: Bool = true
    ) {
        self.id = id
        self.lexicon = lexicon
        self.labelStyle = labelStyle ?? lexicon.themeToggleLabelStyle
        self.includeStyles = includeStyles
        self.includeScript = includeScript
    }

    /// One fixed name (`themeToggleLabel`) with `aria-pressed` for dark
    /// mode; the symbols swap by CSS (`:root.dark-mode`), words stay put.
    public var nodes: ReusableComponentNodes {
        let block = Self.block
        var attributes: HTMLAttribute = [
            "id": id,
            "class": block,
            "type": "button",
            "aria-pressed": "false",
            "data-docs-theme-toggle": "",
            "data-docs-theme-label-style": labelStyle.rawValue,
        ]
        if labelStyle == .symbols {
            attributes.merge(["aria-label": lexicon.themeToggleLabel])
        }

        return .body(
            [
                HTML.button(attributes) {
                    switch labelStyle {
                    case .symbols:
                        HTML.span(["class": "\(block)__symbol \(block)__symbol--dark", "aria-hidden": "true"]) {
                            HTML.text(lexicon.darkModeSymbol)
                        }
                        HTML.span(["class": "\(block)__symbol \(block)__symbol--light", "aria-hidden": "true"]) {
                            HTML.text(lexicon.lightModeSymbol)
                        }
                    case .words:
                        HTML.text(lexicon.themeToggleLabel)
                    }
                }
            ],
            stylesheets: includeStyles ? [Self.stylesheet()] : [],
            scripts: includeScript ? DocsThemeScript().nodes.scripts : []
        )
    }

    public static func stylesheet() -> CSSStyleSheet {
        CSSStyleSheet(
            rules: [
                // native controls and scrollbars follow the page's theme
                CSS.rule(
                    ":root",
                    CSS.decl("color-scheme", "light")
                ),

                CSS.rule(
                    ":root.dark-mode",
                    CSS.decl("color-scheme", "dark")
                ),

                CSS.rule(
                    ".\(block)",
                    CSS.decl("appearance", "none"),
                    CSS.decl("display", "inline-flex"),
                    CSS.decl("align-items", "center"),
                    CSS.decl("justify-content", "center"),
                    CSS.decl("min-width", "2.25rem"),
                    CSS.decl("border", "1px solid var(--wc-color-border-subtle, var(--border-color))"),
                    CSS.decl("border-radius", "999px"),
                    CSS.decl("background", "transparent"),
                    CSS.decl("color", "var(--wc-color-text, var(--text-color))"),
                    CSS.decl("padding", ".42rem .72rem"),
                    CSS.decl("font", "inherit"),
                    CSS.decl("font-size", ".92rem"),
                    CSS.decl("font-variant-emoji", "text"),
                    CSS.decl("line-height", "1"),
                    CSS.decl("cursor", "pointer")
                ),

                CSS.rule(
                    ".\(block)[data-docs-theme-label-style=\"words\"]",
                    CSS.decl("font-size", ".82rem")
                ),

                CSS.rule(
                    ".\(block):hover",
                    CSS.decl("background", "color-mix(in srgb, var(--wc-color-text, var(--text-color)) 8%, transparent)")
                ),

                CSS.rule(
                    ".\(block)[data-docs-theme-label-style=\"words\"][aria-pressed=\"true\"]",
                    CSS.decl("background", "color-mix(in srgb, var(--wc-color-text, var(--text-color)) 12%, transparent)")
                ),

                // the symbol shows the mode a press switches to
                CSS.rule(
                    ".\(block)__symbol--light, :root.dark-mode .\(block)__symbol--dark",
                    CSS.decl("display", "none")
                ),

                CSS.rule(
                    ":root.dark-mode .\(block)__symbol--light",
                    CSS.decl("display", "inline")
                )
            ]
        )
    }
}

/// The theme toggle's behaviour. The stored choice (`theme` in
/// localStorage) wins; without one the page follows the OS
/// (`prefers-color-scheme`), also when that changes. `head` holds what must
/// run before the page paints: the `color-scheme` meta and a tiny
/// synchronous script that sets `dark-mode` and `data-theme` on `<html>`
/// (the class for docs' own rules, the attribute for the theme's).
public struct DocsThemeScript: ReusableComponent {
    public init() {}

    public var nodes: ReusableComponentNodes {
        .init(
            head: Self.head,
            scripts: [
                JSSource(Self.source).as_inline_script()
            ]
        )
    }

    /// For the document's `<head>`, before the stylesheets.
    public static var head: HTMLFragment {
        [
            HTML.meta(["name": "color-scheme", "content": "light dark"]),
            HTML.el(.script) {
                HTMLRaw(headSource)
            },
        ]
    }

    static let headSource = #"(()=>{let t=null;try{t=localStorage.getItem('theme')}catch(_){}if(t!=='dark'&&t!=='light')t=matchMedia('(prefers-color-scheme: dark)').matches?'dark':'light';const r=document.documentElement;r.classList.toggle('dark-mode',t==='dark');r.dataset.theme=t})();"#

    private static let source = #"""
    (() => {
        if (window.docsTheme?.initialized) return;

        const storageKey = 'theme';

        function buttons() {
            return Array.from(
                document.querySelectorAll('#dark-mode-toggle, [data-docs-theme-toggle]')
            );
        }

        /// The name stays; only the pressed state follows the theme.
        function setButtonLabels(isDark) {
            buttons().forEach((button) => {
                button.setAttribute('aria-pressed', isDark ? 'true' : 'false');
                button.dataset.docsThemeCurrent = isDark ? 'dark' : 'light';
            });
        }

        const systemDark = window.matchMedia('(prefers-color-scheme: dark)');

        function stored() {
            try {
                const value = localStorage.getItem(storageKey);
                return value === 'dark' || value === 'light' ? value : null;
            } catch (_) {
                return null;
            }
        }

        /// Shows `theme`; `persist` stores it as the visitor's choice.
        function apply(theme, persist = true) {
            const isDark = theme === 'dark';

            document.documentElement.classList.toggle('dark-mode', isDark);
            // the theme's roles (`--wc-*`) switch on `data-theme`
            document.documentElement.dataset.theme = isDark ? 'dark' : 'light';
            if (persist) {
                try { localStorage.setItem(storageKey, isDark ? 'dark' : 'light'); } catch (_) {}
            }
            setButtonLabels(isDark);
        }

        function current() {
            return document.documentElement.classList.contains('dark-mode') ? 'dark' : 'light';
        }

        function toggle() {
            apply(current() === 'dark' ? 'light' : 'dark');
        }

        function init() {
            apply(stored() || (systemDark.matches ? 'dark' : 'light'), false);

            systemDark.addEventListener?.('change', (event) => {
                if (!stored()) apply(event.matches ? 'dark' : 'light', false);
            });

            // paper is light: print (and save as PDF) in the light scheme, then restore
            let beforePrint = null;
            window.addEventListener('beforeprint', () => {
                beforePrint = current();
                apply('light', false);
            });
            window.addEventListener('afterprint', () => {
                if (beforePrint) apply(beforePrint, false);
                beforePrint = null;
            });

            document.addEventListener('click', (event) => {
                const button = event.target.closest?.('#dark-mode-toggle, [data-docs-theme-toggle]');
                if (!button) return;

                event.preventDefault();
                toggle();
            }, true);
        }

        window.docsTheme = {
            initialized: true,
            init,
            apply,
            toggle,
            current
        };

        if (document.readyState === 'loading') {
            document.addEventListener('DOMContentLoaded', init);
        } else {
            init();
        }
    })();
    """#
}
