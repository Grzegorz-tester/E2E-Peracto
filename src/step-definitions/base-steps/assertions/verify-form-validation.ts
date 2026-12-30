import { DataTable, Then } from "@cucumber/cucumber";
import { Locator } from "playwright";
import { ScenarioWorld } from "../../setup/world";
import { ElementKey } from "../../../env/global";
import { describeElement, getElementLocator } from "../../support-functions/web-element-helper";
import { waitFor } from "../../support-functions/wait-for-behaviour";
import { resolveTestValue } from "../../support-functions/test-values";
import {
    contrastRatio,
    describeFieldState,
    hasErrorIcon,
    isRedColour,
    readFieldValidationState,
} from "../../support-functions/form-validation";

// Client-side form validation assertions (field errors, error summaries,
// focus, styling, accessibility wiring). Built for Watco WAT-389
// (2026-12-22) against the shared Peracto front-end validation module; see
// support-functions/form-validation.ts for the markup they read. Every
// element is a mapping key, so any project using the same module can reuse
// them.

const locate = (world: ScenarioWorld, elementKey: ElementKey): Locator => {
    const { screen: { page }, globalConfig } = world;
    const selector = getElementLocator(page, elementKey, globalConfig);
    if (!selector) {
        throw new Error(`No selector mapped for "${elementKey}" on this page or in common.json`);
    }
    return page.locator(selector).first();
};

const normalise = (text: string) => text.replace(/\s+/g, " ").trim();

const expectFieldError = async (world: ScenarioWorld, elementKey: ElementKey, rawExpectedText?: string) => {
    const field = locate(world, elementKey);
    const expectedText = rawExpectedText === undefined ? undefined : resolveTestValue(rawExpectedText, world.globalConfig);
    await waitFor(async () => {
        const state = await readFieldValidationState(field);
        return state.invalid && state.errorVisible && (expectedText === undefined || state.errorText === normalise(expectedText));
    }, {
        timeout: 10000,
        wait: 250,
        expected: `"${elementKey}" to be invalid and show ${expectedText === undefined ? "an error" : `the error "${expectedText}"`}`,
        describeActual: async () => describeFieldState(await readFieldValidationState(field)),
    });
};

Then(/^the "([^"]*)" field should show the validation error "(.*)"$/, async function (this: ScenarioWorld, elementKey: ElementKey, expectedText: string) {
    await expectFieldError(this, elementKey, expectedText);
});

Then(/^the "([^"]*)" field should show a validation error$/, async function (this: ScenarioWorld, elementKey: ElementKey) {
    await expectFieldError(this, elementKey);
});

Then(/^these fields should show a validation error:$/, async function (this: ScenarioWorld, table: DataTable) {
    const failures: string[] = [];
    for (const [elementKey] of table.raw()) {
        try {
            await expectFieldError(this, elementKey);
        } catch (error) {
            failures.push(`"${elementKey}": ${error instanceof Error ? error.message.replace(/\n/g, " ") : String(error)}`);
        }
    }
    if (failures.length) {
        throw new Error(`${failures.length} field(s) did not show a validation error:\n${failures.join("\n")}`);
    }
});

// Holds for a moment before passing: an error that should NOT appear may
// still be on its way (validation runs on blur/submit handlers).
Then(/^the "([^"]*)" field should show no validation error$/, async function (this: ScenarioWorld, elementKey: ElementKey) {
    const field = locate(this, elementKey);
    await waitFor(async () => {
        const state = await readFieldValidationState(field);
        return !state.invalid && !state.errorVisible;
    }, {
        timeout: 10000,
        wait: 250,
        expected: `"${elementKey}" to show no validation error`,
        describeActual: async () => describeFieldState(await readFieldValidationState(field)),
    });
    await new Promise((resolve) => setTimeout(resolve, 750));
    const state = await readFieldValidationState(field);
    if (state.invalid || state.errorVisible) {
        throw new Error(`Expected: "${elementKey}" to show no validation error\nFound: ${describeFieldState(state)} (appeared after a short wait)`);
    }
});

