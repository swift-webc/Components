import CSS
import Constructors
import DSL
import Foundation
import HTML
import JS

/// Chips that filter a list: "Alle" and one chip per value, each with its
/// count. Choosing one hides the items of the target that don't carry the
/// value (`data-filter-values="reactiviteit angst"`), says what is shown in
/// a live line ("10 eigenaren over reactiviteit"), and, with a parameter,
/// keeps the choice in the address (`?probleem=reactiviteit`), so a
/// filtered view can be linked to.
///
/// The target can be any container: a grid, a `SnapRail` (its row drops the
/// hidden cards). It hears `wc-filter` with the chosen value.
public struct FilterChips: SelectableComponent, ThemedComponent, Sendable {
    public enum Namespace {}
    public typealias SelectorNamespace = Namespace

    public static let block = "wc-chips"

    public enum Token: String, CaseIterable, Sendable {
        case ground
        case ink
        case edge
        case count
        case chosen_ground = "chosen-ground"
        case chosen_ink = "chosen-ink"
        case hover_edge = "hover-edge"
        case status
        case radius
        case gap
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .ground: return .role(.color(.surface_raised))
        case .ink: return .role(.color(.text))
        case .edge: return .role(.color(.border_subtle))
        case .count: return .role(.color(.text_muted))
        case .chosen_ground: return .role(.color(.brand))
        case .chosen_ink: return .role(.color(.brand_contrast))
        case .hover_edge: return .role(.color(.border))
        case .status: return .role(.color(.text_muted))
        case .radius: return .role(.radius(.pill))
        case .gap: return .role(.space(.xs))
        }
    }

    public struct Option: Sendable, Hashable {
        /// What the items carry; "" for all.
        public let value: String
        public let label: String
        public let count: Int?
        /// The live line when chosen: "10 eigenaren over reactiviteit".
        public let status: String?

        public init(
            value: String,
            label: String,
            count: Int? = nil,
            status: String? = nil
        ) {
            self.value = value
            self.label = label
            self.count = count
            self.status = status
        }
    }

    /// The group's name for assistive technology.
    public let label: String
    /// The id of the container whose items are filtered.
    public let target: String
    /// The chip that shows everything (its value is ignored: always "").
    public let all: Option
    public let options: [Option]
    /// The query parameter that keeps the choice; nil: not kept.
    public let parameter: String?

    public init(
        label: String,
        target: String,
        all: Option,
        options: [Option],
        parameter: String? = nil
    ) {
        self.label = label
        self.target = target
        self.all = Option(value: "", label: all.label, count: all.count, status: all.status)
        self.options = options
        self.parameter = parameter
    }

    /// `data-filter-values` for an item carrying `values`.
    public static func item(
        _ values: [String]
    ) -> HTMLAttribute {
        ["data-filter-values": values.joined(separator: " ")]
    }

    public static func element(
        _ name: String
    ) -> String {
        block + "__" + name
    }

    public var nodes: ReusableComponentNodes {
        .body([node()], stylesheets: [Self.css()], scripts: [Self.script])
    }

    public func node() -> any HTMLNode {
        let e = Self.element
        var attributes: HTMLAttribute = ["class": Self.block, "data-chips": "", "data-target": target]
        if let parameter {
            attributes.merge(["data-param": parameter])
        }
        return HTML.div(attributes) {
            HTML.div(["class": e("row"), "role": "group", "aria-label": label]) {
                for option in [all] + options {
                    chip(option, chosen: option.value.isEmpty)
                }
            }
            HTML.p(["class": e("status"), "aria-live": "polite"]) {
                HTML.text(all.status ?? "")
            }
        }
    }

    func chip(
        _ option: Option,
        chosen: Bool
    ) -> any HTMLNode {
        let e = Self.element
        var attributes: HTMLAttribute = ["type": "button", "class": e("chip"), "data-value": option.value, "aria-pressed": chosen ? "true" : "false"]
        if let status = option.status {
            attributes.merge(["data-status": status])
        }
        return HTML.button(attributes) {
            HTML.text(option.label)
            if let count = option.count {
                HTML.span(["class": e("count")]) { HTML.text("\(count)") }
            }
        }
    }

    public static func css() -> CSSStyleSheet {
        func e(_ name: String) -> String { "." + element(name) }
        let fast = themeValue(.duration(.fast))

        return CSSStyleSheet(
            rules: [
                themedRule("." + block, "display: grid; gap: 10px; min-width: 0"),
                themedRule(e("row"), "display: flex; flex-wrap: wrap; gap: \(token(.gap))"),
                themedRule(e("chip"), "display: inline-flex; align-items: center; gap: 8px; min-height: 40px; padding: 8px 14px; border: 1px solid \(token(.edge)); border-radius: \(token(.radius)); background: \(token(.ground)); color: \(token(.ink)); font: inherit; font-size: .92rem; font-weight: \(themeValue(.weight(.strong))); line-height: 1.2; cursor: pointer; transition: background \(fast) ease, border-color \(fast) ease, color \(fast) ease"),
                themedRule(e("chip") + ":hover", "border-color: \(token(.hover_edge))"),
                themedRule(e("chip") + ":focus-visible", "outline: var(--wc-focus-width, 2px) solid \(themeValue(.color(.focus))); outline-offset: 2px"),
                themedRule(e("chip") + "[aria-pressed=true]", "border-color: \(token(.chosen_ground)); background: \(token(.chosen_ground)); color: \(token(.chosen_ink))"),
                themedRule(e("count"), "color: \(token(.count)); font-weight: \(themeValue(.weight(.body))); font-variant-numeric: tabular-nums"),
                themedRule(e("chip") + "[aria-pressed=true] " + e("count"), "color: inherit; opacity: .8"),
                themedRule(e("status"), "margin: 0; min-height: 1.4em; color: \(token(.status)); font-size: .92rem"),
                // an item a filter hides stays hidden, whatever its own display
                themedRule("[data-filter-values][hidden]", "display: none !important"),
            ]
        )
    }

    public static var script: JSScript {
        JSSource(source).as_inline_script()
    }

    static let source = #"""
(() => {
  document.querySelectorAll('[data-chips]').forEach((group) => {
    if (group.__wcChips) return;
    group.__wcChips = true;
    const target = document.getElementById(group.dataset.target);
    if (!target) return;
    const chips = [...group.querySelectorAll('.wc-chips__chip')];
    const status = group.querySelector('.wc-chips__status');
    const param = group.dataset.param;
    const pick = (value, keep) => {
      const chip = chips.find((c) => c.dataset.value === value) || chips[0];
      const chosen = chip.dataset.value;
      chips.forEach((c) => c.setAttribute('aria-pressed', String(c === chip)));
      target.querySelectorAll('[data-filter-values]').forEach((item) => {
        item.hidden = chosen !== '' && !item.dataset.filterValues.split(' ').includes(chosen);
      });
      if (status) status.textContent = chip.dataset.status || '';
      if (param && keep) {
        const url = new URL(location.href);
        if (chosen) url.searchParams.set(param, chosen); else url.searchParams.delete(param);
        history.replaceState(history.state, '', url);
      }
      target.dispatchEvent(new CustomEvent('wc-filter', { bubbles: true, detail: { value: chosen } }));
    };
    chips.forEach((c) => c.addEventListener('click', () => pick(c.dataset.value, true)));
    if (param) {
      const value = new URL(location.href).searchParams.get(param);
      if (value) pick(value, false);
    }
  });
})();
"""#
}
