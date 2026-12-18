import { Then, When } from "@cucumber/cucumber";
import { ScenarioWorld } from "../../setup/world";
import { ElementKey } from "../../../env/global";
import { getElementLocator } from "../../support-functions/web-element-helper";
import { waitFor } from "../../support-functions/wait-for-behaviour";
import { parsePrice } from "../../support-functions/price-helper";

// For carrying a price from one page to a later one when the two pages
// format it differently - confirmed live on Andy Thornton's checkout
// (2026-09-30): the review step's summary reads "£144.00(inc VAT)" while the
// thank-you page reads "£144.00", so a plain text comparison can't work, and
// the amount itself depends on the delivery address so it can't be
// hard-coded either. Compares the parsed numbers, so it's format-agnostic
// across storefronts (see price-helper.ts).
When(/^I remember the price in "([^"]*)" as "([^"]*)"$/, async function (this: ScenarioWorld, elementKey: ElementKey, variableName: string) {
    const { screen: { page }, globalConfig } = this;
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const text = await page.textContent(elementIdentifier, { timeout: 15000 });
    this.globalVariables[variableName] = String(parsePrice(text));
});

Then(/^the price in "([^"]*)" should equal the remembered "([^"]*)"$/, async function (this: ScenarioWorld, elementKey: ElementKey, variableName: string) {
    const { screen: { page }, globalConfig } = this;
    const remembered = this.globalVariables[variableName];
    if (remembered === undefined) {
        throw new Error(`No remembered price found for "${variableName}" - "I remember the price in ... as ..." must run first.`);
    }
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    let lastText: string | null = null;

    await waitFor(async () => {
        lastText = await page.textContent(elementIdentifier, { timeout: 1000 }).catch(() => null);
        if (!lastText) return false;
        return Math.abs(parsePrice(lastText) - Number(remembered)) < 0.005;
    }, {
        expected: `"${elementKey}" (${elementIdentifier}) to show the remembered price ${Number(remembered).toFixed(2)}`,
        describeActual: async () => `text was "${lastText?.trim() ?? "(could not read text)"}"`,
    });
});

// For an action that should add a known amount to a running total (e.g.
// ticking a paid service in the basket) - both the starting total and the
// amount being added are read live and remembered beforehand, so nothing
// about the catalog's prices is hard-coded. Polls, since the total only
// updates once the basket round-trip completes.
Then(/^the price in "([^"]*)" should equal the remembered "([^"]*)" plus the remembered "([^"]*)"$/, async function (this: ScenarioWorld, elementKey: ElementKey, baseVariable: string, addedVariable: string) {
    const { screen: { page }, globalConfig } = this;
    const base = this.globalVariables[baseVariable];
    const added = this.globalVariables[addedVariable];
    if (base === undefined || added === undefined) {
        throw new Error(`No remembered price found for "${base === undefined ? baseVariable : addedVariable}" - "I remember the price in ... as ..." must run first.`);
    }
    const expected = Number(base) + Number(added);
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    let lastText: string | null = null;

    await waitFor(async () => {
        lastText = await page.textContent(elementIdentifier, { timeout: 1000 }).catch(() => null);
        if (!lastText) return false;
        return Math.abs(parsePrice(lastText) - expected) < 0.005;
    }, {
        expected: `"${elementKey}" (${elementIdentifier}) to show ${Number(base).toFixed(2)} + ${Number(added).toFixed(2)} = ${expected.toFixed(2)}`,
        describeActual: async () => `text was "${lastText?.trim() ?? "(could not read text)"}"`,
    });
});

