public extension SiteBackend {
    /// The runtime's body; `source(for:)` puts the model's `config` before
    /// it. Plain JavaScript, no dependencies. Every network call of a page
    /// that adopted the layer passes through here.
    static let runtimeBody = #"""
    if (window[config.globalName] && window[config.globalName].initialized) return;

    const NORMAL = "normal";
    const STATES = ["normal", "readonly", "maintenance", "unavailable", "offline"];
    const BANNER_ID = "wc-backend-state";

    let state = NORMAL;
    let retryAfterMS = 0;
    let pollDelay = config.pollMS;
    let pollTimer = null;
    let statusInFlight = null;
    let lastStatusAt = 0;
    let touched = false;
    const uses = new Set();
    const listeners = new Set();
    const held = new Set();

    const environment = (() => {
        const host = String((window.location && window.location.hostname) || "");
        const rule = (config.environments || []).find((entry) => host.endsWith(entry.hostSuffix));
        return rule ? rule.name : "live";
    })();

    const capabilities = new Map((config.capabilities || []).map((entry) => [entry.id, entry]));

    const visible = () => !document.visibilityState || document.visibilityState === "visible";

    function uuid() {
        if (window.crypto && typeof window.crypto.randomUUID === "function") return window.crypto.randomUUID();
        return "k-" + Date.now().toString(36) + "-" + Math.random().toString(36).slice(2, 12);
    }

    function retryAfterFrom(response, json) {
        const header = response && response.headers && typeof response.headers.get === "function"
            ? Number(response.headers.get("Retry-After"))
            : NaN;
        const fromJSON = json && Number(json.retry_after);
        const seconds = Number.isFinite(header) && header > 0 ? header : (Number.isFinite(fromJSON) && fromJSON > 0 ? fromJSON : 0);
        return seconds * 1000;
    }

    // MARK: state

    function notifier() {
        const name = config.notifier;
        const global = name && window[name];
        return global && typeof global.show === "function" ? global : null;
    }

    function banner(previous) {
        const notify = notifier();
        if (!notify) return;
        // only pages that send something show the state
        if (!uses.has("submission") && held.size === 0) return;

        if (state === NORMAL) {
            if (typeof notify.dismiss === "function") notify.dismiss(BANNER_ID);
            if (previous && previous !== NORMAL && previous !== "maintenance") {
                notify.show({
                    id: BANNER_ID + "-restored",
                    type: "success",
                    title: config.copy.restoredTitle,
                    message: config.copy.restoredMessage,
                });
            }
            return;
        }

        notify.show({
            id: BANNER_ID,
            type: state === "offline" ? "warning" : "info",
            title: config.copy[state + "Title"],
            message: config.copy[state + "Message"],
            persistent: true,
            dismissable: true,
        });
    }

    function setState(next, retryAfter) {
        if (!STATES.includes(next)) return;
        retryAfterMS = retryAfter || 0;
        if (next === state) {
            schedule();
            return;
        }

        const previous = state;
        state = next;
        pollDelay = config.pollMS;

        const detail = { state, previous, retryAfterMS };
        listeners.forEach((listener) => {
            try { listener(detail); } catch (_) {}
        });
        try { window.dispatchEvent(new CustomEvent("wc-backend:state", { detail })); } catch (_) {}

        banner(previous);
        schedule();
        if (state === NORMAL) releaseAll();
    }

    function schedule() {
        if (pollTimer) {
            clearTimeout(pollTimer);
            pollTimer = null;
        }
        // nothing to watch: normal and nothing waiting, a hidden tab, or a
        // page that sends nothing (beacons alone do not keep it asking)
        if ((state === NORMAL && held.size === 0) || !visible()) return;
        if (held.size === 0 && !uses.has("submission")) return;

        const wait = Math.max(pollDelay, retryAfterMS);
        pollTimer = setTimeout(async () => {
            pollTimer = null;
            pollDelay = Math.min(pollDelay * 2, config.pollMaxMS);
            await checkStatus({ force: true });
            // normal again but something still waits: try it (its own failure holds it again)
            if (state === NORMAL) releaseAll();
            schedule();
        }, wait);
    }

    /// Asks the edge's status document. Throttled to one request per
    /// second unless forced; concurrent callers share one request.
    function checkStatus(options) {
        if (!config.statusPath) return Promise.resolve(state);
        const force = options && options.force;
        if (!force && Date.now() - lastStatusAt < 1000) return Promise.resolve(state);
        if (statusInFlight) return statusInFlight;

        statusInFlight = (async () => {
            lastStatusAt = Date.now();
            try {
                const response = await timedFetch(config.statusPath, {
                    method: "GET",
                    cache: "no-store",
                    credentials: "same-origin",
                    headers: { Accept: "application/json" },
                });
                // a host without the edge's status (an internal build) is normal
                if (response.status === 404) {
                    setState(NORMAL);
                } else if (!response.ok) {
                    setState("unavailable", retryAfterFrom(response, null));
                } else {
                    const json = await response.json().catch(() => ({}));
                    const next = json.maintenance ? "maintenance" : (json.readonly ? "readonly" : NORMAL);
                    if (next === NORMAL && state === "unavailable" && held.size > 0) {
                        // the edge has no switch on, but the back end itself
                        // did not answer: stay unavailable until a real call
                        // gets through (call() moves it back), and probe now
                        setState("unavailable", retryAfterFrom(response, json));
                        releaseAll();
                    } else {
                        setState(next, retryAfterFrom(response, json));
                    }
                }
            } catch (_) {
                setState(navigator.onLine === false ? "offline" : "unavailable");
            } finally {
                statusInFlight = null;
            }
            return state;
        })();
        return statusInFlight;
    }

