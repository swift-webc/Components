public extension AddressLookup {
    /// Registers the `address` component with `FormFlow`
    /// (`window.wcFormFlowComponents`). States on the element
    /// (`data-state`): `idle`, `loading`, `found`, `manual`.
    static let runtimeSource = #"""
    (() => {
        const registry = (window.wcFormFlowComponents = window.wcFormFlowComponents || {});
        if (registry.address) return;

        const POSTCODE = /^[1-9][0-9]{3}[A-Z]{2}$/;

        /// `1234 AB` while typing, the caret kept after the same characters.
        function formatPostcode(raw, caret) {
            const upper = String(raw || "").toUpperCase();
            let before = 0;
            let kept = "";
            for (let i = 0; i < upper.length; i += 1) {
                const ch = upper[i];
                if (!/[0-9A-Z]/.test(ch)) continue;
                if (kept.length >= 6) break;
                kept += ch;
                if (i < caret) before += 1;
            }
            const value = kept.length > 4 ? kept.slice(0, 4) + " " + kept.slice(4) : kept;
            const position = Math.min(before, kept.length) + (kept.length > 4 && before > 4 ? 1 : 0);
            return { value, compact: kept, caret: position };
        }

        /// The number and any letter or addition: `12`, `12a`, `12-2`.
        function parseNumber(raw) {
            const match = String(raw || "").trim().match(/^(\d+)\s*[-\s]?\s*([A-Za-z0-9]*)$/);
            return match ? { number: match[1], addition: match[2] || "" } : null;
        }

        registry.address = (element) => {
            const part = (role) => element.querySelector(`[data-wc-address-part="${role}"]`);
            const postcode = part("postcode");
            const number = part("number");
            const street = part("street");
            const place = part("place");
            const status = element.querySelector("[data-wc-address-status]");
            const provider = element.getAttribute("data-wc-provider") || "";
            let copy = {};
            try { copy = JSON.parse((element.querySelector("[data-wc-address-copy]") || {}).textContent || "{}"); } catch (_) {}

            let sequence = 0;
            let timer = null;

            const announce = (text) => { if (status) status.textContent = text || ""; };
            const report = (state) => element.dispatchEvent(new CustomEvent("wc-address-lookup", { bubbles: true, detail: { status: state } }));

            function setState(state) {
                element.setAttribute("data-state", state);
                const manual = state === "manual";
                [street, place].forEach((field) => {
                    field.readOnly = !manual;
                    field.placeholder = manual ? copy.manualPlaceholder || "" : copy.automaticPlaceholder || "";
                });
            }

            function clearFound() {
                street.value = "";
                place.value = "";
            }

            async function query(filters) {
                const url = new URL(provider);
                url.searchParams.set("q", "*");
                filters.forEach((filter) => url.searchParams.append("fq", filter));
                url.searchParams.append("fq", "type:adres");
                url.searchParams.set("fl", "straatnaam,woonplaatsnaam,huisnummer,huisletter,huisnummertoevoeging,postcode");
                url.searchParams.set("rows", "10");
                const response = await fetch(url.toString(), { headers: { Accept: "application/json" } });
                if (!response.ok) throw new Error(`lookup ${response.status}`);
                const json = await response.json();
                return (json && json.response && json.response.docs) || [];
            }

            async function lookup() {
                const code = formatPostcode(postcode.value, 0).compact;
                const parsed = parseNumber(number.value);
                if (!POSTCODE.test(code) || !parsed) {
                    if (element.getAttribute("data-state") !== "manual") {
                        clearFound();
                        setState("idle");
                        announce("");
                    }
                    return;
                }

                const mine = (sequence += 1);
                setState("loading");
                announce(copy.looking);
                try {
                    let docs = await query([`postcode:${code}`, `huisnummer:${parsed.number}`]);
                    if (mine !== sequence) return;
                    let outcome = "found";
                    if (!docs.length) {
                        docs = await query([`postcode:${code}`]);
                        if (mine !== sequence) return;
                        outcome = "postcode";
                    }
                    const addition = parsed.addition.toLowerCase();
                    const doc = docs.find((item) =>
                        String((item.huisletter || "") + (item.huisnummertoevoeging || "")).toLowerCase() === addition
                    ) || docs[0];
                    if (!doc || !doc.straatnaam || !doc.woonplaatsnaam) {
                        clearFound();
                        setState("manual");
                        announce(copy.manual);
                        report("manual");
                        return;
                    }
                    street.value = doc.straatnaam;
                    place.value = doc.woonplaatsnaam;
                    setState("found");
                    announce(outcome === "found" ? copy.found : copy.foundPostcode);
                    report(outcome);
                } catch (_) {
                    if (mine !== sequence) return;
                    setState("manual");
                    announce(copy.manual);
                    report("error");
                }
            }

            function schedule() {
                clearTimeout(timer);
                timer = setTimeout(lookup, 300);
            }

            let composing = false;
            postcode.addEventListener("compositionstart", () => { composing = true; });
            postcode.addEventListener("compositionend", () => { composing = false; postcode.dispatchEvent(new Event("input")); });
            postcode.addEventListener("input", (event) => {
                if (composing || (event && (event.inputType === "insertReplacementText" || event.inputType === "insertFromAutoFill"))) {
                    schedule();
                    return;
                }
                const caret = postcode.selectionStart == null ? postcode.value.length : postcode.selectionStart;
                const formatted = formatPostcode(postcode.value, caret);
                if (formatted.value !== postcode.value) {
                    postcode.value = formatted.value;
                    if (document.activeElement === postcode && typeof postcode.setSelectionRange === "function") {
                        postcode.setSelectionRange(formatted.caret, formatted.caret);
                    }
                }
                schedule();
            });
            postcode.addEventListener("blur", () => {
                const formatted = formatPostcode(postcode.value, postcode.value.length);
                if (formatted.value !== postcode.value) postcode.value = formatted.value;
            });
            number.addEventListener("input", schedule);

            return {
                valid() {
                    return POSTCODE.test(formatPostcode(postcode.value, 0).compact) &&
                        !!parseNumber(number.value) &&
                        !!street.value.trim() &&
                        !!place.value.trim();
                },
                invalidMessage() {
                    return copy.incomplete || "";
                },
                focusTarget() {
                    return [postcode, number, street, place].find((field) => !field.readOnly && !String(field.value || "").trim()) || postcode;
                },
                value() {
                    return {
                        postcode: formatPostcode(postcode.value, 0).value || null,
                        huisnummer: String(number.value || "").trim() || null,
                        straatnaam: street.value.trim() || null,
                        place: place.value.trim() || null,
                    };
                },
                sent() {
                    sequence += 1;
                },
            };
        };
    })();
    """#
}
