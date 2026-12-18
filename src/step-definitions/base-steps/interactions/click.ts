import { Given, When } from "@cucumber/cucumber";
import { ElementKey, PageId } from "../../../env/global";
import { getElementLocator } from "../../support-functions/web-element-helper";
import {
  clickElement,
  clickElementAtIndex,
} from "../../support-functions/html-behaviour";
import { ScenarioWorld } from "../../setup/world";
import { waitFor } from "../../support-functions/wait-for-behaviour";
import { currentPathMatchesPageId } from "../../support-functions/navigation-behaviour";

// page.click() (via clickElement) already auto-waits for the element to
// become visible/actionable, so an extra page.waitForSelector before it is
// pure duplication, not extra safety - it just burns time twice. Each
// explicit timeout below is chosen to leave headroom under Cucumber's own
// step timeout (SCRIPT_TIMEOUT, 20000ms), so a slow page fails with a clear
// Playwright error instead of racing Cucumber's generic "function timed out".
//
// force: true skips only Playwright's "receives events"/"stable" checks -
// it still requires the element to be attached and visible first, so a
// genuinely-missing element still fails loudly. Added after the "Find a
// Retailer" map widget's live re-centering intermittently failed the
// "receives events" check on a result link that was, confirmed via direct
// inspection, perfectly clickable (elementFromPoint resolved to its own
// child text, not an overlapping element).
When(
  /^I click on the "([^"]*)" (?:button|link|icon|element|dropdown|tab)$/,
  async function (elementKey: ElementKey) {
    const {
      screen: { page },
      globalConfig,
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    await new Promise((resolve) => setTimeout(resolve, 300));
    await clickElement(page, elementIdentifier, { timeout: 15000, force: true });
  }
);

// Playwright auto-DISMISSES (not accepts) any native browser dialog
// (window.confirm/alert/prompt) left unhandled, so a plain click on an
// element whose click handler is gated behind a JS confirm() - e.g. "Are
// you sure you want to delete this address?" - would silently cancel the
// action itself rather than trigger it, with no error to show for it.
// Registering the accept handler immediately before the click (rather
// than once for the whole scenario) keeps this scoped to exactly the
// click that's expected to raise a dialog. Reusable by any project whose
// delete/remove action is gated by a native confirm().
When(
  /^I click on the "([^"]*)" (?:button|link|icon|element), accepting the confirmation dialog$/,
  async function (elementKey: ElementKey) {
    const {
      screen: { page },
      globalConfig,
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    page.once("dialog", (dialog) => dialog.accept());
    await clickElement(page, elementIdentifier, { timeout: 15000, force: true });
  }
);

When(
  /^I slowly click on the "([^"]*)" (?:button|link|icon|element|dropdown|tab)$/,
  async function (elementKey: ElementKey) {
    const {
      screen: { page },
      globalConfig,
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    await page.waitForSelector(elementIdentifier, { state: "visible", timeout: 10000 });
    await new Promise((resolve) => setTimeout(resolve, 6000));
    await clickElement(page, elementIdentifier, { timeout: 2000, force: true });
  }
);

// The inverse problem from force's own justification above: force clicks
// blindly at the target's bounding-box CENTER, which is wrong for a large
// element whose actual clickable content doesn't fill that box evenly -
// confirmed live on Watco's marketing-agreement <label>, which wraps a
// multi-line paragraph of explanatory text plus embedded links. A plain,
// non-forced click (Playwright's own actionability checks intact) toggled
// the checkbox correctly; the identical click with force: true landed on
// dead space within the label's box and silently did nothing - no error,
// just never checked. Reusable for any similarly oversized clickable
// wrapper (a label, a card, a banner) where force's own center-point
// assumption breaks down, without touching the force default every other
// call site here relies on.
When(
  /^I click precisely on the "([^"]*)" (?:button|link|icon|element|dropdown|tab)$/,
  async function (elementKey: ElementKey) {
    const {
      screen: { page },
      globalConfig,
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    await clickElement(page, elementIdentifier, { timeout: 15000 });
  }
);

