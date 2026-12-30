import {DataTable, Then, When} from "@cucumber/cucumber";
import {Locator, Page} from "playwright";
import {ElementKey, GlobalConfig} from "../../../env/global";
import {getElementLocator} from "../../support-functions/web-element-helper";
import {clickElementAtIndex, enterValue, enterValueClearingAutoPopulatedFirst, getValue, selectDropdownOption} from "../../support-functions/html-behaviour";
import {navigateToPage} from "../../support-functions/navigation-behaviour";
import {waitFor} from "../../support-functions/wait-for-behaviour";
import {ScenarioWorld} from "../../setup/world";
import { resolveTestValue } from '../../support-functions/test-values';

// Sources the value from users.json/env vars instead of literal Gherkin text,
// so real credentials never need to be hardcoded in a .feature file (e.g. to
// deliberately test a wrong-password login while still using a real email).
When(/^I fill in the "([^"]*)" input field with the "([^"]*)" user's (email|password)$/, async function (this: ScenarioWorld, elementKey: ElementKey, userType: string, field: "email" | "password") {
    const {
        screen: {page},
        globalConfig
    } = this;

    const user = globalConfig.usersConfig[userType.trim().toLowerCase()];
    const value = user?.[field];
    if (!value) {
        throw new Error(`Missing "${field}" for user type "${userType}". Check your users.json and env vars.`);
    }

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);

    // waitForSelector already throws (rather than returning falsy) on
    // timeout, so wrapping it in waitFor's retry loop below never actually
    // retries - the loop's own error message never fires. Give it an
    // explicit timeout with headroom under SCRIPT_TIMEOUT instead.
    await page.waitForSelector(elementIdentifier, { timeout: 15000 });
    await enterValue(page, elementIdentifier, value);
});

// For a field that just needs to be non-empty and collision-free (e.g. a
// warranty lookup's serial number), rather than a real email address - see
// "... with a unique guest email" above for the email-shaped equivalent.
When(/^I fill in the "([^"]*)" input field with a unique value$/, async function (this: ScenarioWorld, elementKey: ElementKey) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);

    await page.waitForSelector(elementIdentifier, { timeout: 15000 });
    await enterValue(page, elementIdentifier, `qa-${Date.now()}`);
});

// Same disposable "qa-<ts>" value as "... with a unique value" above, but
// also stashes it in globalVariables - for a scenario that needs to find
// this exact row/element again later (e.g. to edit or delete whatever it
// just created), not just fill the field once and move on.
When(/^I fill in the "([^"]*)" input field with a unique value, remembering it as "([^"]*)"$/, async function (this: ScenarioWorld, elementKey: ElementKey, variableName: string) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const value = `qa-${Date.now()}`;
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);

    await page.waitForSelector(elementIdentifier, { timeout: 15000 });
    await enterValue(page, elementIdentifier, value);

    this.globalVariables[variableName] = value;
});

// The fill-side counterpart to click.ts's "... if present" - for a field
// that's only required on SOME tenants sharing this suite (e.g. MIPA's
// "Add User" form silently rejects Save without an Account Number, a
// B2B/ERP-only field per CLAUDE.md's Peracto Admin shared-boilerplate
// note - other tenants either don't have it or don't require it). A no-op
// here (field genuinely absent) is the correct outcome, not a failure,
// same reasoning as the click variant.
When(/^I fill in the "([^"]*)" input field with a unique value if present$/, async function (this: ScenarioWorld, elementKey: ElementKey) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const appeared = await page
        .waitForSelector(elementIdentifier, { state: "visible", timeout: 8000 })
        .then(() => true)
        .catch(() => false);

    if (appeared) {
        await enterValue(page, elementIdentifier, `qa-${Date.now()}`);
    }
});

// Same disposable-value idea as "... with a unique value, remembering it
// as ..." above, but shaped as a valid email address rather than a bare
// "qa-<ts>" string - confirmed live (MIPA_ADMIN_RELEASE, 2026-09-15): a
// Peracto Admin "Add User" form's Save silently no-ops (no toast, no
// navigation, no error) when its Email field is filled with the plain
// "qa-<ts>" value instead, since that isn't a valid email at all - easy
// to misdiagnose as a broken Save button/missing toast rather than a
// failed client-side validation swallowing the submit. Use this variant
// for any field that specifically requires a real email format.
When(/^I fill in the "([^"]*)" input field with a unique email, remembering it as "([^"]*)"$/, async function (this: ScenarioWorld, elementKey: ElementKey, variableName: string) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const value = `qa-${Date.now()}@velstar-test.co.uk`;
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);

    await page.waitForSelector(elementIdentifier, { timeout: 15000 });
    await enterValue(page, elementIdentifier, value);

    this.globalVariables[variableName] = value;
});

// A valid email with a "+" in the local part, for checking a form accepts
// plus-addressing (Peracto Admin 12.x fixed a validator that rejected it;
// Benchmarx BEN-233, 2026-11-19). Unique per run, stashed for later reuse.
When(/^I fill in the "([^"]*)" input field with a unique plus-addressed email, remembering it as "([^"]*)"$/, async function (this: ScenarioWorld, elementKey: ElementKey, variableName: string) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const value = `velstar+qa-${Date.now()}@velstar-test.co.uk`;
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);

    await page.waitForSelector(elementIdentifier, { timeout: 15000 });
    await enterValue(page, elementIdentifier, value);

    this.globalVariables[variableName] = value;
});