// No field inside the form shows an error, apart from those named.
Then(/^no field in the "([^"]*)" should show a validation error(?: other than the "([^"]*)")?$/, async function (this: ScenarioWorld, formKey: ElementKey, exceptKey?: string) {
    const { screen: { page }, globalConfig } = this;
    const form = locate(this, formKey);
    const exceptSelector = exceptKey ? getElementLocator(page, exceptKey, globalConfig) : undefined;
    await new Promise((resolve) => setTimeout(resolve, 750));
    const offending = await form.evaluate((formEl, except) => {
        const exceptEl = except ? document.querySelector(except) : null;
        return [...formEl.querySelectorAll("input, select, textarea")]
            .filter((el) => el !== exceptEl)
            .filter((el) => el.getAttribute("aria-invalid") === "true" || el.classList.contains("is-invalid"))
            .map((el) => (el as HTMLInputElement).name || el.id);
    }, exceptSelector ?? null);
    if (offending.length) {
        throw new Error(`Expected no other field in "${formKey}" to be invalid\nFound invalid: ${offending.join(", ")}`);
    }
});

// Red border plus an error icon the field only has while invalid (a
// select's always-present dropdown arrow doesn't count). Checks rendered
// styles, not just a class, per the WAT-389 brief.
Then(/^the "([^"]*)" field should have an error outline and icon$/, async function (this: ScenarioWorld, elementKey: ElementKey) {
    const field = locate(this, elementKey);
    // Only the invalid state is required here, not an inline message: some
    // fields (Watco's VAT number) show their error in a separate element.
    await waitFor(async () => (await readFieldValidationState(field)).invalid, {
        timeout: 10000,
        wait: 250,
        expected: `"${elementKey}" to be marked invalid`,
        describeActual: async () => describeFieldState(await readFieldValidationState(field)),
    });
    // Border colour animates in (Bootstrap's .15s transition), so poll
    // briefly before reading the final styles.
    const problemsNow = async () => {
        const state = await readFieldValidationState(field);
        const problems: string[] = [];
        if (!isRedColour(state.borderColor)) problems.push(`border colour is ${state.borderColor}, not red`);
        if (!hasErrorIcon(state)) problems.push(`no error icon (background-image "${state.backgroundImage.slice(0, 80)}" matches the field's normal state)`);
        return problems;
    };
    let problems = await problemsNow();
    for (let attempt = 0; attempt < 10 && problems.length; attempt++) {
        await new Promise((resolve) => setTimeout(resolve, 200));
        problems = await problemsNow();
    }
    if (problems.length) {
        throw new Error(`Expected: "${elementKey}" to have a red outline and an error icon\nFound: ${problems.join("; ")}`);
    }
});

// Compares the list items of an error summary (or any list) in order.
Then(/^the "([^"]*)" should list exactly these entries:$/, async function (this: ScenarioWorld, elementKey: ElementKey, table: DataTable) {
    const list = locate(this, elementKey);
    const expected = table.raw().map(([text]) => normalise(resolveTestValue(text, this.globalConfig)));
    const read = async () => (await list.locator("li").allTextContents()).map(normalise);
    await waitFor(async () => JSON.stringify(await read()) === JSON.stringify(expected), {
        timeout: 10000,
        wait: 250,
        expected: `"${elementKey}" to list ${JSON.stringify(expected)}`,
        describeActual: async () => (await list.count()) ? JSON.stringify(await read()) : await describeElement(this.screen.page, getElementLocator(this.screen.page, elementKey, this.globalConfig)),
    });
});

Then(/^the "([^"]*)" field should have focus$/, async function (this: ScenarioWorld, elementKey: ElementKey) {
    const field = locate(this, elementKey);
    await waitFor(async () => field.evaluate((el) => el === document.activeElement), {
        timeout: 5000,
        wait: 200,
        expected: `"${elementKey}" to have focus`,
        describeActual: async () => this.screen.page.evaluate(() => {
            const el = document.activeElement;
            return el ? `focus is on <${el.tagName.toLowerCase()}> ${el.id ? `#${el.id}` : ""} ${(el as HTMLInputElement).name ?? ""}`.trim() : "nothing has focus";
        }),
    });
});

// The focused element is the first invalid field of the form.
Then(/^the first invalid field in the "([^"]*)" should have focus$/, async function (this: ScenarioWorld, formKey: ElementKey) {
    const form = locate(this, formKey);
    await waitFor(async () => form.evaluate((formEl) => {
        const first = formEl.querySelector("[aria-invalid='true'], .is-invalid");
        return !!first && first === document.activeElement;
    }), {
        timeout: 5000,
        wait: 200,
        expected: `the first invalid field in "${formKey}" to have focus`,
        describeActual: async () => form.evaluate((formEl) => {
            const first = formEl.querySelector("[aria-invalid='true'], .is-invalid") as HTMLInputElement | null;
            const active = document.activeElement as HTMLInputElement | null;
            return `first invalid field: ${first ? first.name || first.id : "none"}; focused: ${active ? active.name || active.id || active.tagName : "nothing"}`;
        }),
    });
});