// The non-forced ("precisely") counterpart to "if present" above - for a
// list's first-row link on a project/tenant where that particular section
// is genuinely empty (e.g. Indespension's Redirects has no rows right now,
// while KOOL's does) rather than one specific element sometimes rendering.
// A no-op here (nothing to click) is the CORRECT outcome, not a failure -
// pair with "the 'X' should not be displayed" afterwards to confirm nothing
// navigated when the list was empty.
When(
  /^I click precisely on the "([^"]*)" (?:button|link|icon|element|dropdown|tab) if present$/,
  async function (elementKey: ElementKey) {
    const {
      screen: { page },
      globalConfig,
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    // 15s, not 8s: on a slow staging admin a non-empty list can take longer
    // than 8s to render its first row, and the click was then silently
    // skipped (IE EU admin staging 2026-12-07, attribute group edit).
    const appeared = await page
      .waitForSelector(elementIdentifier, { state: "visible", timeout: 15000 })
      .then(() => true)
      .catch(() => false);

    if (appeared) {
      const urlBefore = page.url();
      await clickElement(page, elementIdentifier, { timeout: 15000 });
      // Most uses click a list row that opens a detail page. The next step
      // resolves its selector from the CURRENT URL, so give a client-side
      // route change a moment to land first; a click that doesn't navigate
      // just costs this short wait.
      await page
        .waitForURL((url) => url.toString() !== urlBefore, { timeout: 5000 })
        .catch(() => undefined);
    }
  }
);