// Same idea for a phone field that validates its format (so the "qa-<ts>"
// value above won't do). Unique per run on purpose: a fixed test number
// would equal whatever a previous run left behind if that run failed
// before restoring the original, and a dirty-state-gated Save button (e.g.
// Keylite's account profile) then stays disabled on every run after -
// a self-inflicted permanent failure. "07" + 9 timestamp-derived digits.
When(/^I fill in the "([^"]*)" input field with a unique UK mobile number, remembering it as "([^"]*)"$/, async function (this: ScenarioWorld, elementKey: ElementKey, variableName: string) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const value = `07${String(Date.now()).slice(-9)}`;
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);

    await page.waitForSelector(elementIdentifier, { timeout: 15000 });
    await enterValue(page, elementIdentifier, value);

    this.globalVariables[variableName] = value;
});

// The fill-side counterpart to verify-element-value.ts's "I remember the
// text of ... as ..." / "should contain the remembered ..." pair - for
// carrying a live, page-read value (e.g. a real product's own SKU) INTO a
// later field, not just comparing against it. Avoids hardcoding a specific
// SKU/value that could stop existing (or change) later, the same reason
// this suite prefers "click the first item" over a fixed one elsewhere.
When(/^I fill in the "([^"]*)" input field with the remembered "([^"]*)"$/, async function (this: ScenarioWorld, elementKey: ElementKey, variableName: string) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const remembered = this.globalVariables[variableName];
    if (remembered === undefined) {
        throw new Error(`No remembered text found for "${variableName}" - "I remember the text of ... as ..." must run first.`);
    }

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    await page.waitForSelector(elementIdentifier, { timeout: 15000 });
    await enterValue(page, elementIdentifier, remembered);
});

When(/^I fill in the "([^"]*)" input field with "([^"]*)"$/, async function (elementKey: ElementKey, inputText: string) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);

    await page.waitForSelector(elementIdentifier, { timeout: 15000 });
    await enterValue(page, elementIdentifier, resolveTestValue(inputText, globalConfig));
});

// The literal-value counterpart to "... with a unique value if present"
// (line 76 above) - for a tenant-only field that needs a specific, real
// value rather than a disposable unique one, e.g. a numeric field with no
// client-side validation that still causes a raw 500 if left empty
// (Keylite's "Lead Time (GB)"/"Lead Time (IE)" on the product-variant
// form - confirmed live, 2026-09-16). A no-op here (field genuinely
// absent) is the correct outcome, same reasoning as every other
// "... if present" step.
When(/^I fill in the "([^"]*)" input field with "([^"]*)" if present$/, async function (this: ScenarioWorld, elementKey: ElementKey, inputText: string) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const appeared = await page
        .waitForSelector(elementIdentifier, { state: "visible", timeout: 8000 })
        .then(() => true)
        .catch(() => false);

    if (appeared) {
        await enterValue(page, elementIdentifier, resolveTestValue(inputText, globalConfig));
    }
});

// See enterValueClearingAutoPopulatedFirst's own comment (html-behaviour.ts)
// for why this exists as a separate step rather than changing the plain
// "... input field with ..." step above for everyone: only use this for a
// field already confirmed to auto-populate itself on focus.
When(/^I fill in the "([^"]*)" input field with "([^"]*)", clearing any auto-populated value first$/, async function (elementKey: ElementKey, inputText: string) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);

    await page.waitForSelector(elementIdentifier, { timeout: 15000 });
    await enterValueClearingAutoPopulatedFirst(page, elementIdentifier, resolveTestValue(inputText, globalConfig));
});

// For editing a real, pre-existing entity (not a disposable created-and-
// deleted one) where the scenario needs to restore the original value
// afterwards rather than leave it permanently changed - e.g. a live
// Category heading or Promotion message that's real site content, not
// test fixture data. Captures the CURRENT value before it gets
// overwritten, the input-field equivalent of "I remember the text of ...
// as ..." (which reads a static element's text content, not an input's
// value).
When(/^I remember the value of the "([^"]*)" input field as "([^"]*)"$/, async function (this: ScenarioWorld, elementKey: ElementKey, variableName: string) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    await page.waitForSelector(elementIdentifier, { timeout: 15000 });
    this.globalVariables[variableName] = await page.inputValue(elementIdentifier);
});

