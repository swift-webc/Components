import JS

public extension LinkFlow {
    /// The runtime every flow on a page shares. It boots each
    /// `[data-wc-flow]` root from its JSON configuration. Ship it inline
    /// (`includeScript`) or once as a site file.
    static var runtime: JSScript {
        JSSource(runtimeSource).as_inline_script()
    }

    static let runtimeSource = #"""
    (() => {
        if (window.wcLinkFlow) return;

        const get = (value, path) =>
            String(path || "")
                .split(".")
                .filter(Boolean)
                .reduce((current, key) => (current == null ? undefined : current[key]), value);

        const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

        function countText(count) {
            if (count == null) return "";
            if (typeof count !== "object") return String(count);
            switch (count.kind) {
                case "exact": return String(count.value);
                case "range": return count.low === count.high ? String(count.low) : `${count.low}–${count.high}`;
                case "text": return String(count.text);
                default: return "";
            }
        }

        function format(value, element) {
            let text = value;
            const kind = element.getAttribute("data-wc-format") || "";

            if (kind === "count") {
                text = countText(value);
            } else if (kind.startsWith("fixed:")) {
                const number = Number(value);
                text = Number.isFinite(number) ? number.toFixed(Number(kind.slice(6)) || 0) : "";
            }

            const template = element.getAttribute("data-wc-template");
            if (template) {
                text = template.replace(/\{([^}]*)\}/g, (_, key) => {
                    const part = key ? get(value, key) : text;
                    return part == null ? "" : String(part);
                });
            }

            return text == null ? "" : String(text);
        }

        class Flow {
            constructor(root) {
                this.root = root;
                const source = root.querySelector("script[data-wc-flow-config]");
                this.config = source ? JSON.parse(source.textContent || "{}") : {};
                this.copy = this.config.copy || {};
                this.statics = this.config.statics || {};
                this.mock = this.config.mock || null;
                this.token = null;
                this.data = null;
                this.submitButtons = Array.from(root.querySelectorAll("[data-wc-submit]"));
                this.labels = new Map(this.submitButtons.map((button) => [button, button.textContent]));
            }

            resolve(path) {
                const [head, ...rest] = String(path).split(".");
                const scope = { data: this.data, static: this.statics, token: this.token };
                const base = head in scope ? scope[head] : get(this.data, head);
                return rest.length ? get(base, rest.join(".")) : base;
            }

            setState(state) {
                this.root.dataset.state = state;
                this.root.querySelectorAll("[data-wc-show]").forEach((element) => {
                    element.hidden = !element.getAttribute("data-wc-show").split(/\s+/).includes(state);
                });
                this.updateGate();
            }

            notify(type, title, message, subject, error) {
                const notifier = window[this.config.notifier || "Notifier"] || window.Notifier;
                const options = { id: `${this.root.id || "wc-link-flow"}-status`, type, title, message };

                if (type === "error" && subject) {
                    options.persistent = true;
                    options.report = {
                        subject,
                        body: [
                            this.copy.reportIntro || "",
                            "",
                            this.copy.reportDetails || "",
                            error && error.message ? error.message : String(error || ""),
                            "",
                            this.copy.reportPage || "",
                            window.location.href,
                        ].join("\n"),
                    };
                }

                if (notifier && typeof notifier.show === "function") {
                    notifier.show(options);
                } else if (type === "error") {
                    window.alert([title, message].filter(Boolean).join("\n\n"));
                }
            }

            async post(url, body) {
                const response = await fetch(url, {
                    method: "POST",
                    headers: { "Content-Type": "application/json" },
                    body: JSON.stringify(body),
                });
                const json = await response.json();
                if (!get(json, this.config.successPath || "success")) {
                    throw new Error(get(json, this.config.messagePath || "message") || response.statusText || "");
                }
                return json;
            }

            async load() {
                if (this.mock) {
                    await sleep(this.mock.delayMS || 0);
                    return this.mock.data;
                }

                const decrypt = this.config.decrypt || {};
                const json = await this.post(decrypt.url, { [decrypt.tokenField || "encrypted"]: this.token });
                return get(json, decrypt.dataPath || "data");
            }

            render() {
                this.root.querySelectorAll("[data-wc-field]").forEach((element) => {
                    element.textContent = format(this.resolve(element.getAttribute("data-wc-field")), element);
                });
            }

            gatesHold() {
                return Array.from(this.root.querySelectorAll("[data-wc-gate]")).every((gate) => {
                    if (gate instanceof HTMLFormElement) return gate.checkValidity();
                    if (gate.type === "checkbox" || gate.type === "radio") return gate.checked;
                    return typeof gate.checkValidity === "function" ? gate.checkValidity() : true;
                });
            }

            updateGate() {
                const open = this.root.dataset.state === "ready" && this.gatesHold();
                this.submitButtons.forEach((button) => { button.disabled = !open; });
            }

            updateConditions() {
                this.root.querySelectorAll("[data-wc-show-when]").forEach((element) => {
                    const [name, expected] = element.getAttribute("data-wc-show-when").split("=");
                    const fields = Array.from(this.root.querySelectorAll(`[name="${name}"]`));
                    const values = fields
                        .filter((field) => (field.type === "radio" || field.type === "checkbox" ? field.checked : true))
                        .map((field) => field.value);
                    element.hidden = !values.includes(expected);
                });
            }

            bind() {
                const changed = (event) => {
                    const target = event.target;
                    if (target && target.matches && target.matches("input[type=checkbox][data-wc-gate]")) {
                        const label = target.closest("label");
                        if (label) label.classList.toggle("is-checked", target.checked);
                    }
                    this.updateConditions();
                    this.updateGate();
                };

                this.root.addEventListener("change", changed);
                this.root.addEventListener("input", changed);
                this.root.addEventListener("submit", (event) => {
                    event.preventDefault();
                    this.submit();
                });
                this.submitButtons.forEach((button) => {
                    button.addEventListener("click", (event) => {
                        event.preventDefault();
                        this.submit();
                    });
                });
                this.updateConditions();
            }

            body() {
                const form = this.root.querySelector("form");
                const fields = {};
                if (form) new FormData(form).forEach((value, key) => { fields[key] = value; });

                const body = {};
                for (const [key, source] of (this.config.submit || {}).body || []) {
                    if (source === "$token") body[key] = this.token;
                    else if (source === "$data") body[key] = this.data;
                    else if (source.startsWith("$data.")) body[key] = get(this.data, source.slice(6));
                    else if (source.startsWith("$static.")) body[key] = get(this.statics, source.slice(8));
                    else if (source === "$form") body[key] = fields;
                }
                return body;
            }

            async submit() {
                if (this.root.dataset.state !== "ready" || !this.gatesHold()) return;

                const error = this.root.querySelector("[data-wc-error]");
                if (error) error.hidden = true;

                this.setState("sending");
                this.submitButtons.forEach((button) => { button.textContent = this.copy.sending || button.textContent; });

                try {
                    if (this.mock) {
                        await sleep(this.mock.delayMS || 0);
                    } else {
                        await this.post((this.config.submit || {}).url, this.body());
                    }
                    this.setState("sent");
                } catch (failure) {
                    this.submitButtons.forEach((button) => { button.textContent = this.labels.get(button); });
                    this.setState("ready");
                    if (error) {
                        error.textContent = (this.copy.submitFailedPrefix || "") + (failure && failure.message ? failure.message : "");
                        error.hidden = false;
                    }
                    this.notify("error", this.copy.submitFailedTitle, failure && failure.message, this.copy.submitReportSubject, failure);
                }
            }

            fillToday() {
                const now = new Date();
                const pad = (number) => String(number).padStart(2, "0");
                const today = `${now.getFullYear()}-${pad(now.getMonth() + 1)}-${pad(now.getDate())}`;

                this.root.querySelectorAll("[data-wc-today]").forEach((field) => {
                    if (!field.value) field.value = today;
                    if (field.getAttribute("data-wc-today") === "locked") field.readOnly = true;
                });
            }

            async start() {
                this.fillToday();
                this.bind();
                this.setState("loading");

                try {
                    this.token = new URLSearchParams(window.location.search).get(this.config.tokenParameter || "data");
                    if (!this.token && !this.mock) throw new Error(this.copy.missingToken || "");

                    this.data = await this.load();
                    this.render();
                    this.setState("ready");
                } catch (failure) {
                    this.setState("failed");
                    this.notify(
                        "error",
                        this.copy.loadFailedTitle,
                        (failure && failure.message) || this.copy.loadFailedMessage,
                        this.copy.loadReportSubject,
                        failure
                    );
                }
            }
        }

        const flows = new Map();

        function boot() {
            document.querySelectorAll("[data-wc-flow]").forEach((root) => {
                if (flows.has(root)) return;
                const flow = new Flow(root);
                flows.set(root, flow);
                flow.start();
            });
        }

        window.wcLinkFlow = { flows, boot, format };

        if (document.readyState === "loading") {
            document.addEventListener("DOMContentLoaded", boot, { once: true });
        } else {
            boot();
        }
    })();
    """#
}