// Combines "precisely" (above - no force, since force breaks this exact
// class of large-wrapper click) with a retry against an overlay that can
// intercept the click and REAPPEAR after being dismissed once - confirmed
// live on Watco (PL market): a single "dismiss the cookie preference
// centre if present, then click" still failed, because the overlay
// re-rendered in the gap between the dismiss and the click. Re-dismisses
// before every retry attempt, not just the first, mirroring the source
// Playwright suite's own retry-loop pattern for this exact site quirk
// (WatcoPDPage.addToBasket's stray-preference-centre handling).
When(
  /^I click precisely on the "([^"]*)" (?:button|link|icon|element|dropdown|tab), dismissing the "([^"]*)" if it interferes$/,
  { timeout: 45000 },
  async function (this: ScenarioWorld, elementKey: ElementKey, dismissButtonKey: ElementKey) {
    const {
      screen: { page },
      globalConfig,
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const dismissButtonIdentifier = getElementLocator(page, dismissButtonKey, globalConfig);

    let lastError: unknown;
    for (let attempt = 0; attempt < 5; attempt++) {
      const dismissButtonVisible = await page.locator(dismissButtonIdentifier).isVisible().catch(() => false);
      if (dismissButtonVisible) {
        await page.locator(dismissButtonIdentifier).click({ force: true }).catch(() => {});
        await page.locator(dismissButtonIdentifier).waitFor({ state: "hidden", timeout: 4000 }).catch(() => {});
      }
      try {
        await clickElement(page, elementIdentifier, { timeout: 8000 });
        return;
      } catch (error) {
        lastError = error;
      }
    }
    throw lastError;
  }
);

// Force variant of the above, for an ordinary small button/link rather
// than an oversized wrapper - force is the right default here (see the
// plain "I click on the ... button" step's own reasoning at the top of
// this file), but still needs the dismiss-and-retry loop: an overlay
// sitting on top of the target still wins the browser's native hit-
// testing during event dispatch even with force: true - force only skips
// PLAYWRIGHT's own pre-click checks, not the browser deciding which
// element actually receives the click at that screen position. Confirmed
// live: Watco's "Register" submit button, several fields into the
// registration form, intermittently swallowed a forced click the exact
// same way the marketing-agreement label did - consistent with the
// preference-centre overlay reappearing mid-form, not a reCAPTCHA-timing
// issue as first suspected.
When(
  /^I click on the "([^"]*)" (?:button|link|icon|element|dropdown|tab), dismissing the "([^"]*)" if it interferes$/,
  { timeout: 45000 },
  async function (this: ScenarioWorld, elementKey: ElementKey, dismissButtonKey: ElementKey) {
    const {
      screen: { page },
      globalConfig,
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const dismissButtonIdentifier = getElementLocator(page, dismissButtonKey, globalConfig);

    let lastError: unknown;
    for (let attempt = 0; attempt < 5; attempt++) {
      const dismissButtonVisible = await page.locator(dismissButtonIdentifier).isVisible().catch(() => false);
      if (dismissButtonVisible) {
        await page.locator(dismissButtonIdentifier).click({ force: true }).catch(() => {});
        await page.locator(dismissButtonIdentifier).waitFor({ state: "hidden", timeout: 4000 }).catch(() => {});
      }
      try {
        await clickElement(page, elementIdentifier, { timeout: 8000, force: true });
        return;
      } catch (error) {
        lastError = error;
      }
    }
    throw lastError;
  }
);

// A DIFFERENT overlay-interference shape from the two steps above: those
// assume a visible dismiss BUTTON to click. Confirmed live on Watco's
// logged-in checkout - the OneTrust preference-centre's dark backdrop
// (".onetrust-pc-dark-filter") can persist in the DOM and keep
// intercepting pointer events on the real target even after the panel
// itself has already closed, at a point where its own close button
// (`#close-pc-btn-handler`) is no longer visible - so there is nothing to
// click to dismiss it "properly". Both plain click() and force:true fail
// identically here, since force only skips Playwright's own actionability
// checks, not the browser's native hit-testing that still resolves to the
// backdrop. Removing the stray element directly via page.evaluate is the
// only thing that actually unblocks the click - verified live: the target
// button did nothing until the backdrop was removed, then worked
// immediately afterward.
When(
  /^I click on the "([^"]*)" (?:button|link|icon|element|dropdown|tab), removing the "([^"]*)" overlay if it interferes$/,
  { timeout: 45000 },
  async function (this: ScenarioWorld, elementKey: ElementKey, overlayKey: ElementKey) {
    const {
      screen: { page },
      globalConfig,
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const overlayIdentifier = getElementLocator(page, overlayKey, globalConfig);

    let lastError: unknown;
    for (let attempt = 0; attempt < 5; attempt++) {
      const overlayVisible = await page.locator(overlayIdentifier).isVisible().catch(() => false);
      if (overlayVisible) {
        await page.evaluate((sel) => {
          document.querySelectorAll(sel).forEach((el) => el.remove());
        }, overlayIdentifier).catch(() => {});
      }
      try {
        await clickElement(page, elementIdentifier, { timeout: 8000 });
        return;
      } catch (error) {
        lastError = error;
      }
    }
    throw lastError;
  }
);

// For a link/button whose own click handler is confirmed live to
// sometimes not be bound yet the instant it becomes interactable (a
// lazy-binding quirk, not a missing-element problem) - e.g. Watco's
// "Enter address manually" link, whose first click can do nothing.
// Clicks once, checks whether the expected REVEALED element appeared
// within a short window, and clicks again (once) only if it didn't -
// deliberately not force, and deliberately not an unconditional double-
// click, since this link TOGGLES its target open/closed: blindly
// clicking twice would reopen-then-close it right back, undoing the
// very thing this step exists to make reliable.
When(
  /^I click on the "([^"]*)" (?:button|link|icon|element|dropdown|tab), retrying until the "([^"]*)" appears$/,
  async function (this: ScenarioWorld, elementKey: ElementKey, revealedElementKey: ElementKey) {
    const {
      screen: { page },
      globalConfig,
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const revealedIdentifier = getElementLocator(page, revealedElementKey, globalConfig);

    await clickElement(page, elementIdentifier, { timeout: 15000 });
    const appeared = await page
      .waitForSelector(revealedIdentifier, { state: "visible", timeout: 5000 })
      .then(() => true)
      .catch(() => false);

    if (!appeared) {
      await clickElement(page, elementIdentifier, { timeout: 15000 });
      await page.waitForSelector(revealedIdentifier, { state: "visible", timeout: 15000 });
    }
  }
);

// For an element that only sometimes appears (an optional interstitial, a
// modal shown only on a fresh page load, etc.) - clicks it if it shows up
// within a short window, otherwise moves on without failing the scenario.
//
// Worst case this step's own logic can take ~28s (8s appear-check + up to
// 20s of dismiss-retry below) - and waitFor below only re-checks its own
// timeout at the START of each retry iteration, so a slow iteration (a
// clickElement + a 4s hidden-check) can carry it past its nominal 20s by
// close to another full iteration. That total exceeds some projects'
// SCRIPT_TIMEOUT (as low as 20000ms) - confirmed live on Insinkerator EU:
// the interaction itself succeeded (country correctly switched, modal
// gone) but Cucumber's own step timeout fired first and failed the
// scenario anyway. An explicit per-step timeout, matching the same 45000ms
// the "dismissing ... if it interferes" steps below already use rather
// than a tightly-calculated figure, removes the dependency on whatever
// SCRIPT_TIMEOUT happens to be configured for a given project and leaves
// real margin for that overshoot.
When(
  /^I click on the "([^"]*)" (?:button|link|icon|element|dropdown|tab) if present$/,
  { timeout: 45000 },
  async function (elementKey: ElementKey) {
    const {
      screen: { page },
      globalConfig,
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const appeared = await page
      .waitForSelector(elementIdentifier, { state: "visible", timeout: 8000 })
      .then(() => true)
      .catch(() => false);

    if (appeared) {
      // Confirms the click actually dismissed it, rather than firing once
      // and hoping - a click that doesn't register (or an element that
      // reappears, e.g. a cookie-consent banner re-triggered by a later
      // async request on the same page, confirmed live on one project)
      // would otherwise silently leave it blocking every subsequent
      // interaction in the scenario. Retries the click itself, not just
      // the wait, for exactly that reappearing case.
      //
      // Only re-clicks while the element is still visible. CONFIRMED (InSinkErator
      // EU staging, 2026-11-29, 3 RETRIED scenarios): "Select Portugal" reloads
      // the page, which sometimes took longer than the 4s hidden-check, so the
      // next iteration clicked a button that had already gone and waited 30s
      // for it, failing a step whose click had in fact worked.
      await waitFor(async () => {
        const stillVisible = await page.locator(elementIdentifier).first().isVisible().catch(() => false);
        if (!stillVisible) return true;
        await clickElement(page, elementIdentifier, { force: true, timeout: 5000 });
        return page.waitForSelector(elementIdentifier, { state: "hidden", timeout: 4000 }).then(() => true).catch(() => false);
      }, { timeout: 20000, wait: 500 });
    }
  }
);

// For a listing whose items are individually unpredictable (e.g. a "What's
// On" event list where some events are sold out/expired and simply don't
// render the section this scenario needs), rather than a fixed "1st item"
// click that's only as reliable as whichever item happens to be first
// right now. Navigates to each item's own href in turn (not a click, so a
// dead end doesn't need a "go back") until confirmKey appears on the
// destination, or throws if none of them ever show it. Reusable by any
// project with a similarly unpredictable listing->detail relationship.
When(
  /^I open the first "([^"]*)" element whose "([^"]*)" is present on the destination page$/,
  { timeout: 90000 },
  async function (this: ScenarioWorld, listItemKey: ElementKey, confirmKey: ElementKey) {
    const {
      screen: { page },
      globalConfig,
    } = this;

    const listSelector = getElementLocator(page, listItemKey, globalConfig);

    // The calling "I am on the ... page" step only waits for
    // domcontentloaded, not for a client-fetched listing (e.g. What's On's
    // events) to actually render - without this wait, $$eval below can run
    // before a single item exists yet and collect zero hrefs.
    await page.waitForSelector(listSelector, { state: "attached", timeout: 15000 });

    const hrefs = await page.$$eval(listSelector, (els) =>
      els.map((el) => el.getAttribute("href")).filter((href): href is string => !!href)
    );
    // Dedupe ignoring the #fragment: a card often links to both "/x" and
    // "/x#event-dates", and visiting the same page twice doubled the 8s
    // per-page wait. CONFIRMED live on PizzaExpressLive production
    // (2026-11-13, ~22:00): the first few events listed were that evening's
    // shows, past cutoff with no dates left, so 3 events x 2 links x 8s blew
    // the step's budget and failed 7 scenarios that pass in the morning.
    const uniqueHrefs = [...new Set(hrefs.map((href) => href.split("#")[0]))];

    for (const href of uniqueHrefs) {
      const url = new URL(href, page.url()).toString();
      await page.goto(url, { waitUntil: "domcontentloaded", timeout: 30000 });

      const confirmSelector = getElementLocator(page, confirmKey, globalConfig);
      const found = await page
        .waitForSelector(confirmSelector, { state: "attached", timeout: 8000 })
        .then(() => true)
        .catch(() => false);
      if (found) return;
    }

    throw new Error(`None of the "${listItemKey}" links led to a page where "${confirmKey}" appears.`);
  }
);

When(
  /^I click on the "(\d+(?:st|nd|rd|th))" "([^"]+)" (?:button|link|element)$/,
  async function (
    this: ScenarioWorld,
    elementPosition: string,
    elementKey: ElementKey
  ) {
    const {
      screen: { page },
      globalConfig,
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);

    // Extract number from "2nd", "3rd", "10th", etc.
    const index = Number(elementPosition.match(/\d+/)?.[0]) - 1;

    await page.waitForSelector(elementIdentifier, { state: "visible", timeout: 15000 });
    await clickElementAtIndex(page, elementIdentifier, index, { force: true });
  }
);

// A real (even forced) mouse click still gets hit-tested by the browser at
// the target's on-screen coordinates - if something else is genuinely
// stacked on top there, the click lands on THAT element instead, silently,
// with no Playwright error (force just skips Playwright's own pre-checks,
// it doesn't change what the browser does with the resulting click).
// Confirmed live on Keylite's PDP configurator: its first option card sits
// beneath the sticky product-gallery panel at the viewport size this suite
// runs at, so every click (forced or not) at that card's center actually
// lands on the gallery's chevron-left arrow. Unlike the animating-overlay
// case elsewhere in this codebase (which a "precisely"/retry click waits
// out), this is a static layout overlap that waiting or scrolling doesn't
// resolve - dispatching a real DOM click directly on the element (bypassing
// the browser's own hit-testing entirely) is what a mouse click cannot do.
// Reusable by any project with a similarly permanently-occluded target.
When(
  /^I click on the "(\d+(?:st|nd|rd|th))" "([^"]+)" element via JavaScript$/,
  async function (this: ScenarioWorld, elementPosition: string, elementKey: ElementKey) {
    const {
      screen: { page },
      globalConfig,
    } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const index = Number(elementPosition.match(/\d+/)?.[0]) - 1;

    const elements = await page.$$(elementIdentifier);
    if (index >= elements.length) {
      throw new Error(`Expected: to click index ${index} of "${elementKey}" (${elementIdentifier}) via JavaScript\nFound: only ${elements.length} matching element(s)`);
    }

    await elements[index].evaluate((el: HTMLElement) => el.click());
  }
);