// "Visible" for a field scrolled to after a failed submit: inside the
// viewport AND not hidden under a fixed/sticky header. toBeVisible() passes
// even when the header covers the field, so this compares bounding boxes.
Then(/^the focused element should be on screen and not covered by the "([^"]*)"$/, async function (this: ScenarioWorld, headerKey: ElementKey) {
    const { screen: { page }, globalConfig } = this;
    const headerSelector = getElementLocator(page, headerKey, globalConfig);
    // Let any smooth scroll finish before measuring.
    await page.waitForTimeout(1000);
    const result = await page.evaluate((selector) => {
        const el = document.activeElement;
        if (!el || el === document.body) return { ok: false, detail: "nothing has focus" };
        const box = el.getBoundingClientRect();
        const header = [...document.querySelectorAll(selector)].find((h) => h.getClientRects().length > 0);
        const headerBottom = header ? Math.max(0, header.getBoundingClientRect().bottom) : 0;
        const label = `${(el as HTMLInputElement).name || el.id || el.tagName}`;
        if (box.top < 0 || box.bottom > window.innerHeight) {
            return { ok: false, detail: `${label} is outside the viewport (top ${Math.round(box.top)}, bottom ${Math.round(box.bottom)}, viewport height ${window.innerHeight})` };
        }
        if (box.top < headerBottom - 1) {
            return { ok: false, detail: `${label} top is at ${Math.round(box.top)}px but the header covers down to ${Math.round(headerBottom)}px` };
        }
        return { ok: true, detail: "" };
    }, headerSelector);
    if (!result.ok) {
        throw new Error(`Expected: the focused field to be on screen and clear of "${headerKey}"\nFound: ${result.detail}`);
    }
});

// Screen-reader wiring: every invalid field carries aria-invalid="true" and
// an aria-describedby pointing at an error element that belongs to it
// (unique per field, holds text).
Then(/^every invalid field in the "([^"]*)" should be linked to its own error message$/, async function (this: ScenarioWorld, formKey: ElementKey) {
    const form = locate(this, formKey);
    const problems = await form.evaluate((formEl) => {
        const issues: string[] = [];
        const fields = [...formEl.querySelectorAll(".is-invalid, [aria-invalid='true']")];
        if (!fields.length) issues.push("no invalid fields found");
        const seen = new Set<string>();
        for (const field of fields) {
            const label = (field as HTMLInputElement).name || field.id;
            if (field.getAttribute("aria-invalid") !== "true") issues.push(`${label}: aria-invalid is "${field.getAttribute("aria-invalid")}"`);
            const describedBy = field.getAttribute("aria-describedby");
            if (!describedBy) { issues.push(`${label}: no aria-describedby`); continue; }
            const error = describedBy.split(/\s+/).map((id) => document.getElementById(id)).find(Boolean);
            if (!error) { issues.push(`${label}: aria-describedby "${describedBy}" points at nothing`); continue; }
            if (!error.textContent?.trim()) issues.push(`${label}: its error element #${error.id} is empty`);
            if (seen.has(error.id)) issues.push(`${label}: shares error element #${error.id} with another field`);
            seen.add(error.id);
        }
        return issues;
    });
    if (problems.length) {
        throw new Error(`Expected every invalid field in "${formKey}" to be linked to its own error\nFound: ${problems.join("; ")}`);
    }
});

// WCAG contrast of an element's text against the first non-transparent
// background behind it (walking up the ancestors).
Then(/^the "([^"]*)" text should have a contrast ratio of at least ([\d.]+) to 1$/, async function (this: ScenarioWorld, elementKey: ElementKey, minimum: string) {
    const element = locate(this, elementKey);
    await element.waitFor({ state: "visible", timeout: 10000 });
    const { colour, background } = await element.evaluate((el) => {
        let node: Element | null = el;
        let bg = "rgba(0, 0, 0, 0)";
        while (node) {
            const value = getComputedStyle(node).backgroundColor;
            if (value && !/rgba\(.*,\s*0\)$/.test(value) && value !== "transparent") { bg = value; break; }
            node = node.parentElement;
        }
        return { colour: getComputedStyle(el).color, background: node ? bg : "rgb(255, 255, 255)" };
    });
    const ratio = contrastRatio(colour, background);
    if (ratio < Number(minimum)) {
        throw new Error(`Expected: "${elementKey}" text contrast of at least ${minimum}:1\nFound: ${ratio.toFixed(2)}:1 (text ${colour} on ${background})`);
    }
});

