import JS

public extension FormFlow {
    /// The runtime every flow on a page shares. It boots each
    /// `[data-wc-flow]` root from its JSON configuration. Ship it inline
    /// (`includeScript`) or once as a site file.
    static var runtime: JSScript {
        JSSource(runtimeSource).as_inline_script()
    }

    static let runtimeSource = #"""
    (() => {
        if (window.wcFormFlow) return;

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
                this.components = new Map();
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
                const options = { id: `${this.root.id || "wc-form-flow"}-status`, type, title, message };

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

            async post(url, body, headers) {
                const response = await fetch(url, {
                    method: "POST",
                    headers: Object.assign({ "Content-Type": "application/json" }, headers || {}),
                    body: JSON.stringify(body),
                });
                const text = typeof response.text === "function" ? await response.text() : JSON.stringify(await response.json());
                let json = {};
                try { json = JSON.parse(text); } catch (_) { json = {}; }

                if (response.ok === false || !get(json, this.config.successPath || "success")) {
                    throw new Error(get(json, this.config.messagePath || "message") || text || response.statusText || "");
                }
                return json;
            }

            async load() {
                const link = this.config.link;
                // without a link the data is the mock's (a specimen page), or empty
                if (!link) return this.mock ? this.mock.data || {} : {};

                this.token = new URLSearchParams(window.location.search).get(link.parameter || "data");

                if (this.mock) {
                    await sleep(this.mock.delayMS || 0);
                    return this.mock.data;
                }
                if (!this.token) throw new Error(this.copy.missingToken || "");

                const json = await this.post(link.url, { [link.tokenField || "encrypted"]: this.token });
                return get(json, link.dataPath || "data");
            }

            render() {
                this.root.querySelectorAll("[data-wc-field]").forEach((element) => {
                    element.textContent = format(this.resolve(element.getAttribute("data-wc-field")), element);
                });
            }

            /// Components registered in `window.wcFormFlowComponents[type]`:
            /// `factory(element, flow)` returns `{ ready(data), valid(),
            /// value(), sent() }` (all optional); a component calls
            /// `flow.changed()` when its value changes.
            startComponents() {
                const factories = window.wcFormFlowComponents || {};
                this.root.querySelectorAll("[data-wc-component]").forEach((element) => {
                    const factory = factories[element.getAttribute("data-wc-component")];
                    if (typeof factory !== "function") return;
                    const component = factory(element, this);
                    this.components.set(element.getAttribute("data-wc-name") || element.getAttribute("data-wc-component"), { element, component });
                    if (typeof component.ready === "function") component.ready(this.data);
                });
            }

            changed() {
                this.updateGate();
            }

            gatesHold() {
                return Array.from(this.root.querySelectorAll("[data-wc-gate]")).every((gate) => {
                    if (gate.hasAttribute("data-wc-component")) {
                        const entry = Array.from(this.components.values()).find((item) => item.element === gate);
                        return !!(entry && typeof entry.component.valid === "function" && entry.component.valid());
                    }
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
                    const values = this.fields(name)
                        .filter((field) => (field.type === "radio" || field.type === "checkbox" ? field.checked : true))
                        .map((field) => field.value);
                    element.hidden = !values.includes(expected);
                });
            }

            updateOutputs() {
                this.root.querySelectorAll("[data-wc-output]").forEach((field) => {
                    const output = this.root.querySelector(`#${field.getAttribute("data-wc-output")}`);
                    if (!output) return;
                    const template = field.getAttribute("data-wc-output-template") || "{}";
                    output.textContent = template.replace("{}", field.value);
                });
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

            bind() {
                const changed = (event) => {
                    const target = event.target;
                    if (target && target.matches && target.matches("input[type=checkbox]")) {
                        const label = target.closest("label");
                        if (label) label.classList.toggle("is-checked", target.checked);
                    }
                    this.updateConditions();
                    this.updateOutputs();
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
                this.updateOutputs();
            }

            fields(name) {
                return Array.from(this.root.querySelectorAll(`[name="${name}"]`));
            }

            field(name) {
                const fields = this.fields(name);
                const chosen = fields.find((field) => field.type === "radio" && field.checked);
                const field = chosen || fields.find((field) => field.type !== "radio");
                return field ? String(field.value || "").trim() : "";
            }

            async captcha() {
                const name = this.config.captcha;
                if (!name) return null;

                const captcha = window[name];
                if (!captcha || typeof captcha.getMetrics !== "function") {
                    throw new Error(this.copy.captchaMissing || "");
                }
                if (typeof captcha.getToken === "function") {
                    await captcha.getToken();
                } else if (typeof captcha.initCaptcha === "function") {
                    await captcha.initCaptcha();
                }

                const metrics = captcha.getMetrics();
                if (!metrics || !metrics.securityToken) throw new Error(this.copy.captchaMissing || "");
                return metrics;
            }

            session() {
                return {
                    page_url: window.location.href,
                    page_path: window.location.pathname || "/",
                    page_title: (window.document && window.document.title) || null,
                    referrer: (window.document && window.document.referrer) || null,
                    user_agent: (window.navigator && window.navigator.userAgent) || null,
                    language: (window.navigator && window.navigator.language) || null,
                };
            }

            async value(source) {
                if (source === "$token") return this.token;
                if (source === "$data") return this.data;
                if (source.startsWith("$data.")) return get(this.data, source.slice(6));
                if (source.startsWith("$static.")) return get(this.statics, source.slice(8));
                if (source === "$session") return this.session();
                if (source === "$captcha") return this.captcha();
                if (source === "$form") {
                    const form = this.root.querySelector("form");
                    const fields = {};
                    if (form) new FormData(form).forEach((value, key) => { fields[key] = value; });
                    return fields;
                }
                if (source.startsWith("$field.")) {
                    const optional = source.endsWith("?");
                    const value = this.field(source.slice(7, optional ? -1 : undefined));
                    return optional && !value ? null : value;
                }
                if (source.startsWith("$number.")) return Number(this.field(source.slice(8)) || 0);
                if (source.startsWith("$component.")) {
                    const entry = this.components.get(source.slice(11));
                    return entry && typeof entry.component.value === "function" ? entry.component.value() : null;
                }
                if (source.startsWith("$checked.")) return this.fields(source.slice(9)).some((field) => field.checked);
                if (source.startsWith("$list.")) {
                    return this.fields(source.slice(6)).filter((field) => field.checked).map((field) => field.value);
                }
                return source;
            }

            async fill(template) {
                if (typeof template === "string") return template.startsWith("$") ? this.value(template) : template;
                if (Array.isArray(template)) return Promise.all(template.map((item) => this.fill(item)));
                if (template && typeof template === "object") {
                    if ("$when" in template) {
                        const condition = await this.fill(template.$when);
                        if (condition == null || condition === "" || condition === false) return null;
                    }
                    const filled = {};
                    for (const [key, value] of Object.entries(template)) {
                        if (key !== "$when") filled[key] = await this.fill(value);
                    }
                    return filled;
                }
                return template;
            }

            reset(names) {
                for (const name of names) {
                    this.fields(name).forEach((field) => {
                        if (field.type === "checkbox" || field.type === "radio") {
                            field.checked = false;
                            const label = field.closest("label");
                            if (label) label.classList.toggle("is-checked", false);
                        } else {
                            field.value = "";
                        }
                    });
                }
                this.updateConditions();
            }

            async submit() {
                if (this.root.dataset.state !== "ready" || !this.gatesHold()) return;

                const error = this.root.querySelector("[data-wc-error]");
                const success = this.root.querySelector("[data-wc-success]");
                if (error) error.hidden = true;
                if (success) success.hidden = true;

                this.setState("sending");
                this.submitButtons.forEach((button) => { button.textContent = this.copy.sending || button.textContent; });
                const restore = () => this.submitButtons.forEach((button) => { button.textContent = this.labels.get(button); });
                const submit = this.config.submit || {};

                try {
                    const body = await this.fill(submit.body || {});
                    if (this.mock) {
                        await sleep(this.mock.delayMS || 0);
                    } else {
                        await this.post(submit.url, body, submit.headers);
                    }

                    this.lastBody = body;
                    restore();
                    this.components.forEach(({ component }) => {
                        if (typeof component.sent === "function") component.sent();
                    });

                    if (Array.isArray(submit.resetAfterSuccess)) {
                        this.reset(submit.resetAfterSuccess);
                        this.setState("ready");
                        if (success) success.hidden = false;
                    } else {
                        this.setState("sent");
                    }
                } catch (failure) {
                    restore();
                    this.setState("ready");
                    if (error) {
                        error.textContent = (this.copy.submitFailedPrefix || "") + (failure && failure.message ? failure.message : "");
                        error.hidden = false;
                    }
                    this.notify("error", this.copy.submitFailedTitle, failure && failure.message, this.copy.submitReportSubject, failure);
                }
            }

            async start() {
                this.fillToday();
                this.bind();
                this.setState("loading");

                const captcha = this.config.captcha && window[this.config.captcha];
                if (captcha && typeof captcha.initCaptcha === "function") {
                    captcha.initCaptcha().catch(() => {});
                }

                try {
                    this.data = await this.load();
                    this.render();
                    this.startComponents();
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

        window.wcFormFlow = { flows, boot, format };

        if (document.readyState === "loading") {
            document.addEventListener("DOMContentLoaded", boot, { once: true });
        } else {
            boot();
        }
    })();
    """#
}