// Generic counterpart to product-admin.ts's "... should have the stored
// product name/SKU" - for an arbitrary remembered variable rather than one
// of those two fixed globalVariables keys, so any scenario that captures
// its own "before" value (e.g. via "I remember the value of ... as ...")
// can confirm a later value change actually took/persisted, or that a
// restore afterwards genuinely put the original value back.
Then(/^the "([^"]*)" input field should have the remembered "([^"]*)"$/, async function (this: ScenarioWorld, elementKey: ElementKey, variableName: string) {
    const { screen: { page }, globalConfig } = this;
    const remembered = this.globalVariables[variableName];
    if (remembered === undefined) {
        throw new Error(`No remembered text found for "${variableName}" - "I remember the value of ... as ..." must run first.`);
    }

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    await waitFor(async () => (await getValue(page, elementIdentifier)) === remembered, {
        expected: `"${elementKey}" (${elementIdentifier}) to have the remembered value "${remembered}"`,
        describeActual: async () => `value was "${(await getValue(page, elementIdentifier).catch(() => null)) ?? "(could not read value)"}"`,
    });
});

// A "contains" variant of the above - for a field the backend normalises
// (e.g. prepending a leading "/" to a path) before echoing it back, where
// an exact match would never hold even though the value is genuinely the
// same one that was typed. Confirmed live on MIPA's Redirects "From URL"
// field: a plain "qa-<timestamp>" unique value is saved back as
// "/qa-<timestamp>".
Then(/^the "([^"]*)" input field should contain the remembered "([^"]*)"$/, async function (this: ScenarioWorld, elementKey: ElementKey, variableName: string) {
    const { screen: { page }, globalConfig } = this;
    const remembered = this.globalVariables[variableName];
    if (remembered === undefined) {
        throw new Error(`No remembered text found for "${variableName}" - "I remember the value of ... as ..." must run first.`);
    }

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    await waitFor(async () => (await getValue(page, elementIdentifier))?.includes(remembered) ?? false, {
        expected: `"${elementKey}" (${elementIdentifier}) to contain the remembered value "${remembered}"`,
        describeActual: async () => `value was "${(await getValue(page, elementIdentifier).catch(() => null)) ?? "(could not read value)"}"`,
    });
});


// The Algolia search-results autocomplete is debounced and re-renders as
// the query resolves. Without this, a fast test can assert "search results
// displayed" and click the "first search result" while it's still showing
// the previous/default result set, landing on the wrong product instead of
// a "<term>"-matching one.
When(/^I wait for the search results to update$/, async function () {
    await new Promise((resolve) => setTimeout(resolve, 1500));
});

// For a search box (or any input) whose submit action is pressing Enter
// rather than clicking a separate button - e.g. Watco's header search,
// which navigates straight to a /search results page on Enter.
When(/^I press Enter in the "([^"]*)" input field$/, async function (this: ScenarioWorld, elementKey: ElementKey) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    await page.press(elementIdentifier, "Enter");
});