const box = async (world: ScenarioWorld, elementKey: ElementKey) => {
    const element = locate(world, elementKey);
    await element.waitFor({ state: "visible", timeout: 10000 });
    const result = await element.boundingBox();
    if (!result) throw new Error(`"${elementKey}" has no layout box`);
    return result;
};

// Layout checks for messages squeezed into or beside controls.
Then(/^the "([^"]*)" should not overlap the "([^"]*)"$/, async function (this: ScenarioWorld, firstKey: ElementKey, secondKey: ElementKey) {
    const a = await box(this, firstKey);
    const b = await box(this, secondKey);
    const overlaps = a.x < b.x + b.width && b.x < a.x + a.width && a.y < b.y + b.height && b.y < a.y + a.height;
    if (overlaps) {
        throw new Error(`Expected: "${firstKey}" not to overlap "${secondKey}"\nFound: ${JSON.stringify(a)} overlaps ${JSON.stringify(b)}`);
    }
});

Then(/^the "([^"]*)" should sit below the "([^"]*)"$/, async function (this: ScenarioWorld, lowerKey: ElementKey, upperKey: ElementKey) {
    const lower = await box(this, lowerKey);
    const upper = await box(this, upperKey);
    if (lower.y < upper.y + upper.height - 1) {
        throw new Error(`Expected: "${lowerKey}" to sit below "${upperKey}"\nFound: "${lowerKey}" top ${Math.round(lower.y)}px, "${upperKey}" bottom ${Math.round(upper.y + upper.height)}px`);
    }
});

Then(/^I remember the width of the "([^"]*)" as "([^"]*)"$/, async function (this: ScenarioWorld, elementKey: ElementKey, variableName: string) {
    this.globalVariables[variableName] = String((await box(this, elementKey)).width);
});

Then(/^the width of the "([^"]*)" should equal the remembered "([^"]*)"$/, async function (this: ScenarioWorld, elementKey: ElementKey, variableName: string) {
    const remembered = this.globalVariables[variableName];
    if (remembered === undefined) throw new Error(`No remembered width "${variableName}"`);
    const width = (await box(this, elementKey)).width;
    if (Math.abs(width - Number(remembered)) > 1) {
        throw new Error(`Expected: "${elementKey}" to stay ${Number(remembered).toFixed(1)}px wide\nFound: ${width.toFixed(1)}px`);
    }
});

// Presence of a boolean-style attribute (data-validate="", novalidate),
// which the value-based attribute steps can't express.
Then(/^the "([^"]*)" should( not)? have the "([^"]*)" attribute$/, async function (this: ScenarioWorld, elementKey: ElementKey, negate: string | undefined, attribute: string) {
    const element = locate(this, elementKey);
    await element.waitFor({ state: "attached", timeout: 15000 });
    const has = await element.evaluate((el, name) => el.hasAttribute(name), attribute);
    if (has === !!negate) {
        throw new Error(`Expected: "${elementKey}" ${negate ? "not " : ""}to have the "${attribute}" attribute\nFound: it ${has ? "has" : "does not have"} it`);
    }
});

// dataLayer events pushed since "I start recording dataLayer events".
Then(/^no dataLayer event matching "([^"]*)" should have been pushed$/, async function (this: ScenarioWorld, pattern: string) {
    const { screen: { page } } = this;
    await page.waitForTimeout(2000);
    const matches = await page.evaluate((source) => {
        const start = (window as unknown as { __dataLayerStart?: number }).__dataLayerStart;
        if (start === undefined) throw new Error('"I start recording dataLayer events" must run first');
        const layer = ((window as unknown as { dataLayer?: unknown[] }).dataLayer ?? []).slice(start);
        const regex = new RegExp(source);
        return layer
            .map((entry) => (entry && typeof entry === "object" && "event" in (entry as object)) ? String((entry as { event: unknown }).event) : "")
            .filter((name) => name && regex.test(name));
    }, pattern);
    if (matches.length) {
        throw new Error(`Expected: no dataLayer event matching /${pattern}/\nFound: ${matches.join(", ")}`);
    }
});

