import { When } from "@cucumber/cucumber";
import { ScenarioWorld } from "../../setup/world";
import { clickElement } from "../../support-functions/html-behaviour";

// Category links in the nav drawer are numbered/anonymous testids, only
// distinguishable by their visible text - mirrors
// InsinkeratorEuHomePage.chooseMenuCategory(). Opening the menu itself is a
// plain, reusable click (see the "Menu" key in common mappings); this step
// only covers the part that can't be expressed as a static elementKey,
// since the category name is a runtime parameter.
When(/^I choose the "([^"]*)" category from the menu$/, async function (this: ScenarioWorld, category: string) {
    const { screen: { page } } = this;

    // Prefer the open navigation drawer's link. Desktop headers on some sites
    // also show the top tier inline (navigation-drawer-sheet__link-N, confirmed
    // live on Russells staging 2026-11-30, with no drawer opened), so fall
    // back to that when no drawer link is visible.
    const drawerLink = `[data-testid^="navigation-drawer-sheet__current-tier-link-"]:visible:has-text("${category}")`;
    const topBarLink = `[data-testid^="navigation-drawer-sheet__link-"]:visible:text-is("${category}")`;
    await page.locator(drawerLink).or(page.locator(topBarLink)).first().waitFor({ state: "visible", timeout: 15000 });
    await clickElement(page, (await page.locator(drawerLink).count()) > 0 ? drawerLink : topBarLink);
});

// For a category "hub" page's sub-category tiles, which carry no testid of
// their own - only a stable href (e.g. /category/general-parts-pto-driveline-components) -
// VERIFIED live on Russells (staging, 2026-07-31). The slug is a runtime
// parameter (which sub-category tile varies per hub page), so this can't be
// a static elementKey the way most clicks in this framework are; reusable
// by any project with the same "hub page links to /category/<slug>" shape.
When(/^I click on the sub-category tile for "([^"]*)"$/, async function (this: ScenarioWorld, categorySlug: string) {
    const { screen: { page } } = this;

    const tile = page.locator(`a[href="/category/${categorySlug}"]`).first();
    await tile.waitFor({ state: "visible", timeout: 30000 });
    await tile.click();
});