// A leading "<digits><st|nd|rd|th>" option (e.g. "2nd") selects by
// POSITION instead of matching text - for a dropdown whose option text is
// translated per-market (e.g. a title select showing "Mr"/"Herr"/"M."/
// etc. depending on locale) where the exact wording of any one specific
// option isn't worth hardcoding/guessing per market. Same choice the
// source Playwright suite this was migrated from deliberately makes for
// exactly this reason. "1st" is index 0, "2nd" is index 1, etc. One step
// definition (not two) - a separate ordinal-only regex would be
// ambiguous with this one, since "2nd" also matches `[^"]*`.
When(/^I select the "([^"]*)" option from the "([^"]*)" dropdown$/, async function (option: string, elementKey: ElementKey) {
    const {
        screen: {page},

        globalConfig
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    await page.waitForSelector(elementIdentifier, { state: "visible", timeout: 15000 });
    option = resolveTestValue(option, globalConfig);

    const ordinalMatch = option.match(/^(\d+)(?:st|nd|rd|th)$/);
    if (ordinalMatch) {
        await page.focus(elementIdentifier);
        await page.selectOption(elementIdentifier, { index: Number(ordinalMatch[1]) - 1 });
    } else {
        await selectDropdownOption(page, elementIdentifier, option);
    }
});

// For a Radix-style combobox (a <button role="combobox"> that opens a
// role="listbox" popup of role="option" divs) rather than a native
// <select> - confirmed live on Indespension's towbar vehicle-search
// filter (Make/Model/Year/Body Type). The "... dropdown" step above only
// works on a real <select> (it calls page.selectOption, which throws on
// anything else) - there was no generic step for this combobox shape
// anywhere in the repo before this, despite it being a common shadcn/
// Radix UI pattern likely to recur on other projects. A leading ordinal
// (e.g. "1st") selects by position, same convention as "... dropdown"
// above, for a combobox whose option text varies (year ranges, per-make
// model lists) where no specific value is worth hardcoding.
//
// The mapping's own selector should point directly at the
// button[role='combobox'] itself (not a wrapping container) - confirmed
// live this matters: Playwright's isEnabled()/isDisabled() checks the
// exact resolved element, and a plain wrapper <div> can never be "HTML
// disabled" regardless of an inner button's real state, which silently
// breaks any "should/should not be enabled" assertion reusing the same
// mapping key. If the resolved element isn't itself the combobox button,
// this falls back to searching inside it, so a container-style mapping
// still works for opening the listbox - just not for that enabled check.
//
// "last" (alongside the numeric ordinals) is for a listbox whose option
// COUNT varies run-to-run and where the last one specifically is what a
// scenario needs, not just "some real option" - confirmed live need on
// Indespension's towbar fitting date picker: only a later week's slots
// are genuinely bookable (an imminent/current week can be entirely past
// its own booking cutoff), and how many weeks ahead are offered shifts
// over time, so hardcoding a numeric position would silently start
// picking the wrong week as the list grows or shrinks.
// Explicit budget: the visibility wait + first try + retry below can take
// up to ~35s, past SCRIPT_TIMEOUT (20s on Indespension) - confirmed
// 2026-09-29, a slow Model dropdown on production was cut off mid-retry.
When(/^I select the "([^"]*)" option from the "([^"]*)" listbox$/, { timeout: 45000 }, async function (this: ScenarioWorld, option: string, elementKey: ElementKey) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const resolved = page.locator(elementIdentifier);
    const isComboboxItself = await resolved.getAttribute("role").catch(() => null) === "combobox";
    const trigger = isComboboxItself ? resolved : resolved.locator("button[role='combobox']");
    await trigger.waitFor({ state: "visible", timeout: 15000 });

    // Same hydration-race shape already confirmed elsewhere in this repo
    // (logging-in.feature, the PDP "Add to basket" button): a click fired
    // the instant this Radix trigger is "visible and stable" can silently
    // no-op if its onClick handler isn't attached yet - confirmed live,
    // this only reproduces when the click follows page navigation
    // immediately (as a Background/Given step does), not when there's
    // already been some delay. Retrying once against the real success
    // signal (the listbox actually opening) rather than a fixed sleep.
    const listbox = page.locator("[role='listbox']:visible").last();
    const listOptions = listbox.locator("[role='option']");
    // A covered trigger (see the keyboard fallback below) makes click() wait
    // out its whole actionability timeout, so the clicks are capped and
    // their failure left to the "did the listbox open" checks.
    await trigger.click({ timeout: 8000 }).catch(() => undefined);
    const openedFirstTry = await listOptions.first()
        .waitFor({ state: "visible", timeout: 5000 })
        .then(() => true)
        .catch(() => false);
    if (!openedFirstTry) {
        await trigger.click({ timeout: 8000 }).catch(() => undefined);
        const openedSecondTry = await listOptions.first()
            .waitFor({ state: "visible", timeout: 7000 })
            .then(() => true)
            .catch(() => false);
        // Keylite's blinds configurator: the "Product Size" combobox sits
        // under the PDP's sticky gallery panel, so every real mouse click
        // lands on the gallery instead (confirmed live 2026-12-17). Radix
        // opens the same listbox from the keyboard, which needs no hit-test.
        if (!openedSecondTry) {
            await trigger.focus();
            await page.keyboard.press("Enter");
            await listOptions.first().waitFor({ state: "visible", timeout: 8000 });
        }
    }

    if (option === "last") {
        await listOptions.last().click();
        return;
    }
    const ordinalMatch = option.match(/^(\d+)(?:st|nd|rd|th)$/);
    if (ordinalMatch) {
        await listOptions.nth(Number(ordinalMatch[1]) - 1).click();
        return;
    }
    await listbox.getByText(option, { exact: true }).click();
});

// For a listbox whose real-world availability varies not just WITHIN one
// option but ACROSS options too - confirmed live need on Indespension's
// towbar fitting-date picker: picking a specific week (even "the last
// available one") isn't enough on its own, since a whole week's worth of
// slots can become entirely booked out (this is a REAL booking flow, not
// a mock - repeated test runs against the same week exhaust it exactly
// like real customers would). Tries each week option from the END of the
// list backwards (later weeks are less likely to already be exhausted
// than nearer ones) until candidateKey has at least one enabled match,
// re-opening the listbox between attempts since selecting an option
// closes it. Leaves the viable option selected; actually clicking the
// candidate is the separate "I click on the first enabled ... button"
// step, composed with this one rather than folded into it.
//
// Needs its own generous step timeout (same convention as checkout.ts's
// Verifone payment step): trying N weeks backwards, each waiting up to
// 15s to see whether it has any enabled candidate, can comfortably
// exceed this framework's global default step timeout (20s, from
// SCRIPT_TIMEOUT) well before this function's own loop finishes and
// throws its own clear error - confirmed live, that showed up as an
// opaque "function timed out" from cucumber itself instead, well before
// every week had even been tried.
// Clicks the option labelled `option` in an open react-select menu. Exact
// label match first; if there's none, falls back to the ONE option whose
// label starts with `option`, and throws (listing what was offered) if zero
// or several do. CONFIRMED live (Keylite_ADMIN_RELEASE, 2-0-0-peracto,
// 2026-09-27): that tenant's country is labelled "United Kingdom Of Great
// Britain & Northern Ireland" (Ireland added alongside it), while every
// other tenant sharing entity-creation.feature still says "United Kingdom"
// - an exact-only match timed out on Keylite with the right option sitting
// in the open menu. Requiring a single unambiguous prefix match keeps the
// shared feature's short label working without letting it silently pick
// the wrong option.
const clickMenuOption = async (menu: Locator, optionSelector: string, option: string) => {
    const exact = menu.getByText(option, { exact: true });
    if (await exact.count() > 0) {
        await exact.first().click();
        return;
    }
    const escaped = option.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    const prefixed = menu.locator(optionSelector).filter({ hasText: new RegExp(`^\\s*${escaped}`) });
    const count = await prefixed.count();
    if (count === 1) {
        await prefixed.click();
        return;
    }
    const offered = await menu.locator(optionSelector).allInnerTexts();
    throw new Error(`Expected: exactly one option labelled (or starting with) "${option}"\nFound: ${count} prefix matches among options [${offered.join(" | ")}]`);
};

// For Peracto Admin's classic react-select widget (classNamePrefix "list",
// no ARIA roles at all) - confirmed live on Carbon Admin's Add Product
// form: Product Type/Status/Availability/Sales Unit/Tax rate/Attribute Set
// all render this way, none of them a real <select> (so the "... dropdown"
// step's page.selectOption throws) or a role=combobox/listbox/option
// widget (so the "... listbox" step above can't find a trigger or
// options either). Confirmed identical shape across Peracto Admin tenants
// per CLAUDE.md ("KOOL, Indespension and Carbon Admin... run the same
// underlying Peracto Admin product"), so this is expected to be reusable
// wherever a future scenario needs to drive one of these fields, not just
// this one form. The mapping's own selector should point at the
// react-select's outer container (the same element you'd click to open
// it), same convention as the "... listbox" step's trigger.
When(/^I select the "([^"]*)" option from the "([^"]*)" react-select$/, async function (this: ScenarioWorld, option: string, elementKey: ElementKey) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const control = page.locator(elementIdentifier);
    await control.waitFor({ state: "visible", timeout: 15000 });
    await control.click();

    const menu = page.locator(".list__menu:visible").last();
    await menu.locator(".list__option").first().waitFor({ state: "visible", timeout: 10000 });
    await clickMenuOption(menu, ".list__option", option);
});