// Combines the JS-dispatch click above with the "retrying until the X is
// displayed" pattern elsewhere in this file - for a target that needs BOTH
// (occluded, so force/real clicks silently miss; AND flaky, so even a
// correctly-landed click can no-op once). Confirmed live on Keylite's blinds
// PDP configurator: advancing off Step 1 straight after filling the serial
// number can silently no-op on the first JS-dispatched click (an "acted
// before client state was ready" race, same class already documented
// elsewhere in this repo) - blindly clicking twice risks double-advancing
// on the run where the first click DID work, since "Next" is the same
// persistent element across every step, not something that disappears once
// clicked. Re-clicking only when the target still isn't showing avoids that.
When(
  /^I click on the "(\d+(?:st|nd|rd|th))" "([^"]+)" element via JavaScript, retrying until the "([^"]*)" is displayed$/,
  async function (this: ScenarioWorld, elementPosition: string, elementKey: ElementKey, targetKey: ElementKey) {
    const { screen: { page }, globalConfig } = this;
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const targetIdentifier = getElementLocator(page, targetKey, globalConfig);
    const index = Number(elementPosition.match(/\d+/)?.[0]) - 1;

    await waitFor(async () => {
      if ((await page.$(targetIdentifier)) != null) return true;

      const elements = await page.$$(elementIdentifier);
      if (index >= elements.length) {
        throw new Error(`Expected: to click index ${index} of "${elementKey}" (${elementIdentifier}) via JavaScript\nFound: only ${elements.length} matching element(s)`);
      }
      await elements[index].evaluate((el: HTMLElement) => el.click());
      await page.waitForTimeout(1000);
      return (await page.$(targetIdentifier)) != null;
    }, { timeout: 20000, wait: 500 });
  }
);

// For an overlay that isn't just present once (the "removing the X
// overlay if it interferes" click variants already handle that) but gets
// RE-INSERTED on every page load / re-render throughout a scenario - a
// one-shot removal right before a single click can still lose a race
// against it reappearing, confirmed live (PizzaExpressLive's undismissable
// "outdated browser" banner): removing it, then clicking, still
// intermittently got intercepted, since the removal and the click are two
// separate steps with a gap between them for it to come back. addInitScript
// runs on every subsequent navigation on this page for the rest of the
// scenario (unlike a one-off page.evaluate removal), and the MutationObserver
// catches a re-render on the CURRENT document too, not just a fresh
// navigation - so call this once, early in a scenario, rather than
// per-click. Reusable by any project with a similar persistent nuisance
// element (a chat widget, a survey prompt) that keeps re-inserting itself.
Given(
  /^I permanently remove the "([^"]*)" overlay for this scenario$/,
  async function (this: ScenarioWorld, overlayKey: ElementKey) {
    const { screen: { page }, globalConfig } = this;
    const overlaySelector = getElementLocator(page, overlayKey, globalConfig);

    const stripAndObserve = (selector: string) => {
      const strip = () => document.querySelectorAll(selector).forEach((el) => el.remove());
      strip();
      new MutationObserver(strip).observe(document.documentElement, { childList: true, subtree: true });
    };

    // addInitScript only attaches its own observer to documents created by
    // a FUTURE navigation - it does nothing for the document already
    // loaded right now, so that one needs the exact same observer wired up
    // directly via evaluate() too, not just a one-off removal (confirmed
    // live: a one-off strip() here still occasionally lost the race
    // against the banner reinserting itself before the very next click).
    await page.addInitScript(stripAndObserve, overlaySelector);
    await page.evaluate(stripAndObserve, overlaySelector).catch(() => {});
  }
);

