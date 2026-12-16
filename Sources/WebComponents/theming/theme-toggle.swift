import CSS
import Constructors
import DSL
import Foundation
import HTML
import JS

/// System, light or dark: the page's scheme, chosen by the reader and
/// kept per site (`localStorage`). It sets `data-theme` on `<html>`, which
/// `CSSTheme.toggledStyleSheet` (and `styleSheet`) answer to.
///
/// The head script (`headScript`, in `nodes.head`) applies the stored
/// choice before the first paint, so the page never flashes the other
/// scheme. "System" is resolved by script and followed when the system
/// changes. Without script the page stays in `fallback`.
public struct ThemeToggle: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-theme-toggle"

    public enum Token: String, CaseIterable, Sendable {
        case inset
        case layer
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .inset: return .literal("14px")
        case .layer: return .role(.layer(.sticky))
        }
    }

    public enum Mode: String, Sendable, CaseIterable {
        case system
        case light
        case dark
    }

    public enum Placement: Sendable {
        /// Where it is written.
        case inline
        /// Fixed at the bottom left of the viewport.
        case floating
    }

    public struct Labels: Sendable {
        public var group: String
        public var system: String
        public var light: String
        public var dark: String

        public init(
            group: String,
            system: String,
            light: String,
            dark: String
        ) {
            self.group = group
            self.system = system
            self.light = light
            self.dark = dark
        }

        public static let dutch = Labels(group: "Weergave", system: "Systeem", light: "Licht", dark: "Donker")
        public static let english = Labels(group: "Appearance", system: "System", light: "Light", dark: "Dark")

        func label(
            _ mode: Mode
        ) -> String {
            switch mode {
            case .system: return system
            case .light: return light
            case .dark: return dark
            }
        }
    }

    /// The `localStorage` key: one per site, shared by its pages.
    public let key: String
    /// The mode before the reader chooses.
    public let initial: Mode
    public let placement: Placement
    public let labels: Labels
    /// The group's name shown before the options ("Weergave"), as in a
    /// footer or a menu; otherwise it is only the accessible name.
    public let showsLabel: Bool
    /// Icons (half-filled circle, sun, moon) instead of the words; the
    /// words stay each option's accessible name and tooltip.
    public let icons: Bool

    public init(
        key: String = "wc-theme",
        initial: Mode = .system,
        placement: Placement = .floating,
        labels: Labels = .dutch,
        showsLabel: Bool = false,
        icons: Bool = false
    ) {
        self.icons = icons
        self.key = key
        self.initial = initial
        self.placement = placement
        self.labels = labels
        self.showsLabel = showsLabel
    }

    public var nodes: ReusableComponentNodes {
        ReusableComponentNodes(
            head: [headScript],
            body: [node()],
            stylesheets: sheets,
            scripts: [script]
        )
    }

    public func node() -> any HTMLNode {
        let s = Self.selectors
        var classes = [s.root]
        if placement == .floating { classes.append(s.modifier("floating")) }
        if showsLabel { classes.append(s.modifier("labeled")) }
        var attrs = HTMLAttribute.class(classes)
        attrs.merge(["data-theme-toggle": ""])

        return HTML.div(attrs) {
            if showsLabel {
                ThemeLabel(labels.group).nodes.body[0]
            }
            SegmentedSwitch(
                label: labels.group,
                options: Mode.allCases.map { mode in
                    .init(labels.label(mode), current: mode == initial, value: mode.rawValue, icon: icons ? Self.icon(mode) : nil)
                }
            ).nodes.body[0]
        }
    }

    /// 16px glyphs in the text colour.
    static func icon(
        _ mode: Mode
    ) -> String {
        let open = #"<svg viewBox="0 0 16 16" aria-hidden="true" focusable="false" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round">"#
        switch mode {
        case .system:
            return open + #"<circle cx="8" cy="8" r="5.75"/><path d="M8 2.25a5.75 5.75 0 0 1 0 11.5z" fill="currentColor" stroke="none"/></svg>"#
        case .light:
            return open + #"<circle cx="8" cy="8" r="3"/><path d="M8 1.5v1.5M8 13v1.5M1.5 8H3M13 8h1.5M3.4 3.4l1.06 1.06M11.54 11.54l1.06 1.06M3.4 12.6l1.06-1.06M11.54 4.46l1.06-1.06"/></svg>"#
        case .dark:
            return open + #"<path d="M13.25 9.6A5.5 5.5 0 0 1 6.4 2.75a5.5 5.5 0 1 0 6.85 6.85z"/></svg>"#
        }
    }

    public var sheets: [CSSStyleSheet] {
        [SegmentedSwitch.css(), ThemeLabel.css(), Self.css()]
    }

    /// `"wc-theme"`, `"light"`: as JS string literals.
    private var arguments: String {
        Self.literal(key) + ", " + Self.literal(initial.rawValue)
    }

    /// Runs in `<head>`: the stored mode (or `initial`) onto `<html>`.
    public var headScript: any HTMLNode {
        HTML.raw("<script>" + Self.apply + "(" + arguments + ");</script>")
    }

    /// Runs after the page: the buttons, and following the system.
    public var script: JSScript {
        JSSource(Self.apply + "(" + arguments + ", true);").as_inline_script()
    }

    /// One function for both: resolve and set the mode; with `bind`, wire
    /// every toggle on the page and follow system changes.
    static let apply = """
        (function (key, initial, bind) {
          var root = document.documentElement;
          var query = window.matchMedia ? window.matchMedia("(prefers-color-scheme: dark)") : null;
          var modes = ["system", "light", "dark"];
          function stored() { try { return localStorage.getItem(key); } catch (e) { return null; } }
          function set(mode) {
            if (modes.indexOf(mode) < 0) mode = initial;
            root.setAttribute("data-theme-mode", mode);
            root.setAttribute("data-theme", mode === "system" ? (query && query.matches ? "dark" : "light") : mode);
            var buttons = document.querySelectorAll("[data-theme-toggle] [data-value]");
            for (var i = 0; i < buttons.length; i++) buttons[i].setAttribute("aria-pressed", String(buttons[i].getAttribute("data-value") === mode));
          }
          set(stored());
          // every toggle on the page shares one binding, however many scripts include it
          if (!bind || window.__wcThemeToggle) return;
          window.__wcThemeToggle = true;
          document.addEventListener("click", function (event) {
            var button = event.target.closest && event.target.closest("[data-theme-toggle] [data-value]");
            if (!button) return;
            var mode = button.getAttribute("data-value");
            try { localStorage.setItem(key, mode); } catch (e) {}
            set(mode);
          });
          if (query && query.addEventListener) query.addEventListener("change", function () {
            if (root.getAttribute("data-theme-mode") === "system") set("system");
          });
          // paper is light: print (and save as PDF) in the light scheme, then restore
          var printed = null;
          window.addEventListener("beforeprint", function () {
            printed = root.getAttribute("data-theme");
            root.setAttribute("data-theme", "light");
          });
          window.addEventListener("afterprint", function () {
            if (printed) root.setAttribute("data-theme", printed);
            printed = null;
          });
        })
        """

    private static func literal(
        _ text: String
    ) -> String {
        "\"" + text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"").replacingOccurrences(of: "<", with: "\\u003c") + "\""
    }

    public static func css() -> CSSStyleSheet {
        let floating = "." + selectors.modifier("floating").rawValue

        let labeled = "." + selectors.modifier("labeled").rawValue

        return CSSStyleSheet(
            rules: [
                CSS.rule(
                    labeled,
                    themed("display", "inline-flex"),
                    themed("flex-wrap", "wrap"),
                    themed("align-items", "center"),
                    themed("gap", CSSTheme.value(.space(.s)).description)
                ),
                CSS.rule(
                    floating,
                    themed("position", "fixed"),
                    themed("left", token(.inset)),
                    themed("bottom", "calc(" + token(.inset) + " + env(safe-area-inset-bottom, 0px))"),
                    themed("z-index", token(.layer)),
                    themed(SegmentedSwitch.variable(.lift), CSSTheme.value(.shadow(.high)).description)
                ),
            ],
            media: [
                // phones: above a control in the other bottom corner
                CSSMedia(
                    query: "(max-width: 640px)",
                    rules: [
                        CSS.rule(floating, themed("bottom", "calc(" + token(.inset) + " + 56px + env(safe-area-inset-bottom, 0px))")),
                    ]
                ),
            ]
        )
    }
}