// A react-select rendered with no classNamePrefix and no ARIA option roles
// worth relying on, so neither step above finds its menu: options are only
// identifiable by react-select's own generated ids
// ("react-select-<n>-option-<m>"). CONFIRMED live on Intapart's storefront
// (2026-11-26): Contact "Type of Enquiry", PDP "Make an Enquiry" type and
// Register "Customer Type" all render this way. The mapping points at the
// react-select's outer container, as for the steps above.
When(/^I select the "([^"]*)" option from the "([^"]*)" plain react-select$/, async function (this: ScenarioWorld, option: string, elementKey: ElementKey) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const control = page.locator(elementIdentifier).first();
    await control.waitFor({ state: "visible", timeout: 15000 });
    await control.click();

    const optionSelector = '[id^="react-select-"][id*="-option-"]:visible';
    const menu = page.locator("body");
    await menu.locator(optionSelector).first().waitFor({ state: "visible", timeout: 10000 });
    await clickMenuOption(menu, optionSelector, option);
});

// A second react-select shape, distinct from the classNamePrefix "list"
// one above: CONFIRMED (live, Carbon Admin staging, 2026-09-18) Shipping
// Service's "Available Countries" field (add-a-country-cost-row) renders
// with classNamePrefix "peracto-select" instead - peracto-select__menu/
// peracto-select__option, not list__menu/list__option - so the step above
// can't find its menu at all. Not yet confirmed whether any other field
// in this suite shares this second shape; kept as its own step rather
// than guessing a combined selector into the existing one until a second
// real use turns up.
When(/^I select the "([^"]*)" option from the "([^"]*)" peracto-select$/, async function (this: ScenarioWorld, option: string, elementKey: ElementKey) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const control = page.locator(elementIdentifier);
    await control.waitFor({ state: "visible", timeout: 15000 });
    await control.click();

    const menu = page.locator(".peracto-select__menu:visible").last();
    await menu.locator(".peracto-select__option").first().waitFor({ state: "visible", timeout: 10000 });
    await clickMenuOption(menu, ".peracto-select__option", option);
});

// Same peracto-select, but the option is a per-tenant value: the optional
// "Shipping Country Name" mapping key if the tenant defines one, else the
// default given in the step. CONFIRMED live (Insinkerator EU admin staging,
// 2026-11-29): the United Kingdom isn't a delivery country on that tenant,
// so a shipping-service cost row for it is rejected with a 422 ("country
// not valid for delivery") - EU maps "Portugal" instead, every other tenant
// keeps the default. Same per-tenant-mapping idea as "the tenant's default
// attribute set" above.
When(/^I select the tenant's shipping country \(default "([^"]*)"\) from the "([^"]*)" peracto-select$/, async function (this: ScenarioWorld, defaultOption: string, elementKey: ElementKey) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const option = getElementLocator(page, "Shipping Country Name", globalConfig) || defaultOption;
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const control = page.locator(elementIdentifier);
    await control.waitFor({ state: "visible", timeout: 15000 });
    await control.click();

    const menu = page.locator(".peracto-select__menu:visible").last();
    await menu.locator(".peracto-select__option").first().waitFor({ state: "visible", timeout: 10000 });
    await clickMenuOption(menu, ".peracto-select__option", option);
});

// The react-select counterpart to "... with a unique value if present"
// above - for a react-select field that's only required (or only exists
// at all) on SOME tenants sharing this suite. CONFIRMED (live, KOOL_ADMIN_RELEASE,
// 2026-09-15): the Default Attribute Set's "Ugly Freight", "Searchable in
// Storefront" and "Searchable in Quote Tool" Yes/No custom attributes -
// none seen on MIPA/Andy Thornton's own Default Attribute Set - default to
// no value at all ("Please Select") with no client-side requiredness hint,
// so product-management.feature's Save silently 422s ("Option '""' is not
// a valid option") with no toast, easy to misread as a toast-timing race
// rather than three unfilled required fields. A no-op here (field genuinely
// absent on a tenant without it) is the correct outcome, matching the fill
// step's own reasoning.
When(/^I select the "([^"]*)" option from the "([^"]*)" react-select if present$/, async function (this: ScenarioWorld, option: string, elementKey: ElementKey) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    if (!elementIdentifier) {
        return;
    }

    const control = page.locator(elementIdentifier);
    const appeared = await control
        .waitFor({ state: "visible", timeout: 8000 })
        .then(() => true)
        .catch(() => false);

    if (!appeared) {
        return;
    }

    await control.click();

    const menu = page.locator(".list__menu:visible").last();
    await menu.locator(".list__option").first().waitFor({ state: "visible", timeout: 10000 });
    await clickMenuOption(menu, ".list__option", option);
});