// For a set of otherwise-identical options where some are legitimately
// disabled (a fully-booked appointment slot, a sold-out size) and which
// ONE is available can change between runs - confirmed live need on
// Indespension's towbar fitting-date picker: a hardcoded specific
// day/time slot kept failing on repeat runs because that exact slot
// becomes unavailable after being booked once (this is a REAL booking,
// not a mock), so a fixed testid is a one-shot selector, not a reusable
// one. The mapping key should resolve to ALL the candidate elements (e.g.
// a wildcard/shared-prefix selector matching every slot button), not a
// single specific one - this step then picks whichever of them is
// actually enabled right now. Reusable by any project with a similar
// "several options, availability varies" shape.
When(
  /^I click on the first enabled "([^"]*)" (?:button|link|element)$/,
  async function (this: ScenarioWorld, elementKey: ElementKey) {
    const { screen: { page }, globalConfig } = this;
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const candidates = page.locator(elementIdentifier);

    await candidates.first().waitFor({ state: "visible", timeout: 15000 });

    // Confirmed live on Indespension's towbar fitting-date picker: a
    // candidate can render as visible immediately but start out disabled,
    // with its real enabled/disabled state settling ~1-1.5s later (e.g.
    // availability data loading asynchronously after render). Checking
    // isEnabled() only once, right after the visibility wait above, can
    // catch every candidate mid-load and wrongly report none available -
    // so poll for a few seconds instead of checking once.
    const clicked = await waitFor(async () => {
      const count = await candidates.count();
      for (let i = 0; i < count; i++) {
        const candidate = candidates.nth(i);
        if (await candidate.isEnabled()) {
          await candidate.click();
          return true;
        }
      }
      return false;
    }, { timeout: 5000, wait: 250 }).catch(() => false);

    if (!clicked) {
      const count = await candidates.count();
      throw new Error(`None of the ${count} "${elementKey}" candidates are currently enabled.`);
    }
  }
);

