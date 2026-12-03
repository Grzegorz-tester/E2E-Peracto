import { Given, Then } from "@cucumber/cucumber";
import { ScenarioWorld } from "../../setup/world";
import { getElementLocator } from "../../support-functions/web-element-helper";
import { waitFor } from "../../support-functions/wait-for-behaviour";

// A wishlist list (e.g. Russells' /account/wishlists) is real, shared,
// persistent backend state tied to whichever account runs this suite - an
// earlier failed run can leave test-created rows behind, which then breaks
// a LATER run's own row-count-dependent assertions (e.g. a sort-order
// check). Two independent safety guards prevent this from ever deleting the
// WRONG row: (1) actively wait for every visible row to actually match the
// search filter before trusting the list at all (the app's own debounced
// filtering can lag behind the fill()), and (2) a per-row check that
// refuses to delete anything not containing namePrefix, so a search filter
// that silently didn't apply can never cause a real, non-test row to be
// deleted. namePrefix should be a value only ever used by this suite's own
// created rows (e.g. "Playwright QA"), never a generic/short string.
// Reusable by any project with a similar named-list-with-delete shape -
// elementKey mappings for "Wishlist search input"/"Wishlist rows"/"Confirm
// deletion proceed" belong in that project's own page mapping.
Given(/^I clean up any leftover "([^"]*)" wishlists$/, { timeout: 120000 }, async function (this: ScenarioWorld, namePrefix: string) {
    const { screen: { page }, globalConfig } = this;
    const searchInputSelector = getElementLocator(page, "Wishlist search input", globalConfig);
    const rowsSelector = getElementLocator(page, "Wishlist rows", globalConfig);
    const confirmSelector = getElementLocator(page, "Confirm deletion proceed", globalConfig);

    await page.fill(searchInputSelector, namePrefix);

    // Typing before the list hydrates can be dropped, leaving it unfiltered
    // (Russells staging, 2026-11-30: both wishlist scenarios timed out here),
    // so re-type the search on each poll until the filter takes effect.
    await waitFor(async () => {
        const rowTexts = await page.locator(rowsSelector).allTextContents();
        const filtered = rowTexts.every((text) => text.includes(namePrefix) || text.includes("No results found."));
        if (!filtered) {
            await page.fill(searchInputSelector, "");
            await page.fill(searchInputSelector, namePrefix);
        }
        return filtered;
    }, {
        timeout: 20000,
        wait: 1500,
        expected: `every visible "Wishlist rows" (${rowsSelector}) row to match the search filter "${namePrefix}" (or show "No results found.")`,
    });

    // A no-matches search renders a single "No results found." placeholder
    // row - filtering it out distinguishes an actual row to delete from
    // that empty state.
    while (await page.locator(rowsSelector).filter({ hasNotText: "No results found." }).count() > 0) {
        const row = page.locator(rowsSelector).filter({ hasNotText: "No results found." }).first();
        const name = (await row.locator("td").first().textContent())?.trim() ?? "";
        if (!name.includes(namePrefix)) {
            throw new Error(`Refusing to delete unexpected wishlist "${name}" during cleanup - the search filter "${namePrefix}" may not be applied.`);
        }

        // A delete click straight after the list loads can be lost before
        // hydration (Russells staging, 2026-12-01: the confirm dialog never
        // opened), so re-click until the dialog appears.
        await waitFor(async () => {
            if (await page.locator(confirmSelector).isVisible()) return true;
            // Bounded and swallowed: while the table re-renders after the
            // previous delete, the row briefly has no button (a 30s click
            // wait there overran this loop on 2026-12-01).
            await row.locator("td").last().locator("button").click({ timeout: 3000 }).catch(() => {});
            return page.locator(confirmSelector).waitFor({ state: "visible", timeout: 3000 }).then(() => true, () => false);
        }, {
            timeout: 20000,
            wait: 500,
            expected: `the delete confirmation dialog (${confirmSelector}) to open for wishlist "${name}"`,
        });
        await page.click(confirmSelector);
        await waitFor(async () => (await page.locator(rowsSelector).filter({ hasText: name }).count()) === 0, {
            timeout: 20000,
            expected: `wishlist row "${name}" to disappear after confirming deletion`,
        });
    }
});

// Deletes exactly one named row from a table (e.g. a wishlist list), via
// that row's own last-cell delete button and the shared "Confirm deletion
// proceed" dialog button - same table/dialog shape as the cleanup loop
// above, but for a single, deliberate delete rather than a safety-checked
// sweep. Reusable by any project with a similar named-row-with-delete-
// button table.
const deleteRowContaining = async (page: ScenarioWorld["screen"]["page"], globalConfig: ScenarioWorld["globalConfig"], name: string, rowsKey: string) => {
    const rowsSelector = getElementLocator(page, rowsKey, globalConfig);
    const confirmSelector = getElementLocator(page, "Confirm deletion proceed", globalConfig);

    const row = page.locator(rowsSelector).filter({ hasText: name });
    await row.locator("td").last().locator("button").click();
    await page.waitForSelector(confirmSelector, { state: "visible", timeout: 15000 });
    await page.click(confirmSelector);
    await waitFor(async () => (await page.locator(rowsSelector).filter({ hasText: name }).count()) === 0, {
        timeout: 20000,
        expected: `row containing "${name}" to disappear from the "${rowsKey}" (${rowsSelector}) table after confirming deletion`,
    });
};