// Same "list" classNamePrefix react-select shape as above, but for a field
// whose options are loaded ASYNC (a server-side search) rather than a
// short fixed list rendered immediately on open - confirmed live on Andy
// Thornton's Add Product form: "Attribute Set" shows no options at all
// until text is typed into its own input (Product Type/Status/Availability/
// Sales Unit/Tax rate on the same form don't need this, they open with a
// fixed list already visible - use the plain "... react-select" step above
// for those). Typing narrows a short static list too, so this step is a
// safe superset - reusable for any react-select where the immediate-list
// step above finds nothing.
const selectReactSelectOptionTypingToSearch = async (page: Page, globalConfig: GlobalConfig, elementKey: ElementKey, option: string) => {
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const control = page.locator(elementIdentifier);
    await control.waitFor({ state: "visible", timeout: 15000 });
    await control.click();
    await control.locator("input").first().pressSequentially(option, { delay: 30 });

    // 20s, not 10s: CONFIRMED live on HIB_ADMIN_RELEASE (hib-170,
    // 2026-09-27) that the async search itself is occasionally very slow -
    // 12/12 attempts through the exact nav path the scenario takes answered
    // in 0.4-0.7s, but one attempt took 9s for the option to appear and a
    // full regression run hit the old 10s limit with the menu still stuck on
    // "Loading...". Not a startup race (typing immediately vs after
    // networkidle made no difference, 22/22 both ways).
    const menu = page.locator(".list__menu:visible").last();
    const match = menu.getByText(option, { exact: true });
    await match.waitFor({ state: "visible", timeout: 20000 });
    await match.click();
};

When(/^I select the "([^"]*)" option from the "([^"]*)" react-select, typing to search$/, async function (this: ScenarioWorld, option: string, elementKey: ElementKey) {
    const { screen: { page }, globalConfig } = this;
    await selectReactSelectOptionTypingToSearch(page, globalConfig, elementKey, option);
});

// Same as above, but for the one react-select value that isn't safe to
// hardcode into a shared feature file: Peracto Admin always ships a
// pre-existing "root" Attribute Set that every product must belong to,
// but its NAME isn't standard across tenants - confirmed live it's
// "Default" on MIPA/Andy Thornton, but "Core" on HIB (2026-09-11: HIB's
// Add Product form has no "Default" option at all, so typing that
// literal text into the search found nothing and the scenario never
// progressed past step 1 - not a broken product-creation flow, just the
// wrong tenant-specific name). Resolves the actual name from the same
// per-tenant mapping file selectors already come from
// ("Default Attribute Set Name" in product-detail.json), rather than
// adding a per-tenant Gherkin variant of the whole scenario.
//
// CONFIRMED (live, HIB_ADMIN release branch, 2026-09-12): the option's
// real displayed text is "Core" (title case), not "CORE" - the mapping
// was first set to "CORE" (from how the user described it in
// conversation) and the exact-match getByText below never matched,
// timing out. Corrected in HIB_ADMIN_config/mappings/product-detail.json.
// Screenshot-verify a react-select's real option text before trusting a
// spoken/typed description of it - casing is exactly the kind of detail
// that doesn't survive being relayed second-hand.
When(/^I select the tenant's default attribute set from the "([^"]*)" react-select, typing to search$/, async function (this: ScenarioWorld, elementKey: ElementKey) {
    const { screen: { page }, globalConfig } = this;
    const option = getElementLocator(page, "Default Attribute Set Name", globalConfig);
    await selectReactSelectOptionTypingToSearch(page, globalConfig, elementKey, option);
});

