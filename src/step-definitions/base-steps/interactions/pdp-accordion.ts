import { Then } from "@cucumber/cucumber";
import { expect } from "@playwright/test";
import { Locator } from "playwright";
import { ScenarioWorld } from "../../setup/world";
import { ElementKey } from "../../../env/global";
import { getElementLocator } from "../../support-functions/web-element-helper";

// Generic single-open accordion check: with the first section open (opened
// here if it doesn't start that way), opening the second collapses the first. Reusable by any project with an
// aria-expanded-driven accordion - elementKey should resolve to ALL of the
// accordion's own triggers (not scoped to just one).
// The accordion is server-rendered and visible well before React hydrates
// it; a click in that gap is silently dropped. Confirmed live (Insinkerator
// staging, 2026-11-10): clicks up to 1s after the trigger appeared did
// nothing, one at 3s worked. So re-click until it opens, checking first so a
// late-registering click isn't toggled back shut.
const openTrigger = async (trigger: Locator) => {
    // A trigger far down a long accordion (e.g. an FAQ list) can sit outside
    // Playwright's auto-scroll margin, so scroll it into view first.
    await trigger.scrollIntoViewIfNeeded();
    await expect(async () => {
        if ((await trigger.getAttribute("aria-expanded")) !== "true") {
            await trigger.click();
        }
        await expect(trigger).toHaveAttribute("aria-expanded", "true", { timeout: 1500 });
    }).toPass({ timeout: 15000 });
};

Then(/^the "([^"]*)" accordion should allow only one section open at a time$/, { timeout: 40000 }, async function (this: ScenarioWorld, elementKey: ElementKey) {
    const {
        screen: { page },
        globalConfig,
    } = this;

    const triggerSelector = getElementLocator(page, elementKey, globalConfig);
    const triggers = page.locator(triggerSelector);

    // Some PDPs start with every section closed (Russells staging, confirmed
    // live 2026-11-30), so open the first one before checking the toggle.
    await openTrigger(triggers.nth(0));
    await expect(triggers.nth(1)).toHaveAttribute("aria-expanded", "false");
    await openTrigger(triggers.nth(1));
    await expect(triggers.nth(0)).toHaveAttribute("aria-expanded", "false");
});