Then(/^I delete the row containing "([^"]*)" from the "([^"]*)" table$/, async function (this: ScenarioWorld, name: string, rowsKey: string) {
    const { screen: { page }, globalConfig } = this;
    await deleteRowContaining(page, globalConfig, name, rowsKey);
});

// The remembered-value counterpart to the step above - for a row whose
// identity is a runtime-generated value (e.g. a unique wishlist name)
// stashed earlier via "I fill in the ... with a unique value, remembering
// it as ...", not a literal a scenario can spell out.
Then(/^I delete the row containing the remembered "([^"]*)" from the "([^"]*)" table$/, async function (this: ScenarioWorld, variableName: string, rowsKey: string) {
    const { screen: { page }, globalConfig } = this;
    const remembered = this.globalVariables[variableName];
    if (remembered === undefined) {
        throw new Error(`No remembered text found for "${variableName}" - "I fill in the ... with a unique value, remembering it as ..." must run first.`);
    }
    await deleteRowContaining(page, globalConfig, remembered, rowsKey);
});

// Clicks an element INSIDE the one row whose text contains a remembered
// value - e.g. the "View quote" link on the row for the quote this scenario
// just created, when every row has an identical link. Both keys resolve
// through the project's mappings: rowsKey to every row, elementKey to the
// target relative to a row. Refuses to click when the remembered value
// matches no row or more than one, so it can never act on someone else's
// record. First used for Watco's quote clean-up (CONFIRMED live,
// staging-uk 2026-10-22: View quote -> "Delete Quote" deletes immediately,
// no confirm prompt, and returns to the list).
Given(/^I click on the "([^"]*)" in the "([^"]*)" row containing the remembered "([^"]*)"$/, async function (this: ScenarioWorld, elementKey: string, rowsKey: string, variableName: string) {
    const { screen: { page }, globalConfig } = this;
    const remembered = this.globalVariables[variableName];
    if (remembered === undefined) {
        throw new Error(`No remembered text found for "${variableName}" - "I fill in the ... with a unique value, remembering it as ..." must run first.`);
    }
    const rowsSelector = getElementLocator(page, rowsKey, globalConfig);
    const elementSelector = getElementLocator(page, elementKey, globalConfig);

    const rows = page.locator(rowsSelector).filter({ hasText: remembered });
    const matched = await waitFor(async () => (await rows.count()) === 1 ? true : undefined, {
        timeout: 15000,
        expected: `exactly one "${rowsKey}" (${rowsSelector}) row containing "${remembered}"`,
        describeActual: async () => `${await rows.count()} matching row(s)`,
    });
    if (!matched) {
        throw new Error("waitFor resolved without a single matching row - this should be unreachable.");
    }
    await rows.locator(elementSelector).first().click();
});

// For a sort toggle whose exact collation order isn't worth asserting (a
// name list mixing letters/digits/spaces can sort non-obviously) - only
// that clicking once changes the order, and clicking again produces the
// EXACT reverse, which holds regardless of collation. rowKey should resolve
// to every row (e.g. a table's <tr> elements); this reads each row's own
// first cell as its identity. Reusable by any project with a similar
// sortable-list-of-rows shape.
Then(/^clicking the "([^"]*)" button twice should reverse the "([^"]*)" row order$/, { timeout: 45000 }, async function (this: ScenarioWorld, sortButtonKey: string, rowKey: string) {
    const { screen: { page }, globalConfig } = this;
    const sortButtonSelector = getElementLocator(page, sortButtonKey, globalConfig);
    const rowsSelector = getElementLocator(page, rowKey, globalConfig);
    const readRowNames = () => page.locator(rowsSelector).locator("td:first-child").allTextContents();

    const originalOrder = await readRowNames();

    // A sort click straight after the list loads can be lost before the
    // table hydrates (Russells staging, 2026-12-01: order unchanged on both
    // attempts, yet the same button sorted at once when probed by hand). So
    // re-click while the order is still unchanged, allowing 3s per click so
    // a slow-registering click isn't toggled straight back.
    await page.click(sortButtonSelector);
    let lastClick = Date.now();
    const firstClickOrder = await waitFor(async (): Promise<string[] | undefined> => {
        const order = await readRowNames();
        if (order.join("|") !== originalOrder.join("|")) return order;
        if (Date.now() - lastClick > 3000) {
            await page.click(sortButtonSelector);
            lastClick = Date.now();
        }
        return undefined;
    }, {
        expected: `the "${rowKey}" (${rowsSelector}) row order to change after clicking "${sortButtonKey}" (${sortButtonSelector})`,
        describeActual: async () => `order is still ${JSON.stringify(await readRowNames())}`,
    });

    if (!firstClickOrder) {
        throw new Error("waitFor resolved without a row order - this should be unreachable.");
    }
    const expectedReversedOrder = [...firstClickOrder].reverse().join("|");

    await page.click(sortButtonSelector);
    await waitFor(async () => {
        const order = await readRowNames();
        return order.join("|") === expectedReversedOrder;
    }, {
        expected: `the "${rowKey}" (${rowsSelector}) row order to reverse back after clicking "${sortButtonKey}" (${sortButtonSelector}) a second time`,
        describeActual: async () => `order is ${JSON.stringify(await readRowNames())}, expected the reverse of ${JSON.stringify(firstClickOrder)}`,
    });
});