// For a click-triggered client-side route change that silently no-ops
// sometimes - confirmed live on MIPA's PLP "View Product" links: the
// click itself always succeeds (Playwright never sees an error), but the
// site's own Next.js router occasionally throws "TypeError: Failed to
// fetch" internally fetching the route's data and just stays on the same
// page, with no visible error and nothing for a plain click step to
// catch. Re-clicking when that happens (rather than failing the whole
// scenario) matches the same "retry the action itself, not just the
// wait" pattern the checkbox retry step above already uses. Reusable by
// any project with a similarly flaky client-side navigation.
When(
  /^I click on the "([^"]*)" (?:button|link|element), retrying until redirected to the "([^"]*)" page$/,
  { timeout: 60000 },
  async function (this: ScenarioWorld, elementKey: ElementKey, pageId: PageId) {
    const { screen: { page }, globalConfig } = this;
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);

    // Give each click up to 8s to redirect before re-clicking, rather than a
    // fixed 1s. Confirmed live (HIB feature-hib-170 login, 2026-09-29): the
    // sign-in POST /auth routinely takes 2-4s+ on a slow release API, so a
    // re-click after 1s landed mid-submission and kept interrupting it until
    // the 20s budget ran out - even though a single click would have worked.
    await waitFor(async () => {
      if (currentPathMatchesPageId(page, pageId, globalConfig)) return true;
      await clickElement(page, elementIdentifier, { timeout: 15000, force: true });
      const deadline = Date.now() + 8000;
      while (Date.now() < deadline) {
        await page.waitForTimeout(500);
        if (currentPathMatchesPageId(page, pageId, globalConfig)) return true;
      }
      return false;
    }, { timeout: 45000, wait: 500 });
  }
);