// For a quantity change - the line/subtotal should become the remembered
// unit price times the new quantity. Keeps the unit price itself out of the
// feature file: confirmed live on HIB staging (2026-10-13) that the Vanquish
// Bathroom Cabinet moved from £749.00 to £779.00, which broke every
// hard-coded expectation without anything actually being wrong. A decimal
// works too, e.g. "times 1.2" for an ex. VAT price shown inc. VAT.
Then(/^the price in "([^"]*)" should equal the remembered "([^"]*)" times (\d+(?:\.\d+)?)$/, async function (this: ScenarioWorld, elementKey: ElementKey, variableName: string, multiplier: string) {
    const { screen: { page }, globalConfig } = this;
    const remembered = this.globalVariables[variableName];
    if (remembered === undefined) {
        throw new Error(`No remembered price found for "${variableName}" - "I remember the price in ... as ..." must run first.`);
    }
    const expected = Number(remembered) * Number(multiplier);
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    let lastText: string | null = null;

    await waitFor(async () => {
        lastText = await page.textContent(elementIdentifier, { timeout: 1000 }).catch(() => null);
        if (!lastText) return false;
        return Math.abs(parsePrice(lastText) - expected) < 0.005;
    }, {
        expected: `"${elementKey}" (${elementIdentifier}) to show ${Number(remembered).toFixed(2)} x ${multiplier} = ${expected.toFixed(2)}`,
        describeActual: async () => `text was "${lastText?.trim() ?? "(could not read text)"}"`,
    });
});

// For the order two promotions are applied in: a fixed amount first, then a
// percentage of what's left. The discount element's sign is ignored, since
// storefronts render it as "£14.70" or "-£14.70". The tolerance allows for a
// half-penny being rounded either way.
Then(/^the discount in "([^"]*)" should equal £(\d+(?:\.\d+)?) off the remembered "([^"]*)" and then (\d+(?:\.\d+)?)% off the rest$/, async function (this: ScenarioWorld, elementKey: ElementKey, fixed: string, variableName: string, percent: string) {
    const { screen: { page }, globalConfig } = this;
    const remembered = this.globalVariables[variableName];
    if (remembered === undefined) {
        throw new Error(`No remembered price found for "${variableName}" - "I remember the price in ... as ..." must run first.`);
    }
    const expected = Number(fixed) + (Number(remembered) - Number(fixed)) * Number(percent) / 100;
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    let lastText: string | null = null;

    await waitFor(async () => {
        lastText = await page.textContent(elementIdentifier, { timeout: 1000 }).catch(() => null);
        if (!lastText) return false;
        return Math.abs(Math.abs(parsePrice(lastText)) - expected) < 0.0055;
    }, {
        expected: `"${elementKey}" (${elementIdentifier}) to show £${fixed} off ${Number(remembered).toFixed(2)}, then ${percent}% off the rest = ${expected.toFixed(2)}`,
        describeActual: async () => `text was "${lastText?.trim() ?? "(could not read text)"}"`,
    });
});

// Checks a total against live price elements on the same page, e.g. an order
// summary: the price in "order total" should equal "order subtotal" plus
// "order shipping" minus "order discount" if present. Each term is an element
// key; its absolute price is added or subtracted per the word before it, so a
// discount rendered as "-£69.00" works with "minus". A term followed by
// "if present" counts as 0 when the element isn't on the page (a discount row
// only some orders have). CONFIRMED (Indespension prod, 2026-11-13): an order
// with a promotion read Subtotal £138.00, Discount -£69.00, Shipping £6.00,
// Total £75.00, which a plain subtotal + shipping check got wrong.
Then(
    /^the price in "([^"]*)" should equal ("[^"]*"(?: if present)?(?: (?:plus|minus) "[^"]*"(?: if present)?)*)$/,
    async function (this: ScenarioWorld, totalKey: ElementKey, expression: string) {
        const { screen: { page }, globalConfig } = this;
        const terms = [...expression.matchAll(/(?:(plus|minus) )?"([^"]*)"( if present)?/g)].map(m => ({
            sign: m[1] === "minus" ? -1 : 1,
            key: m[2] as ElementKey,
            optional: Boolean(m[3]),
        }));

        let breakdown = "";
        let expected = 0;
        let lastText: string | null = null;
        await waitFor(async () => {
            let sum = 0;
            const parts: string[] = [];
            for (const term of terms) {
                const selector = getElementLocator(page, term.key, globalConfig);
                const locator = page.locator(selector).first();
                if (term.optional && (await locator.count()) === 0) {
                    parts.push(`${term.key}: absent`);
                    continue;
                }
                const text = await locator.textContent({ timeout: 1000 }).catch(() => null);
                if (!text) return false;
                const value = Math.abs(parsePrice(text));
                sum += term.sign * value;
                parts.push(`${term.sign < 0 ? "-" : "+"}${value.toFixed(2)} (${term.key})`);
            }
            expected = sum;
            breakdown = parts.join(", ");
            lastText = await page.textContent(getElementLocator(page, totalKey, globalConfig), { timeout: 1000 }).catch(() => null);
            if (!lastText) return false;
            return Math.abs(parsePrice(lastText) - sum) < 0.005;
        }, {
            expected: `"${totalKey}" to equal ${expression} = ${expected.toFixed(2)} [${breakdown}]`,
            describeActual: async () => `text was "${(lastText as string | null)?.trim() ?? "(could not read text)"}"`,
        });
    },
);