// Shared by the two steps below: tries every option in an already-open-able
// combobox from the end of the list backwards until candidateIdentifier has
// at least one enabled match, re-opening the listbox between attempts since
// selecting an option closes it. Returns whether one was found instead of
// throwing, so the multi-postcode step below can fall through to its next
// postcode instead of failing outright the moment one centre's calendar
// comes up empty.
const selectOptionWithEnabledCandidate = async (
    page: Page,
    trigger: Locator,
    candidateIdentifier: string
): Promise<boolean> => {
    // force:true on the trigger click here specifically: confirmed live
    // that re-opening this same combobox on a LATER iteration (after
    // having already opened and closed it once) can leave a lingering,
    // invisible full-page overlay intercepting pointer events at the
    // <html> root - a leftover Radix Portal element from the previous
    // close, not a real modal - which otherwise blocks the plain click
    // outright (confirmed live: 60+ retries, never clearing on its own).
    // Safe here since the trigger is a real, normal-sized button, not an
    // oversized wrapper (the case force:true is documented elsewhere in
    // this repo as breaking).
    const openListbox = async () => {
        const listbox = page.locator("[role='listbox']:visible").last();
        const listOptions = listbox.locator("[role='option']");
        await trigger.click({ force: true });
        const openedFirstTry = await listOptions.first()
            .waitFor({ state: "visible", timeout: 5000 })
            .then(() => true)
            .catch(() => false);
        if (!openedFirstTry) {
            await trigger.click({ force: true });
            await listOptions.first().waitFor({ state: "visible", timeout: 15000 });
        }
        return listOptions;
    };

    const optionCount = await (await openListbox()).count();

    for (let i = optionCount - 1; i >= 0; i--) {
        const listOptions = await openListbox();
        // CONFIRMED live (Indespension towbar fitting weeks, 2026-09-28):
        // clicking the LAST option of this Radix Select reproducibly got
        // "element is not stable" then "detached" on every retry, until the
        // 30s click timeout (likely Radix's scroll-edge area nudging the
        // list under the pointer - not proven). Same 1 listbox, same 6 options on
        // every open (logged live), so it's not a stale index. Falls back
        // to keyboard selection (focus the option, Enter), which Radix
        // Select handles natively and which doesn't depend on the list
        // sitting still under the pointer.
        //
        // CONFIRMED live (same day, full regression run): a timed-out click
        // can still have landed - the option got selected and the listbox
        // closed - so the fallback only runs if the listbox is genuinely
        // still open, otherwise focus() waits on an option that's gone.
        const option = listOptions.nth(i);
        const clicked = await option.click({ timeout: 5000 }).then(() => true).catch(() => false);
        const stillOpen = !clicked && await option.isVisible().catch(() => false);
        if (stillOpen) {
            console.log(`[week picker] option ${i} click did not settle, selecting via keyboard`);
            await option.focus({ timeout: 5000 });
            await page.keyboard.press("Enter");
        }

        const candidates = page.locator(candidateIdentifier);
        const candidatesRendered = await candidates.first()
            .waitFor({ state: "visible", timeout: 15000 })
            .then(() => true)
            .catch(() => false);
        if (!candidatesRendered) {
            continue;
        }

        // Confirmed live: candidates render as visible immediately but start
        // out disabled - the real availability data loads asynchronously
        // ~1-1.5s later. Checking isEnabled() only once, right after the
        // visibility wait above, catches every candidate in this transient
        // disabled state and reports zero availability even when the vast
        // majority of slots are genuinely open (this is what produced the
        // earlier "genuine inventory exhaustion" theory - it wasn't real).
        // Poll for a few seconds instead of checking once.
        const anyEnabled = await waitFor(async () => {
            const candidateCount = await candidates.count();
            for (let c = 0; c < candidateCount; c++) {
                if (await candidates.nth(c).isEnabled()) {
                    return true;
                }
            }
            return false;
        }, { timeout: 5000, wait: 250 }).catch(() => false);

        if (anyEnabled) {
            return true;
        }
    }
    return false;
};

const resolveComboboxTrigger = async (page: Page, elementIdentifier: string): Promise<Locator> => {
    const resolved = page.locator(elementIdentifier);
    const isComboboxItself = await resolved.getAttribute("role").catch(() => null) === "combobox";
    const trigger = isComboboxItself ? resolved : resolved.locator("button[role='combobox']");
    await trigger.waitFor({ state: "visible", timeout: 15000 });
    return trigger;
};