// Same flaky-click problem as above, but for a click whose expected
// outcome is a resulting element appearing (a toast, a modal) rather than
// a page redirect - confirmed live on MIPA's Register form: the SEND
// button click occasionally no-ops the same way (no error, nothing
// happens) with no navigation involved to detect it by.
When(
  /^I click on the "([^"]*)" (?:button|link|element), retrying until the "([^"]*)" is displayed$/,
  // Explicit budget: the 20s retry window below plus a slow click can exceed
  // SCRIPT_TIMEOUT (20s on Indespension) - confirmed 2026-09-29, cucumber cut
  // this step off mid-retry on staging's Menu button.
  { timeout: 45000 },
  async function (this: ScenarioWorld, elementKey: ElementKey, targetKey: ElementKey) {
    const { screen: { page }, globalConfig } = this;
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    const targetIdentifier = getElementLocator(page, targetKey, globalConfig);

    await waitFor(async () => {
      if ((await page.$(targetIdentifier)) !== null) return true;
      await clickElement(page, elementIdentifier, { timeout: 15000, force: true });
      await page.waitForTimeout(1000);
      return (await page.$(targetIdentifier)) !== null;
    }, { timeout: 20000, wait: 500 });
  }
);

// For a list/table where the action belongs to ONE specific row - the row
// holding a value this scenario created and remembered - rather than a
// positional "first row". Confirmed live on Andy Thornton's account
// Moodboards list (2026-09-30): the test account is shared with other people
// and already holds their moodboards, so a delete must target only the
// scenario's own row. All three are mapping keys/variable names: the control
// to click, the row selector, and the remembered text that identifies it.
When(
  /^I click on the "([^"]*)" inside the "([^"]*)" containing the remembered "([^"]*)"$/,
  async function (this: ScenarioWorld, elementKey: ElementKey, rowKey: ElementKey, variableName: string) {
    const { screen: { page }, globalConfig } = this;
    const remembered = this.globalVariables[variableName];
    if (remembered === undefined) {
      throw new Error(`No remembered text found for "${variableName}" - remember it first.`);
    }
    const row = page.locator(getElementLocator(page, rowKey, globalConfig)).filter({ hasText: remembered });
    await row.first().waitFor({ state: "visible", timeout: 15000 });
    const count = await row.count();
    if (count !== 1) {
      throw new Error(`Expected exactly one "${rowKey}" containing "${remembered}", found ${count} - refusing to guess which to act on.`);
    }
    await row.locator(getElementLocator(page, elementKey, globalConfig)).first().click();
  }
);

// For content that only renders once it enters the viewport (lazy-loaded
// carousels, recommendation blocks). CONFIRMED live on JT Dove production
// (2026-12-17): the PDP's related-products wrapper is in the DOM at once,
// but its cards only load after it is scrolled into view, so a test that
// never scrolls waits on cards that will never appear.
When(
  /^I scroll the "([^"]*)" into view$/,
  async function (this: ScenarioWorld, elementKey: ElementKey) {
    const { screen: { page }, globalConfig } = this;
    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    await page.locator(elementIdentifier).first().scrollIntoViewIfNeeded({ timeout: 15000 });
  }
);
