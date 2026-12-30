import { Given, When } from "@cucumber/cucumber";
import { ScenarioWorld } from "../../setup/world";
import { ElementKey } from "../../../env/global";
import { getElementLocator } from "../../support-functions/web-element-helper";

// Interactions for client-side form validation scenarios (Watco WAT-389,
// 2026-12-22). Reusable by any project: every element is a mapping key.

const locate = (world: ScenarioWorld, elementKey: ElementKey) => {
    const { screen: { page }, globalConfig } = world;
    const selector = getElementLocator(page, elementKey, globalConfig);
    if (!selector) throw new Error(`No selector mapped for "${elementKey}" on this page or in common.json`);
    return page.locator(selector).first();
};

// Focus then blur, so blur-triggered validation runs, without typing.
When(/^I focus the "([^"]*)" field and leave it$/, async function (this: ScenarioWorld, elementKey: ElementKey) {
    const field = locate(this, elementKey);
    await field.waitFor({ state: "visible", timeout: 15000 });
    await field.focus();
    await field.evaluate((el) => (el as HTMLElement).blur());
});

When(/^I leave the "([^"]*)" field$/, async function (this: ScenarioWorld, elementKey: ElementKey) {
    const field = locate(this, elementKey);
    await field.evaluate((el) => (el as HTMLElement).blur());
});

// Types like a user (keystrokes, not fill), for validation that listens to
// keyboard input events.
When(/^I type "([^"]*)" into the "([^"]*)" field$/, async function (this: ScenarioWorld, text: string, elementKey: ElementKey) {
    const field = locate(this, elementKey);
    await field.waitFor({ state: "visible", timeout: 15000 });
    await field.click();
    await field.pressSequentially(text);
});

When(/^I clear the "([^"]*)" field$/, async function (this: ScenarioWorld, elementKey: ElementKey) {
    const field = locate(this, elementKey);
    await field.waitFor({ state: "visible", timeout: 15000 });
    await field.click();
    await field.press("ControlOrMeta+a");
    await field.press("Backspace");
});

// A real double click, to prove a form only submits once.
When(/^I double-click on the "([^"]*)" button$/, async function (this: ScenarioWorld, elementKey: ElementKey) {
    const button = locate(this, elementKey);
    await button.waitFor({ state: "visible", timeout: 15000 });
    await button.dblclick();
});

// Must run before the page loads. Aborts matching requests for the rest of
// the scenario (e.g. the reCAPTCHA script, to prove validation still works
// without it).
Given(/^requests to URLs matching "([^"]*)" are blocked$/, async function (this: ScenarioWorld, pattern: string) {
    const regex = new RegExp(pattern);
    await this.screen.context.route((url) => regex.test(url.toString()), (route) => route.abort());
});

// Every scenario already starts in a fresh browser context, so the cache
// is empty at the start; this also stops it filling up for the rest of the
// scenario (Chromium only, via CDP).
Given(/^the browser cache is disabled$/, async function (this: ScenarioWorld) {
    const { screen: { page, context } } = this;
    const session = await context.newCDPSession(page);
    await session.send("Network.setCacheDisabled", { cacheDisabled: true });
});

When(/^I start recording dataLayer events$/, async function (this: ScenarioWorld) {
    await this.screen.page.evaluate(() => {
        const w = window as unknown as { dataLayer?: unknown[]; __dataLayerStart?: number };
        w.dataLayer = w.dataLayer ?? [];
        w.__dataLayerStart = w.dataLayer.length;
    });
});

// Counters for market-neutral "nothing was sent" checks. A page's request is
// matched by its pages.json route (so translated routes work), and a form
// submission is any POST that loads a document (a real, non-AJAX submit).
const routeRegex = (world: ScenarioWorld, pageId: string) => {
    const route = world.globalConfig.pagesConfig[pageId]?.route;
    if (!route) throw new Error(`No "${pageId}" page in pages.json`);
    return new RegExp(`${route.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")}(\\?|$)`);
};

When(/^I start counting requests to the "([^"]*)" page$/, async function (this: ScenarioWorld, pageId: string) {
    const regex = routeRegex(this, pageId);
    const key = `__pageRequests:${pageId}`;
    this.globalVariables[key] = "0";
    this.screen.page.on("request", (request) => {
        if (regex.test(decodeURI(new URL(request.url()).pathname) + (new URL(request.url()).search ? "?" : ""))) {
            this.globalVariables[key] = String(Number(this.globalVariables[key]) + 1);
        }
    });
});

When(/^I start counting form submissions$/, async function (this: ScenarioWorld) {
    this.globalVariables.__formSubmissions = "0";
    this.screen.page.on("request", (request) => {
        if (request.method() === "POST" && request.resourceType() === "document") {
            this.globalVariables.__formSubmissions = String(Number(this.globalVariables.__formSubmissions) + 1);
        }
    });
});

// Fills every empty required field of a form with obviously-test data
// (Velstar Test), so a scenario can reach "valid" on any market's version
// of a form without naming its fields. Checkboxes are left alone unless
// asked for, so the declaration can be tested on its own.
When(/^I fill in every required field in the "([^"]*)" with test data( and tick its required checkboxes)?$/, async function (this: ScenarioWorld, formKey: ElementKey, tick?: string) {
    const form = locate(this, formKey);
    await form.waitFor({ state: "visible", timeout: 15000 });
    const handles = await form.locator("input[required], select[required], textarea[required]").elementHandles();
    for (const handle of handles) {
        const info = await handle.evaluate((node) => { const el = node as unknown as HTMLInputElement; return {
            tag: el.tagName.toLowerCase(),
            type: (el as HTMLInputElement).type,
            name: (el as HTMLInputElement).name,
            value: (el as HTMLInputElement).value,
            checked: (el as HTMLInputElement).checked,
            visible: el.getClientRects().length > 0,
            honeypot: !!el.closest(".disnone"),
        }; });
        if (info.honeypot) continue;
        if (info.type === "checkbox") {
            if (tick && !info.checked) await handle.evaluate((el) => (el as unknown as HTMLInputElement).click());
            continue;
        }
        if (!info.visible || info.value) continue;
        if (info.tag === "select") {
            await handle.selectOption({ index: 1 });
        } else if (info.type === "radio") {
            await handle.check({ force: true });
        } else if (info.type === "email" || /email/i.test(info.name)) {
            await handle.fill("velstar.test@example.com");
        } else if (info.type === "tel" || /phone|tele/i.test(info.name)) {
            await handle.fill("0612345678");
        } else {
            await handle.fill("Velstar Test");
        }
    }
});