    // MARK: calls

    /// Why a call failed: `transient` failures are held or retried,
    /// others fail at once (a refused submission, a bad request).
    function failure(message, extra) {
        const error = new Error(message || "request failed");
        Object.assign(error, extra || {});
        return error;
    }

    async function readJSON(response) {
        const text = typeof response.text === "function" ? await response.text() : "";
        let json = null;
        try { json = text ? JSON.parse(text) : null; } catch (_) { json = null; }
        return { text, json };
    }

    /// Looks at an answer and moves the state when it says the back end
    /// is resting or gone. Returns the transient state, or null.
    function observe(response, json) {
        const status = response.status;
        if (status === 503 && json && json.error === "temporarily_unavailable") {
            const next = json.maintenance ? "maintenance" : "readonly";
            setState(next, retryAfterFrom(response, json));
            return next;
        }
        if (status === 502 || status === 503 || status === 504) {
            setState("unavailable", retryAfterFrom(response, json));
            return "unavailable";
        }
        return null;
    }

    /// `fetch` with the configured time limit: a call that hangs is
    /// aborted, so it fails like a lost connection (held, retried) instead
    /// of waiting minutes for a proxy. A caller's own signal is left alone.
    function timedFetch(url, init) {
        const limit = Number(config.requestTimeoutMS) || 0;
        if (!limit || (init && init.signal) || typeof AbortController !== "function") return fetch(url, init);
        const controller = new AbortController();
        const timer = setTimeout(() => controller.abort(), limit);
        return fetch(url, Object.assign({}, init || {}, { signal: controller.signal }))
            .finally(() => clearTimeout(timer));
    }

    async function call(url, init, kind) {
        let response;
        try {
            response = await timedFetch(url, init);
        } catch (cause) {
            const next = navigator.onLine === false ? "offline" : "unavailable";
            setState(next);
            throw failure((cause && cause.message) || "network", { transient: true, network: true, state: next, kind });
        }
        const { text, json } = await readJSON(response);
        const transient = observe(response, json);
        if (transient) {
            throw failure((json && json.message) || response.statusText || "unavailable", {
                transient: true, status: response.status, state: transient, json, text, kind,
            });
        }
        // an answer got through: the back end is there again
        if (state === "unavailable" || state === "offline") setState(NORMAL);
        return { response, status: response.status, ok: response.ok, json, text };
    }

    /// A pass-through `fetch` for runtimes that keep their own response
    /// handling (captcha): the response comes back unchanged, the layer
    /// only watches it.
    async function observedFetch(url, init) {
        let response;
        try {
            response = await timedFetch(url, init);
        } catch (cause) {
            setState(navigator.onLine === false ? "offline" : "unavailable");
            throw cause;
        }
        if (response.status === 502 || response.status === 503 || response.status === 504) {
            const copy = typeof response.clone === "function" ? response.clone() : null;
            const json = copy ? await copy.json().catch(() => null) : null;
            observe(response, json);
        }
        return response;
    }

    /// A declared capability by id, or by its URL.
    function capabilityFor(target) {
        if (capabilities.has(target)) return capabilities.get(target);
        for (const capability of capabilities.values()) {
            if (capability.url === target) return capability;
        }
        return null;
    }

    function resolveURL(target) {
        const capability = capabilities.get(target);
        return capability ? capability.url : target;
    }

    async function read(target, init) {
        return call(resolveURL(target), Object.assign({ method: "GET", headers: { Accept: "application/json" } }, init || {}), "read");
    }

    async function token(target, init) {
        return call(resolveURL(target), Object.assign({ method: "GET", cache: "no-store", headers: { Accept: "application/json" } }, init || {}), "token");
    }

    /// Fire and forget, tagged with the environment. Dropped (false) when
    /// the state is not normal.
    function beacon(target, payload) {
        if (state !== NORMAL) return false;
        const url = resolveURL(target);
        const body = JSON.stringify(
            payload && typeof payload === "object" && !Array.isArray(payload)
                ? Object.assign({ env: environment }, payload)
                : { env: environment, payload }
        );
        try {
            if (navigator.sendBeacon && navigator.sendBeacon(url, new Blob([body], { type: "text/plain" }))) return true;
        } catch (_) {}
        fetch(url, { method: "POST", body, keepalive: true, headers: { "Content-Type": "text/plain" } }).catch(() => {});
        return true;
    }

