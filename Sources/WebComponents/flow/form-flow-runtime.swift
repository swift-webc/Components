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
                this.handle = null;
                this.draftTimer = null;
                this.heldBlock = null;
                this.refreshCaptcha = false;
            }

            /// An analytics event (`tracking`), with the flow's id.
            track(name, data) {
                const tracking = this.config.tracking;
                if (!tracking) return;
                try {
                    const analytics = window[tracking.global || "analytics"];
                    if (analytics && typeof analytics.track === "function") {
                        analytics.track(name, Object.assign({ id: tracking.id }, data || {}));
                    }
                    if (name === "form_submit_success" && tracking.dataLayer) {
                        window.dataLayer = window.dataLayer || [];
                        window.dataLayer.push({ event: "form_submit", formSubmitSuccess: true, formId: String(tracking.id) });
                    }
                } catch (_) {}
            }

            /// Every match holds on the failure's response JSON.
            matches(failure, list) {
                const json = failure && failure.json;
                if (!json || !Array.isArray(list) || !list.length) return false;
                return list.every((match) => (match.values || []).includes(String(get(json, match.path))));
            }

            outcomeFor(failure) {
                return (this.config.outcomes || []).find((outcome) => this.matches(failure, outcome.matches)) || null;
            }

            /// The page's `SiteBackend`, when it has one.
            backend() {
                const name = this.config.backend;
                const backend = name && window[name];
                return backend && backend.initialized ? backend : null;
            }

            draftId() {
                return this.root.id || "wc-form-flow";
            }

            /// The fields as the visitor left them: values, and the checked
            /// boxes and radios by name. Not hidden, file or password fields.
            draftValues() {
                const values = {};
                this.root.querySelectorAll("input[name], select[name], textarea[name]").forEach((field) => {
                    if (["submit", "button", "reset", "file", "password", "hidden"].includes(field.type)) return;
                    if (field.type === "checkbox" || field.type === "radio") {
                        if (!Array.isArray(values[field.name])) values[field.name] = [];
                        if (field.checked) values[field.name].push(field.value);
                    } else {
                        values[field.name] = field.value;
                    }
                });
                return values;
            }

            saveDraft() {
                const backend = this.backend();
                if (!backend || this.mock) return;
                clearTimeout(this.draftTimer);
                this.draftTimer = setTimeout(() => backend.draft.save(this.draftId(), this.draftValues()), 300);
            }

            /// Puts a saved draft back into fields the page left empty
            /// (a reload, or a return from the maintenance page).
            restoreDraft() {
                const backend = this.backend();
                if (!backend || this.mock) return;
                const saved = backend.draft.load(this.draftId());
                if (!saved || typeof saved !== "object") return;
                for (const [name, value] of Object.entries(saved)) {
                    this.fields(name).forEach((field) => {
                        if (field.type === "checkbox" || field.type === "radio") {
                            if (!Array.isArray(value)) return;
                            field.checked = value.includes(field.value);
                            const label = field.closest("label");
                            if (label) label.classList.toggle("is-checked", field.checked);
                        } else if (!field.value && typeof value === "string" && !field.readOnly) {
                            field.value = value;
                        }
                    });
                }
                this.updateConditions();
                this.updateOutputs();
            }

            resolve(path) {
                const [head, ...rest] = String(path).split(".");
                const scope = { data: this.data, static: this.statics, token: this.token };
                const base = head in scope ? scope[head] : get(this.data, head);
                return rest.length ? get(base, rest.join(".")) : base;
            }

            setState(state) {
                const previous = this.root.dataset.state;
                this.root.dataset.state = state;
                this.root.querySelectorAll("[data-wc-show]").forEach((element) => {
                    element.hidden = !element.getAttribute("data-wc-show").split(/\s+/).includes(state);
                });
                this.updateGate();
                // the page can follow the flow (`wc-flow-state`, detail: state, previous)
                if (previous !== state && typeof CustomEvent === "function") {
                    this.root.dispatchEvent(new CustomEvent("wc-flow-state", { bubbles: true, detail: { state, previous } }));
                }
            }

            notify(type, title, message, subject, error) {
                const notifier = window[this.config.notifier || "Notifier"] || window.Notifier;
                const options = { id: `${this.root.id || "wc-form-flow"}-status`, type, title, message };

                if (subject) {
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
                } else if (type === "error" || type === "warning") {
                    window.alert([title, message].filter(Boolean).join("\n\n"));
                }
            }

            /// A failure whose message is our copy, shown as is.
            failure(text) {
                const failure = new Error(text);
                failure.display = text;
                return failure;
            }

            /// What the visitor reads for a failure: our copy, never the
            /// server's raw text or the browser's ("Failed to fetch"); those
            /// go into the report only.
            failureText(failure, fallback) {
                if (failure && failure.display) return failure.display;
                if (failure && failure.network) return this.copy.networkFailed || fallback || "";
                return fallback || "";
            }

            async post(url, body, headers) {
                let response;
                try {
                    response = await fetch(url, {
                        method: "POST",
                        headers: Object.assign({ "Content-Type": "application/json" }, headers || {}),
                        body: JSON.stringify(body),
                    });
                } catch (cause) {
                    const failure = new Error((cause && cause.message) || "network");
                    failure.network = true;
                    throw failure;
                }
                const text = typeof response.text === "function" ? await response.text() : JSON.stringify(await response.json());
                let json = {};
                try { json = JSON.parse(text); } catch (_) { json = {}; }

                if (response.ok === false || !get(json, this.config.successPath || "success")) {
                    const failure = new Error(get(json, this.config.messagePath || "message") || text || response.statusText || "");
                    failure.status = response.status;
                    failure.json = json;
                    throw failure;
                }
                return json;
            }

            async load() {
                const link = this.config.link;
                // without a link the data is the mock's (a specimen page), or empty
                if (!link) return this.mock ? this.mock.data || {} : {};

                this.token = this.readToken(link.parameter || "data");

                if (this.mock) {
                    await sleep(this.mock.delayMS || 0);
                    return this.mock.data;
                }
                if (!this.token) throw this.failure(this.copy.missingToken || "");

                const json = await this.post(link.url, { [link.tokenField || "encrypted"]: this.token });
                return get(json, link.dataPath || "data");
            }

            /// The link's token: from the URL, which then loses it (kept in
            /// sessionStorage for a reload in this tab), else from storage.
            readToken(parameter) {
                const key = `wc-form-flow:${this.root.id || "flow"}:token`;
                const url = new URL(window.location.href);
                const token = url.searchParams.get(parameter);

                if (token) {
                    try { window.sessionStorage.setItem(key, token); } catch (_) {}
                    url.searchParams.delete(parameter);
                    try { window.history.replaceState(window.history.state, "", url.pathname + url.search + url.hash); } catch (_) {}
                    return token;
                }
                try { return window.sessionStorage.getItem(key); } catch (_) { return null; }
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
                this.revalidate();
            }

            /// The fields a gate covers: a gated checkbox itself, or the
            /// visible fields inside a gated group; components check
            /// themselves.
            gatedFields() {
                const fields = [];
                this.root.querySelectorAll("[data-wc-gate]").forEach((gate) => {
                    if (gate.hasAttribute("data-wc-component")) return;
                    const list = gate.matches("input, select, textarea") ? [gate] : Array.from(gate.querySelectorAll("input, select, textarea"));
                    list.forEach((field) => {
                        if (!field.willValidate || field.closest("[hidden]") || field.closest("[data-wc-component]")) return;
                        if (!fields.includes(field)) fields.push(field);
                    });
                });
                return fields;
            }

            gatedComponents() {
                // like fields: one in hidden content (another step) waits
                return Array.from(this.root.querySelectorAll("[data-wc-gate][data-wc-component]"))
                    .filter((element) => !element.closest("[hidden]"));
            }

            fieldValid(field) {
                if (field.hasAttribute("data-wc-gate") && (field.type === "checkbox" || field.type === "radio")) return field.checked;
                return field.checkValidity();
            }

            componentValid(element) {
                const entry = this.componentEntry(element);
                return !!(entry && typeof entry.component.valid === "function" && entry.component.valid());
            }

            /// The button stays enabled; only a submit in flight disables it.
            updateGate() {
                const sending = this.root.dataset.state === "sending";
                this.submitButtons.forEach((button) => { button.disabled = sending; });
            }

            messageFor(field) {
                const copy = this.copy;
                if (field.type === "checkbox") return copy.invalidConsent || "";
                if (field.type === "radio" || field.tagName === "SELECT") return copy.invalidChoice || "";
                if (field.validity && field.validity.valueMissing) return copy.invalidRequired || "";
                if (field.type === "email") return copy.invalidEmail || "";
                if (field.type === "tel") return copy.invalidPhone || copy.invalidValue || "";
                return copy.invalidValue || "";
            }

            /// Shows `text` under `anchor` in a message `targets` describe by.
            markInvalid(targets, anchor, key, text) {
                const id = `${key}-error`;
                let message = document.getElementById(id);
                if (!message) {
                    message = document.createElement("p");
                    message.id = id;
                    message.className = "wc-form-flow__invalid";
                    anchor.insertAdjacentElement("afterend", message);
                }
                message.textContent = text;

                targets.forEach((target) => {
                    // a component is no form control: it gets a data mark, not aria-invalid
                    target.setAttribute(target.hasAttribute("data-wc-component") ? "data-wc-invalid" : "aria-invalid", "true");
                    const ids = (target.getAttribute("aria-describedby") || "").split(/\s+/).filter(Boolean);
                    if (!ids.includes(id)) target.setAttribute("aria-describedby", ids.concat(id).join(" "));
                });
            }

            clearInvalid(targets, key) {
                const id = `${key}-error`;
                const message = document.getElementById(id);
                if (message) message.remove();

                targets.forEach((target) => {
                    // back to "false", not removed: an empty required field
                    // without it reads as invalid in Firefox and Safari
                    if (target.hasAttribute("data-wc-component")) target.removeAttribute("data-wc-invalid");
                    else target.setAttribute("aria-invalid", "false");
                });
                // the message's id also sits on a component's focused control
                this.root.querySelectorAll("[aria-describedby]").forEach((element) => {
                    const ids = (element.getAttribute("aria-describedby") || "").split(/\s+/).filter(Boolean);
                    if (!ids.includes(id)) return;
                    const rest = ids.filter((part) => part !== id);
                    if (rest.length) element.setAttribute("aria-describedby", rest.join(" "));
                    else element.removeAttribute("aria-describedby");
                });
            }

            /// Every gated control starts at `aria-invalid="false"` (the
            /// markup renders it; this covers page markup that does not).
            primeInvalid() {
                this.root.querySelectorAll("[data-wc-gate]").forEach((gate) => {
                    if (gate.hasAttribute("data-wc-component")) return;
                    const list = gate.matches("input, select, textarea") ? [gate] : Array.from(gate.querySelectorAll("input, select, textarea"));
                    list.forEach((field) => {
                        if (["hidden", "submit", "button", "reset"].includes(field.type)) return;
                        if (!field.hasAttribute("aria-invalid")) field.setAttribute("aria-invalid", "false");
                    });
                });
            }

            componentEntry(element) {
                return Array.from(this.components.values()).find((item) => item.element === element);
            }

            /// A field's group (a radio group shares one message), the
            /// element its message follows, and the message's key.
            fieldParts(field) {
                const prefix = this.root.id || "wc-form-flow";
                if (field.type === "radio") {
                    const group = this.fields(field.name);
                    return { targets: group, anchor: field.closest("fieldset") || group[group.length - 1], key: `${prefix}-${field.name}` };
                }
                return { targets: [field], anchor: field.closest("label") || field, key: field.id || `${prefix}-${field.name}` };
            }

            componentParts(element) {
                const prefix = this.root.id || "wc-form-flow";
                const name = element.getAttribute("data-wc-name") || element.getAttribute("data-wc-component");
                return { targets: [element], anchor: element, key: `${prefix}-${name}` };
            }

            /// Marks every invalid field and component, focuses the first,
            /// and says whether the flow can be sent.
            validate() {
                const invalid = [];
                const seen = new Set();

                this.gatedFields().forEach((field) => {
                    const parts = this.fieldParts(field);
                    if (seen.has(parts.key)) return;
                    seen.add(parts.key);
                    const valid = field.type === "radio" ? parts.targets.some((radio) => radio.checked) || !parts.targets.some((radio) => radio.required) : this.fieldValid(field);
                    if (valid) {
                        this.clearInvalid(parts.targets, parts.key);
                    } else {
                        this.markInvalid(parts.targets, parts.anchor, parts.key, this.messageFor(field));
                        invalid.push(field);
                    }
                });

                this.gatedComponents().forEach((element) => {
                    const parts = this.componentParts(element);
                    if (this.componentValid(element)) {
                        this.clearInvalid(parts.targets, parts.key);
                    } else {
                        const entry = this.componentEntry(element);
                        const own = entry && typeof entry.component.invalidMessage === "function" ? entry.component.invalidMessage() : "";
                        this.markInvalid(parts.targets, element.lastElementChild || element, parts.key, own || this.copy.invalidComponent || "");
                        invalid.push(element);
                    }
                });

                if (!invalid.length) return true;

                invalid.sort((a, b) => (a.compareDocumentPosition(b) & Node.DOCUMENT_POSITION_FOLLOWING ? -1 : 1));
                const first = invalid[0];
                let target = first;
                if (!first.matches("input, select, textarea")) {
                    // a component names the control to focus; its message describes that control
                    const entry = this.componentEntry(first);
                    target = entry && typeof entry.component.focusTarget === "function" ? entry.component.focusTarget() : null;
                    target = target || Array.from(first.querySelectorAll("button, input, select, textarea, [tabindex]"))
                        .find((element) => !element.disabled && !element.closest("[hidden]") && element.getAttribute("tabindex") !== "-1");
                    if (target && first.hasAttribute("data-wc-component")) {
                        const id = `${this.componentParts(first).key}-error`;
                        const ids = (target.getAttribute("aria-describedby") || "").split(/\s+/).filter(Boolean);
                        if (!ids.includes(id)) target.setAttribute("aria-describedby", ids.concat(id).join(" "));
                    }
                }
                if (target && typeof target.focus === "function") target.focus();
                return false;
            }

            /// Clears the marks of fields and components that became valid.
            revalidate() {
                const seen = new Set();
                this.root.querySelectorAll("[aria-invalid='true'], [data-wc-invalid]").forEach((target) => {
                    if (target.hasAttribute("data-wc-component")) {
                        if (this.componentValid(target)) {
                            const parts = this.componentParts(target);
                            this.clearInvalid(parts.targets, parts.key);
                        }
                        return;
                    }
                    const parts = this.fieldParts(target);
                    if (seen.has(parts.key)) return;
                    seen.add(parts.key);
                    const valid = target.type === "radio" ? parts.targets.some((radio) => radio.checked) : this.fieldValid(target);
                    if (valid) this.clearInvalid(parts.targets, parts.key);
                });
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
                    this.revalidate();
                    this.saveDraft();
                };

                this.root.addEventListener("change", changed);
                this.root.addEventListener("input", changed);
                // the first touch asks the back end's state once
                this.root.addEventListener("focusin", () => {
                    const backend = this.backend();
                    if (backend) backend.touch();
                }, { once: true });
                // the root is the form and the buttons are `type="submit"`
                this.root.addEventListener("submit", (event) => {
                    event.preventDefault();
                    this.submit();
                });
                // a button outside any form (a root that is not one) submits by click
                this.submitButtons.forEach((button) => {
                    button.addEventListener("click", (event) => {
                        if (button.form) return;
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
                    throw this.failure(this.copy.captchaMissing || "");
                }
                // a refresh the server asked for (`captchaRefresh`)
                const force = this.refreshCaptcha;
                this.refreshCaptcha = false;
                this.track("captcha_init", { phase: force ? "refresh" : "init" });
                if (force && typeof captcha.initCaptcha === "function") {
                    await captcha.initCaptcha(true);
                } else if (typeof captcha.getToken === "function") {
                    await captcha.getToken();
                } else if (typeof captcha.initCaptcha === "function") {
                    await captcha.initCaptcha();
                }

                const metrics = captcha.getMetrics();
                if (!metrics || !metrics.securityToken) throw this.failure(this.copy.captchaMissing || "");
                return metrics;
            }

            session() {
                return {
                    page_url: window.location.href,
                    page_path: window.location.pathname || "/",
                    page_title: (window.document && window.document.title) || null,
                    page_id: (window.document && window.document.body && window.document.body.dataset && window.document.body.dataset.page) || null,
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
                if (source.startsWith("$session.")) {
                    const value = get(this.session(), source.slice(9));
                    return value == null ? null : value;
                }
                if (source === "$now") return new Date().toISOString();
                if (source === "$captcha") return this.captcha();
                if (source === "$form") {
                    // the `FormFields` group's fields, as a form submit would send them
                    const scope = this.root.querySelector("[data-wc-fields]") || this.root;
                    const fields = {};
                    scope.querySelectorAll("input[name], select[name], textarea[name]").forEach((field) => {
                        if (field.disabled || ["submit", "button", "reset", "file"].includes(field.type)) return;
                        if ((field.type === "checkbox" || field.type === "radio") && !field.checked) return;
                        fields[field.name] = field.value;
                    });
                    return fields;
                }
                if (source.startsWith("$field.")) {
                    const optional = source.endsWith("?");
                    const value = this.field(source.slice(7, optional ? -1 : undefined));
                    return optional && !value ? null : value;
                }
                if (source.startsWith("$number.")) return Number(this.field(source.slice(8)) || 0);
                if (source.startsWith("$component.")) {
                    // `$component.name`, or a path in its value: `$component.offer.offer`
                    const [name, ...path] = source.slice(11).split(".");
                    const entry = this.components.get(name);
                    const value = entry && typeof entry.component.value === "function" ? entry.component.value() : null;
                    if (!path.length) return value;
                    const part = get(value, path.join("."));
                    return part === undefined ? null : part;
                }
                if (source.startsWith("$provider.")) {
                    // a page script's value: `$provider.analytics.attribution`
                    const path = source.slice(10).split(".");
                    const name = path.pop();
                    const owner = path.length ? get(window, path.join(".")) : window;
                    try {
                        const value = owner ? owner[name] : undefined;
                        const result = typeof value === "function" ? await value.call(owner) : value;
                        return result === undefined ? null : result;
                    } catch (_) {
                        return null;
                    }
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
                if (this.root.dataset.state !== "ready") return;
                // a component may take the submit over (steps: Enter on an
                // earlier step moves on instead of sending)
                for (const { component } of this.components.values()) {
                    if (typeof component.interceptSubmit === "function" && component.interceptSubmit() === true) return;
                }
                this.track("form_submit_attempt");
                if (!this.validate()) {
                    this.track("form_validation_blocked");
                    return;
                }

                const error = this.root.querySelector("[data-wc-error]");
                const success = this.root.querySelector("[data-wc-success]");
                if (error) error.hidden = true;
                if (success) success.hidden = true;

                this.setState("sending");
                this.submitButtons.forEach((button) => { button.textContent = this.copy.sending || button.textContent; });
                const submit = this.config.submit || {};
                const backend = this.backend();

                try {
                    if (this.mock) {
                        this.lastBody = await this.fill(submit.body || {});
                        await sleep(this.mock.delayMS || 0);
                        this.succeeded(false);
                        return;
                    }
                    try {
                        await this.send(backend, submit);
                    } catch (failure) {
                        // the captcha's token was refused: once more with a fresh one
                        if (!this.matches(failure, this.config.captchaRefresh)) throw failure;
                        this.refreshCaptcha = true;
                        await this.send(backend, submit);
                    }
                } catch (failure) {
                    this.failed(failure);
                }
            }

            async send(backend, submit) {
                if (backend) {
                    await this.submitThrough(backend, submit);
                    return;
                }
                const body = await this.fill(submit.body || {});
                await this.post(submit.url, body, submit.headers);
                this.lastBody = body;
                this.succeeded(false);
            }

            /// Through the page's `SiteBackend`: held while the back end
            /// cannot take it, the body built again on every attempt.
            async submitThrough(backend, submit) {
                const handle = backend.submit({
                    url: submit.url,
                    headers: submit.headers,
                    body: async () => {
                        this.lastBody = await this.fill(submit.body || {});
                        return this.lastBody;
                    },
                    onHeld: (info) => this.held(info),
                    onAttempt: () => {
                        if (this.root.dataset.state !== "waiting") return;
                        this.setState("sending");
                        this.submitButtons.forEach((button) => { button.textContent = this.copy.sending || button.textContent; });
                    },
                    confirm: () => this.confirmResend(),
                });
                this.handle = handle;

                try {
                    const result = await handle.promise;
                    const json = result.json || {};
                    if (result.ok === false || !get(json, this.config.successPath || "success")) {
                        const failure = new Error(get(json, this.config.messagePath || "message") || result.text || String(result.status || ""));
                        failure.status = result.status;
                        failure.json = json;
                        throw failure;
                    }
                    this.succeeded(result.waited > 0);
                } catch (failure) {
                    if (failure && failure.cancelled) {
                        this.hideHeld();
                        this.restoreLabels();
                        this.setState("ready");
                        return;
                    }
                    throw failure;
                } finally {
                    this.handle = null;
                }
            }

            restoreLabels() {
                this.submitButtons.forEach((button) => { button.textContent = this.labels.get(button); });
            }

            succeeded(afterWait) {
                const submit = this.config.submit || {};
                const success = this.root.querySelector("[data-wc-success]");
                this.hideHeld();
                this.restoreLabels();
                const backend = this.backend();
                if (backend) backend.draft.clear(this.draftId());
                this.components.forEach(({ component }) => {
                    if (typeof component.sent === "function") component.sent();
                });
                this.track("form_submit_success");
                if (afterWait) this.notify("success", this.copy.sentAfterWaitTitle, this.copy.sentAfterWaitMessage);

                if (Array.isArray(submit.resetAfterSuccess)) {
                    this.reset(submit.resetAfterSuccess);
                    this.setState("ready");
                    if (success) success.hidden = false;
                } else {
                    this.setState("sent");
                    this.focusShown("sent");
                }
            }

            failed(failure) {
                const error = this.root.querySelector("[data-wc-error]");
                this.hideHeld();
                this.restoreLabels();
                this.setState("ready");

                // a known answer (`outcomes`): its own toast
                const outcome = this.outcomeFor(failure);
                if (outcome) {
                    this.track(outcome.event || "form_submit_failure", outcome.event ? {} : { reason: "server_error" });
                    if (error) {
                        error.textContent = (this.copy.submitFailedPrefix || "") + outcome.message;
                        error.hidden = false;
                    } else {
                        this.notify(outcome.kind || "warning", outcome.title, outcome.message, outcome.reportSubject, failure);
                    }
                    return;
                }

                const reason = failure && failure.network ? "network" : failure && failure.json ? "server_error" : String((failure && failure.message) || failure || "").slice(0, 64);
                this.track("form_submit_failure", { reason });
                const text = this.failureText(failure, this.copy.submitFailedMessage);
                // one channel: the inline alert when the page has one, else a toast
                if (error) {
                    error.textContent = (this.copy.submitFailedPrefix || "") + text;
                    error.hidden = false;
                } else {
                    this.notify("error", this.copy.submitFailedTitle, text, this.copy.submitReportSubject, failure);
                }
            }

            /// The block a waiting submission shows: the page's own
            /// (`[data-wc-held]`), else one placed before the submit button.
            heldElement() {
                if (this.heldBlock) return this.heldBlock;
                let block = this.root.querySelector("[data-wc-held]");
                if (!block) {
                    block = document.createElement("div");
                    block.setAttribute("data-wc-held", "");
                    const anchor = this.submitButtons[0];
                    if (anchor && anchor.parentNode) anchor.parentNode.insertBefore(block, anchor);
                    else this.root.appendChild(block);
                }
                block.classList.add("wc-form-flow__held");
                block.setAttribute("role", "status");
                block.setAttribute("aria-live", "polite");
                block.textContent = "";

                const message = document.createElement("p");
                message.setAttribute("data-wc-held-message", "");
                const actions = document.createElement("div");
                actions.className = "wc-form-flow__held-actions";
                const resend = document.createElement("button");
                resend.type = "button";
                resend.className = "wc-form-flow__held-action";
                resend.setAttribute("data-wc-resend", "");
                resend.textContent = this.copy.resendLabel || "";
                resend.hidden = true;
                const cancel = document.createElement("button");
                cancel.type = "button";
                cancel.className = "wc-form-flow__held-action";
                cancel.setAttribute("data-wc-cancel", "");
                cancel.textContent = this.copy.cancelLabel || "";
                cancel.addEventListener("click", () => {
                    if (this.confirming) this.confirming(false);
                    else if (this.handle) this.handle.cancel();
                });
                resend.addEventListener("click", () => {
                    if (this.confirming) this.confirming(true);
                });
                actions.append(resend, cancel);
                block.append(message, actions);
                this.heldBlock = block;
                return block;
            }

            held(info) {
                this.setState("waiting");
                this.submitButtons.forEach((button) => { button.textContent = this.copy.waiting || button.textContent; });
                const block = this.heldElement();
                block.querySelector("[data-wc-held-message]").textContent =
                    info && info.state === "offline" ? this.copy.heldOfflineMessage : this.copy.heldMessage;
                block.querySelector("[data-wc-resend]").hidden = true;
                block.hidden = false;
            }

            /// Asked when a submission waited long: true sends it now.
            confirmResend() {
                return new Promise((resolve) => {
                    const block = this.heldElement();
                    block.querySelector("[data-wc-held-message]").textContent = this.copy.confirmResend || "";
                    block.querySelector("[data-wc-resend]").hidden = false;
                    block.hidden = false;
                    this.confirming = (answer) => {
                        this.confirming = null;
                        block.querySelector("[data-wc-resend]").hidden = true;
                        resolve(answer);
                    };
                    block.querySelector("[data-wc-resend]").focus();
                });
            }

            hideHeld() {
                this.confirming = null;
                if (this.heldBlock) this.heldBlock.hidden = true;
            }

            /// Focus moves to the block a state shows (the button that had
            /// it is hidden now), so the outcome is read out.
            focusShown(state) {
                const shown = Array.from(this.root.querySelectorAll("[data-wc-show]")).find((element) =>
                    !element.hidden && element.getAttribute("data-wc-show").split(/\s+/).includes(state)
                );
                if (!shown) return false;
                if (!shown.hasAttribute("tabindex")) shown.setAttribute("tabindex", "-1");
                shown.focus();
                return true;
            }

            async start() {
                this.fillToday();
                this.primeInvalid();
                this.bind();
                this.setState("loading");

                const backend = this.backend();
                if (backend) backend.use("submission");

                const captcha = this.config.captcha && window[this.config.captcha];
                if (captcha && typeof captcha.initCaptcha === "function") {
                    captcha.initCaptcha().catch(() => {});
                }

                try {
                    this.data = await this.load();
                    this.render();
                    this.startComponents();
                    this.restoreDraft();
                    this.setState("ready");
                } catch (failure) {
                    this.setState("failed");
                    const text = this.failureText(failure, this.copy.loadFailedMessage);
                    // one channel: the page's failed block (`FormFlow.loadFailed`), else a toast
                    const message = this.root.querySelector("[data-wc-load-error]");
                    if (message) {
                        message.textContent = text;
                        this.focusShown("failed");
                    } else {
                        this.notify("error", this.copy.loadFailedTitle, text, this.copy.loadReportSubject, failure);
                    }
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
