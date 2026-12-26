import Constructors
import CSS
import DSL

public extension Site.Inspection {
    /// The inspector in `tokens`' colours and `scheme`: a site hands it its
    /// theme (`language.tokens()`). `.system` follows the reader's system,
    /// whatever scheme the site's own pages use.
    /// `presets`: per page, the states to open it in (the site's; see
    /// `Preset`).
    static func themed(
        _ tokens: Theme.Tokens = .standard,
        scheme: ThemeToggle.Mode = .system,
        presets: @escaping @Sendable (Site.Page) -> [Preset] = { _ in [] }
    ) -> Self {
        let appearance = BuildInspector.Appearance(tokens: tokens, scheme: scheme)
        return .init(
            panel: { report, page in
                [BuildInspector.panel(report, current: page, presets: presets(page))]
            },
            page: { report in
                BuildInspector.page(report)
            },
            stylesheet: BuildInspector.stylesheet(appearance),
            script: BuildInspector.script,
            earlyScript: BuildInspector.runtime
        )
    }
}

extension BuildInspector {
    /// The inspector's look: a theme's colour roles and the scheme to show
    /// them in.
    struct Appearance {
        let tokens: Theme.Tokens
        let scheme: ThemeToggle.Mode
    }

    /// The inspector's colours as `--wci-*` properties on its own roots,
    /// read from the theme's roles: `light-dark()` under `color-scheme:
    /// light dark` for `.system`, one scheme's values otherwise. Status
    /// tints mix their colour into the panel's surface, so they follow too.
    static func palette(
        _ appearance: Appearance
    ) -> CSSRule {
        let roles: [(String, Theme.Tokens.Color)] = [
            ("ink", .text),
            ("muted", .text_muted),
            ("line", .border),
            ("divider", .border_subtle),
            ("soft", .surface_soft),
            ("surface", .surface_raised),
            ("page", .surface),
            ("link", .link),
            ("accent", .accent),
            ("info", .info),
            ("failed", .danger),
            ("warning", .warning),
            ("passed", .success),
        ]
        let standard = Theme.Tokens.standard
        func light(_ role: Theme.Tokens.Color) -> String {
            (appearance.tokens.colors[role] ?? standard.colors[role])?.hex ?? "CanvasText"
        }
        // a theme without a dark scheme borrows the standard one's
        func dark(_ role: Theme.Tokens.Color) -> String {
            let own = appearance.tokens.darkColors.isEmpty ? nil : appearance.tokens.darkColors[role] ?? appearance.tokens.colors[role]
            return (own ?? standard.darkColors[role] ?? standard.colors[role])?.hex ?? "CanvasText"
        }

        var declarations: [CSSDeclaration] = []
        switch appearance.scheme {
        case .system:
            declarations.append(CSS.decl("color-scheme", "light dark"))
            for (name, role) in roles {
                declarations.append(CSS.decl("--wci-\(name)", .raw("light-dark(\(light(role)), \(dark(role)))")))
            }
        case .light:
            declarations.append(CSS.decl("color-scheme", "light"))
            for (name, role) in roles {
                declarations.append(CSS.decl("--wci-\(name)", .raw(light(role))))
            }
        case .dark:
            declarations.append(CSS.decl("color-scheme", "dark"))
            for (name, role) in roles {
                declarations.append(CSS.decl("--wci-\(name)", .raw(dark(role))))
            }
        }
        for tone in ["failed", "warning", "passed", "info", "accent"] {
            declarations.append(CSS.decl("--wci-\(tone)-soft", "color-mix(in srgb, var(--wci-\(tone)) 15%, var(--wci-surface))"))
        }
        declarations.append(CSS.decl("--wci-quiet", "color-mix(in srgb, var(--wci-muted) 55%, var(--wci-surface))"))
        declarations.append(CSS.decl("--wci-on-tone", "var(--wci-surface)"))
        return CSS.rule(".wc-inspector, .wc-inspector-document", declarations)
    }
}