When(/^I select an option from the "([^"]*)" listbox with an enabled "([^"]*)" candidate$/, { timeout: 90000 }, async function (this: ScenarioWorld, listboxKey: ElementKey, candidateKey: ElementKey) {
    const {
        screen: {page},
        globalConfig
    } = this;

    const elementIdentifier = getElementLocator(page, listboxKey, globalConfig);
    const candidateIdentifier = getElementLocator(page, candidateKey, globalConfig);
    const trigger = await resolveComboboxTrigger(page, elementIdentifier);

    const found = await selectOptionWithEnabledCandidate(page, trigger, candidateIdentifier);
    if (!found) {
        throw new Error(`No option in the "${listboxKey}" listbox left an enabled "${candidateKey}" candidate.`);
    }
});

// For a REAL, live booking calendar (not a fixture) where a single centre
// can go from a couple of open slots to zero within minutes of real demand
// - confirmed live, twice, on Indespension's towbar fitting booking
// (2026-08-27): Portsmouth (PO7 6QX) had 2/10 slots enabled in its nearest
// week, then 0/10 across every week two minutes later when the actual
// scenario reached that step. The per-week retry above already handles one
// centre's calendar being unevenly booked across weeks; this handles the
// centre itself being temporarily dry across ALL of its weeks, by retrying
// the whole vehicle search against each postcode in the CSV list (each one
// resolves to a different fitting centre with its own independent
// inventory) until one has an enabled candidate anywhere in its dropdown.
//
// Redoes the full search per postcode (a fresh "towbars" page navigation
// resets the form, so earlier selections can't just be reused) - the
// vehicle's own fields (make/model/year/body type etc.) come from the data
// table so this isn't hardcoded to one specific vehicle, only the
// conventional element keys below are: "Postcode input", "Search towbars
// button", "Yes, this is my vehicle" and "Select towbar button" (the 1st
// recommended towbar is used every attempt) are expected to exist in the
// calling project's own mapping, the same convention the compound login
// step uses for login.json's keys. Needs a generous step timeout - each
// postcode attempt can itself take up to ~90s (this framework's own
// per-listbox default), and this tries several postcodes in turn.
When(/^I search for a vehicle with the details below, retrying with each postcode in "([^"]*)" until the "([^"]*)" listbox has an option with an enabled "([^"]*)" candidate:$/,
    { timeout: 600000 },
    async function (this: ScenarioWorld, postcodesCsv: string, weekListboxKey: ElementKey, candidateKey: ElementKey, table: DataTable) {
        const {
            screen: {page},
            globalConfig
        } = this;

        const vehicleFields = table.rowsHash();
        const postcodes = postcodesCsv.split(",").map((s) => s.trim()).filter(Boolean);

        for (const postcode of postcodes) {
            await navigateToPage(page, "towbars", globalConfig);

            for (const [fieldKey, value] of Object.entries(vehicleFields)) {
                const fieldTrigger = await resolveComboboxTrigger(page, getElementLocator(page, fieldKey, globalConfig));
                const listbox = page.locator("[role='listbox']:visible").last();
                // Retry opening the dropdown: confirmed live on Indespension
                // production (2026-09-29), the first Make click straight
                // after this fresh navigation can land before the combobox
                // hydrates and open nothing, which previously failed the
                // whole step after a single 15s wait.
                let opened = false;
                for (let attempt = 0; attempt < 3 && !opened; attempt++) {
                    await fieldTrigger.click();
                    opened = await listbox.locator("[role='option']").first().waitFor({ state: "visible", timeout: 6000 }).then(() => true).catch(() => false);
                    if (!opened) {
                        await page.keyboard.press("Escape").catch(() => {});
                        await page.waitForTimeout(1000);
                    }
                }
                if (!opened) {
                    throw new Error(`The "${fieldKey}" dropdown never opened after 3 attempts.`);
                }
                await listbox.getByText(value, { exact: true }).click();
            }

            await page.fill(getElementLocator(page, "Postcode input", globalConfig), postcode);
            await page.click(getElementLocator(page, "Search towbars button", globalConfig));
            await page.click(getElementLocator(page, "Yes, this is my vehicle", globalConfig));
            await waitFor(() => new URL(page.url()).pathname.includes("/towbars/comparison"), { timeout: 20000 });

            await clickElementAtIndex(page, getElementLocator(page, "Select towbar button", globalConfig), 0, { force: true });
            await waitFor(() => new URL(page.url()).pathname.includes("/products/"), { timeout: 20000 });

            // Resolved here, not before the loop starts: getElementLocator
            // keys off the CURRENT page (via getCurrentPageId), and before
            // this first navigateToPage call above, that's still whatever
            // page the calling scenario's Background left off on (e.g.
            // towbar-comparison) - which has no "Fitting slot" mapping key,
            // silently resolving to a locator that matches nothing rather
            // than throwing (confirmed live: an 18-minute run that quietly
            // timed out on every week of every postcode because of this).
            const weekTrigger = await resolveComboboxTrigger(page, getElementLocator(page, weekListboxKey, globalConfig));
            const candidateIdentifier = getElementLocator(page, candidateKey, globalConfig);
            const found = await selectOptionWithEnabledCandidate(page, weekTrigger, candidateIdentifier);
            if (found) {
                return;
            }
        }

        throw new Error(`No postcode in "${postcodesCsv}" left an enabled "${candidateKey}" candidate for the "${weekListboxKey}" listbox, across any of its weeks.`);
    }
);

// For a native <input type="date"> that must hold a date relative to the
// run (e.g. a booking that has to be in the future), rather than a
// hardcoded date that goes stale. Native date inputs take ISO YYYY-MM-DD
// via fill() regardless of how the browser displays them.
When(/^I fill in the "([^"]*)" date input field with the date (\d+) days from today$/, async function (this: ScenarioWorld, elementKey: ElementKey, days: string) {
    const {screen: {page}, globalConfig} = this;
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const date = new Date(Date.now() + Number(days) * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);

    await page.waitForSelector(elementIdentifier, {state: "visible", timeout: 15000});
    await page.fill(elementIdentifier, date);
});

// For a list whose filter fields can each be hidden behind a column picker
// (Peracto Admin's "Filters" button, a checkbox per field). CONFIRMED live on
// KOOLTECH admin staging and production (2026-12-17): Pages' Name and
// Articles' Heading filters start hidden there, while other tenants and other
// lists show them by default. Does nothing when the field is already shown.
// The picker's choice is kept only in the browser's localStorage (no request
// is sent, and a fresh browser starts hidden again), so it's safe on a
// read-only production admin.
When(
    /^I make sure the "([^"]*)" is shown, ticking the "([^"]*)" in the "([^"]*)" if needed$/,
    async function (this: ScenarioWorld, fieldKey: ElementKey, optionKey: ElementKey, toggleKey: ElementKey) {
        const { screen: { page }, globalConfig } = this;
        const field = page.locator(getElementLocator(page, fieldKey, globalConfig)).first();
        // A shown field renders with the list itself, so a short wait is enough.
        if (await field.waitFor({ state: "visible", timeout: 5000 }).then(() => true, () => false)) return;

        const toggle = page.locator(getElementLocator(page, toggleKey, globalConfig)).first();
        const option = page.locator(getElementLocator(page, optionKey, globalConfig)).first();
        await toggle.click();
        await option.check({ timeout: 10000 });
        await toggle.click();
        await field.waitFor({ state: "visible", timeout: 10000 }).catch(() => {
            throw new Error(`"${fieldKey}" still isn't shown after ticking "${optionKey}" in "${toggleKey}".`);
        });
    }
);