// Market-neutral error summary check (WAT-389/WAT-400): the summary has one
// entry per invalid field in the form, in field order, each linking to its
// own field and reading "<field label>: <field's own error>" (a checkbox
// entry is just its error). Reads labels and errors from the page itself,
// so the same step works in every language. Catches a missing field name
// (WAT-389 known issue 7) or a stale entry for a corrected field.
Then(/^the "([^"]*)" should list every invalid field in the "([^"]*)" with its label and error$/, async function (this: ScenarioWorld, summaryKey: ElementKey, formKey: ElementKey) {
    const summary = locate(this, summaryKey);
    const form = locate(this, formKey);
    const compare = async () => {
        const expected = await form.evaluate((formEl) => {
            const fields = [...formEl.querySelectorAll("input, select, textarea")]
                .filter((el) => el.getAttribute("aria-invalid") === "true");
            return fields.map((el) => {
                const describedBy = (el.getAttribute("aria-describedby") ?? "").split(/\s+/)[0];
                const error = (document.getElementById(describedBy)?.textContent ?? "").replace(/\s+/g, " ").trim();
                const label = (formEl.querySelector(`label[for="${el.id}"]`)?.textContent ?? "").replace(/\s+/g, " ").replace(/\*$/, "").trim();
                const isCheck = (el as HTMLInputElement).type === "checkbox" || (el as HTMLInputElement).type === "radio";
                return { href: `#${el.id}`, text: isCheck ? error : `${label}: ${error}` };
            });
        });
        const actual = await summary.evaluate((summaryEl) => [...summaryEl.querySelectorAll("li")].map((li) => ({
            href: li.querySelector("a")?.getAttribute("href") ?? "",
            text: (li.textContent ?? "").replace(/\s+/g, " ").trim(),
        })));
        return { expected, actual, same: expected.length > 0 && JSON.stringify(expected) === JSON.stringify(actual) };
    };
    await waitFor(async () => (await compare()).same, {
        timeout: 10000,
        wait: 250,
        expected: `"${summaryKey}" to list each invalid field of "${formKey}" as "<label>: <error>"`,
        describeActual: async () => {
            const { expected, actual } = await compare();
            return `expected ${JSON.stringify(expected.map((e) => e.text))}, listed ${JSON.stringify(actual.map((a) => a.text))}`;
        },
    });
});

// The summary no longer (or still) links to a field, by the field's id.
Then(/^the "([^"]*)" should( not)? link to the "([^"]*)" field$/, async function (this: ScenarioWorld, summaryKey: ElementKey, negate: string | undefined, fieldKey: ElementKey) {
    const summary = locate(this, summaryKey);
    const id = await locate(this, fieldKey).getAttribute("id");
    await waitFor(async () => {
        const links = await summary.evaluate((el, target) => [...el.querySelectorAll("a")].filter((a) => a.getAttribute("href") === `#${target}`).length, id);
        return (links > 0) === !negate;
    }, {
        timeout: 10000,
        wait: 250,
        expected: `"${summaryKey}" ${negate ? "not " : ""}to link to "${fieldKey}" (#${id})`,
        describeActual: async () => `summary text: "${normalise((await summary.textContent()) ?? "")}"`,
    });
});

// Pairs with the counters in interactions/form-validation.ts. Waits for
// at least the expected number, then holds 3s to rule out a late extra one.
const expectCount = async (world: ScenarioWorld, key: string, expected: number, label: string, setupStep: string) => {
    if (world.globalVariables[key] === undefined) throw new Error(`"${setupStep}" must run first`);
    const count = () => Number(world.globalVariables[key]);
    await waitFor(() => count() >= expected, { timeout: 15000, expected: `at least ${expected} ${label}`, describeActual: async () => `${count()}` });
    await new Promise((resolve) => setTimeout(resolve, 3000));
    if (count() !== expected) throw new Error(`Expected exactly ${expected} ${label}, found ${count()}`);
};

Then(/^exactly (\d+) requests? to the "([^"]*)" page should have been made$/, async function (this: ScenarioWorld, expected: string, pageId: string) {
    await expectCount(this, `__pageRequests:${pageId}`, Number(expected), `request(s) to the "${pageId}" page`, `I start counting requests to the "${pageId}" page`);
});

Then(/^exactly (\d+) form submissions? should have been made$/, async function (this: ScenarioWorld, expected: string) {
    await expectCount(this, "__formSubmissions", Number(expected), "form submission(s)", "I start counting form submissions");
});