    // MARK: held submissions

    function releaseAll() {
        held.forEach((entry) => entry.release());
    }

    /// Sends a submission; holds it while the back end cannot take it.
    ///
    /// options: `url` (or a capability id), `body` (a value, or a function
    /// returning one, called again on every attempt so a held submission
    /// carries what the form says now), `headers`, `onHeld(info)`,
    /// `onAttempt()`, `confirm()` (a promise of true or false, asked when
    /// it waited longer than `confirmAfterMS`).
    ///
    /// Returns `{ promise, cancel, key }`. The promise resolves with the
    /// answer, or rejects with a non-transient failure or `cancelled`.
    function submit(options) {
        const key = options.key || uuid();
        const url = resolveURL(options.url);
        let heldSince = 0;
        let settled = false;
        let waiting = false;
        let resolve;
        let reject;
        const promise = new Promise((ok, fail) => { resolve = ok; reject = fail; });

        const entry = {
            release() {
                if (settled || !waiting) return;
                waiting = false;
                held.delete(entry);
                proceed();
            },
        };

        function hold(info) {
            if (!heldSince) heldSince = Date.now();
            waiting = true;
            held.add(entry);
            banner();
            if (typeof options.onHeld === "function") {
                try { options.onHeld(Object.assign({ state, since: heldSince }, info || {})); } catch (_) {}
            }
            schedule();
        }

        function finish(fn, value) {
            if (settled) return;
            settled = true;
            waiting = false;
            held.delete(entry);
            fn(value);
            schedule();
        }

        async function proceed() {
            if (settled) return;
            // long wait: ask before sending what was meant long ago
            if (heldSince && Date.now() - heldSince > config.confirmAfterMS && typeof options.confirm === "function") {
                let go = false;
                try { go = await options.confirm(); } catch (_) { go = false; }
                if (!go) {
                    finish(reject, failure("cancelled", { cancelled: true }));
                    return;
                }
                heldSince = Date.now();
            }

            await checkStatus();
            if (state === "readonly" || state === "maintenance" || state === "offline") {
                hold();
                return;
            }

            if (typeof options.onAttempt === "function") {
                try { options.onAttempt(); } catch (_) {}
            }

            let body;
            try {
                body = typeof options.body === "function" ? await options.body() : options.body;
            } catch (cause) {
                finish(reject, cause);
                return;
            }

            try {
                // the key only goes to a service that declared it takes it:
                // an unknown header fails the CORS preflight elsewhere
                const keyed = capabilityFor(options.url);
                const result = await call(url, {
                    method: options.method || "POST",
                    headers: Object.assign(
                        { "Content-Type": "application/json" },
                        keyed && keyed.idempotent ? { "Idempotency-Key": key } : {},
                        options.headers || {}
                    ),
                    body: typeof body === "string" ? body : JSON.stringify(body),
                }, "submission");
                finish(resolve, Object.assign(result, { key, waited: heldSince ? Date.now() - heldSince : 0 }));
            } catch (cause) {
                if (cause && cause.transient) {
                    hold({ failure: cause });
                } else {
                    finish(reject, cause);
                }
            }
        }

        proceed();

        return {
            key,
            promise,
            cancel() { finish(reject, failure("cancelled", { cancelled: true })); },
        };
    }

    // MARK: drafts

    const draft = {
        key(id) { return config.draftPrefix + id + ":" + ((window.location && window.location.pathname) || ""); },
        save(id, data) {
            try { window.sessionStorage.setItem(draft.key(id), JSON.stringify(data)); } catch (_) {}
        },
        load(id) {
            try {
                const text = window.sessionStorage.getItem(draft.key(id));
                return text ? JSON.parse(text) : null;
            } catch (_) {
                return null;
            }
        },
        clear(id) {
            try { window.sessionStorage.removeItem(draft.key(id)); } catch (_) {}
        },
    };

    // MARK: lifecycle

    document.addEventListener("visibilitychange", () => {
        if (!visible()) {
            schedule();
            return;
        }
        if (state !== NORMAL || held.size > 0) checkStatus({ force: true }).then(schedule);
    });
    window.addEventListener("online", () => { checkStatus({ force: true }); });
    window.addEventListener("offline", () => { setState("offline"); });

    window[config.globalName] = {
        initialized: true,
        environment,
        get state() { return state; },
        get held() { return held.size; },
        capability(id) { return capabilities.get(id) || null; },
        /// A component on this page uses a kind (`submission` shows the banner).
        use(kind) { uses.add(kind); },
        /// The first touch of a back-end feature: one status check.
        touch() {
            if (touched) return Promise.resolve(state);
            touched = true;
            return checkStatus();
        },
        on(listener) {
            listeners.add(listener);
            return () => listeners.delete(listener);
        },
        checkStatus,
        submit,
        read,
        token,
        beacon,
        fetch: observedFetch,
        draft,
    };
    """#
}
