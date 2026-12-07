import Constructors
import Foundation
import HTML
import JS
import Primitives

/// A `FormFlow` in steps: one step shows at a time, Next checks that
/// step's fields (with the flow's own messages and focus) before moving
/// on, Back never checks, a progress bar says where the visitor is, and
/// focus moves to the new step's title. Enter in a field of an earlier
/// step moves on instead of sending. Inactive steps are `hidden`, so the
/// flow sends only from the last one.
///
/// The progress bar is the flow component (`steps`); the steps are plain
/// content of the flow, so their fields stay the flow's.
public struct FormSteps:
    ReusableComponent,
    Sendable
{
    public struct Copy:
        Sendable
    {
        public var next: String
        public var back: String
        /// `{current}` and `{total}` are filled in.
        public var progress: String

        public init(
            next: String,
            back: String,
            progress: String
        ) {
            self.next = next
            self.back = back
            self.progress = progress
        }

        public static let dutch = Self(next: "Volgende", back: "Terug", progress: "Stap {current} van {total}")
        public static let english = Self(next: "Next", back: "Back", progress: "Step {current} of {total}")
    }

    public struct Step:
        Sendable
    {
        /// The step's heading, which gets focus when it shows.
        public var title: String
        public var content: HTMLFragment
        /// The last step's own actions (the submit button); other steps
        /// get Back and Next.
        public var actions: HTMLFragment

        public init(
            _ title: String,
            @HTMLBuilder actions: () -> HTMLFragment = { [] },
            @HTMLBuilder content: () -> HTMLFragment
        ) {
            self.title = title
            self.actions = actions()
            self.content = content()
        }
    }

    public static let block = "wc-steps"

    public let id: String
    public let copy: Copy
    public let steps: [Step]

    public init(
        id: String,
        copy: Copy = .dutch,
        steps: [Step]
    ) {
        self.id = id
        self.copy = copy
        self.steps = steps
    }

    public var element: any HTMLNode {
        let block = Self.block
        let total = steps.count
        let copy = copy
        let id = id

        func progressText(_ current: Int) -> String {
            copy.progress
                .replacingOccurrences(of: "{current}", with: "\(current)")
                .replacingOccurrences(of: "{total}", with: "\(total)")
        }

        let sections: [any HTMLNode] = steps.enumerated().map { index, step in
            let number = index + 1
            let last = number == total
            let titleID = "\(id)-step-\(number)-title"
            let base: HTMLAttribute = ["class": "\(block)__step", "data-wc-step": "\(number)", "aria-labelledby": titleID]
            let attributes: HTMLAttribute = index == 0 ? base : HTML.attrs(base, .bool("hidden", true))

            return HTML.section(attributes) {
                HTML.h3(["id": titleID, "class": "\(block)__title", "tabindex": "-1"]) { HTML.text(step.title) }
                step.content
                HTML.div(["class": "\(block)__actions"]) {
                    if index > 0 {
                        HTML.button(["type": "button", "class": "\(block)__back", "data-wc-step-back": ""]) { HTML.text(copy.back) }
                    }
                    if last {
                        step.actions
                    } else {
                        HTML.button(["type": "button", "class": "\(block)__next", "data-wc-step-next": ""]) { HTML.text(copy.next) }
                    }
                }
            }
        }

        return HTML.div(["id": id, "class": block, "data-wc-steps": ""]) {
            HTML.div([
                "class": "\(block)__progress",
                "data-wc-component": "steps",
                "data-wc-name": "steps",
                "data-wc-progress-template": copy.progress,
                "role": "progressbar",
                "aria-valuemin": "1",
                "aria-valuemax": "\(total)",
                "aria-valuenow": "1",
                "aria-valuetext": progressText(1),
            ]) {
                HTML.span(["class": "\(block)__progress-text", "aria-hidden": "true"]) { HTML.text(progressText(1)) }
                HTML.span(["class": "\(block)__progress-track", "aria-hidden": "true"]) {
                    HTML.span(["class": "\(block)__progress-bar", "style": "inline-size: \(100 / max(1, total))%"]) {}
                }
            }

            sections
        }
    }

    public var nodes: ReusableComponentNodes {
        .body([element], stylesheets: [Self.stylesheet()], scripts: [Self.runtime])
    }

    public static var runtime: JSScript {
        JSSource(runtimeSource).as_inline_script()
    }

    /// Registers the `steps` component with `FormFlow`.
    static let runtimeSource = #"""
    (() => {
        const registry = (window.wcFormFlowComponents = window.wcFormFlowComponents || {});
        if (registry.steps) return;

        registry.steps = (element, flow) => {
            const container = element.closest("[data-wc-steps]") || flow.root;
            const steps = Array.from(container.querySelectorAll("[data-wc-step]"));
            const template = element.getAttribute("data-wc-progress-template") || "{current} / {total}";
            const text = element.querySelector(".wc-steps__progress-text");
            const bar = element.querySelector(".wc-steps__progress-bar");
            let current = 0;

            function show(index, focus) {
                current = Math.max(0, Math.min(steps.length - 1, index));
                steps.forEach((step, position) => { step.hidden = position !== current; });
                const label = template.replace("{current}", String(current + 1)).replace("{total}", String(steps.length));
                element.setAttribute("aria-valuenow", String(current + 1));
                element.setAttribute("aria-valuetext", label);
                if (text) text.textContent = label;
                if (bar) bar.style.inlineSize = `${((current + 1) / steps.length) * 100}%`;
                if (typeof flow.track === "function") flow.track("form_step_view", { step: String(current + 1) });
                if (focus) {
                    const title = steps[current].querySelector(".wc-steps__title") || steps[current];
                    if (typeof title.focus === "function") title.focus();
                }
            }

            function next() {
                // only this step's fields show, so the flow checks just them
                if (typeof flow.validate === "function" && !flow.validate()) return;
                show(current + 1, true);
            }

            container.addEventListener("click", (event) => {
                const target = event.target && event.target.closest ? event.target : null;
                if (!target) return;
                if (target.closest("[data-wc-step-next]")) next();
                else if (target.closest("[data-wc-step-back]")) show(current - 1, true);
            });

            return {
                ready() { show(0, false); },
                interceptSubmit() {
                    if (current >= steps.length - 1) return false;
                    next();
                    return true;
                },
                value() { return current + 1; },
            };
        };
    })();
    """#
}