// Market-neutral required/optional checks (WAT-389/WAT-400): which fields
// are required comes from the form's own required attributes, so the same
// step covers every market's version of a form whatever its fields.
const fieldStates = (form: Locator) => form.evaluate((formEl) => {
    const isShown = (node: Element | null) => !!node && node.getClientRects().length > 0 && !!node.textContent?.trim();
    const fields = [...formEl.querySelectorAll("input, select, textarea")].filter((el) => {
        const input = el as HTMLInputElement;
        if (["hidden", "submit", "button"].includes(input.type)) return false;
        if (el.closest(".disnone") || input.name === "g-recaptcha-response") return false;
        return input.type === "checkbox" || input.type === "radio" || el.getClientRects().length > 0;
    });
    const seenRadio = new Set<string>();
    return fields.filter((el) => {
        const input = el as HTMLInputElement;
        if (input.type !== "radio") return true;
        if (seenRadio.has(input.name)) return false;
        seenRadio.add(input.name);
        return true;
    }).map((el) => {
        const describedBy = (el.getAttribute("aria-describedby") ?? "").split(/\s+/)[0];
        // Same lookup order as readFieldValidationState: aria-describedby,
        // then "<id>_error", then the field's own form group.
        const errorEl = (describedBy && document.getElementById(describedBy))
            || (el.id && document.getElementById(`${el.id}_error`))
            || ([...(el.closest(".form-group")?.querySelectorAll(".invalid-feedback") ?? [])].find((n) => !n.hasAttribute("data-form-submit-error")) ?? null);
        const input = el as HTMLInputElement;
        const empty = input.type === "checkbox" || input.type === "radio"
            ? !formEl.querySelector(`[name="${CSS.escape(input.name)}"]:checked`)
            : el.tagName === "SELECT" ? (el as HTMLSelectElement).selectedOptions.length === 0 || !(el as HTMLSelectElement).value : !input.value;
        return {
            name: input.name || el.id,
            // A required field that already holds a value (a pre-selected
            // address type) is valid, so it isn't expected to show an error.
            required: input.required && empty,
            invalid: el.getAttribute("aria-invalid") === "true" || el.classList.contains("is-invalid"),
            errorShown: isShown(errorEl),
        };
    });
});

Then(/^every required field in the "([^"]*)" should show a validation error$/, async function (this: ScenarioWorld, formKey: ElementKey) {
    const form = locate(this, formKey);
    let missing: string[] = [];
    await waitFor(async () => {
        const states = await fieldStates(form);
        missing = states.filter((f) => f.required && !(f.invalid && f.errorShown)).map((f) => f.name);
        return states.some((f) => f.required) && missing.length === 0;
    }, {
        timeout: 10000,
        wait: 250,
        expected: `every required field in "${formKey}" to show a validation error`,
        describeActual: async () => `no error on: ${missing.join(", ") || "(form has no required fields)"}`,
    });
});

Then(/^no optional field in the "([^"]*)" should show a validation error$/, async function (this: ScenarioWorld, formKey: ElementKey) {
    const form = locate(this, formKey);
    await new Promise((resolve) => setTimeout(resolve, 750));
    const flagged = (await fieldStates(form)).filter((f) => !f.required && (f.invalid || f.errorShown)).map((f) => f.name);
    if (flagged.length) {
        throw new Error(`Expected: no optional field in "${formKey}" to show a validation error\nFound errors on: ${flagged.join(", ")}`);
    }
});

// Waits for a request the page makes by itself (e.g. invisible reCAPTCHA's
// own "reload" token request about 3s after load), so a later "exactly 0
// requests" check isn't tripped by it. Pairs with "I start counting
// requests to URLs matching", started before the page loads.
Then(/^at least (\d+) requests? to URLs matching "([^"]*)" should have been made$/, async function (this: ScenarioWorld, expected: string, pattern: string) {
    const key = `__requestCount:${pattern}`;
    if (this.globalVariables[key] === undefined) throw new Error(`"I start counting requests to URLs matching \"${pattern}\"" must run first`);
    await waitFor(() => Number(this.globalVariables[key]) >= Number(expected), {
        timeout: 20000,
        wait: 250,
        expected: `at least ${expected} request(s) to URLs matching "${pattern}"`,
        describeActual: async () => `${this.globalVariables[key]} made`,
    });
});
