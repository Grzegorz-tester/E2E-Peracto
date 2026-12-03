import { Then, When } from "@cucumber/cucumber";
import { ScenarioWorld } from "../../setup/world";
import { waitFor } from "../../support-functions/wait-for-behaviour";

// Counts requests whose full URL matches a regex, for "this action must not
// repeat a call" checks. Built for HIB-120 (2026-11-29): the Find a Retailer
// page used to re-geocode the postcode on every re-render; the fix means one
// search makes exactly one GeocodeService.Search call, and changing the
// retailer-type select afterwards re-filters the list with no new lookup.
// Every resource type is counted (Google's geocoder uses JSONP <script>
// requests, not fetch/XHR). The listener stays registered for the rest of
// the scenario, like the network-errors listener.
When(/^I start counting requests to URLs matching "([^"]*)"$/, async function (this: ScenarioWorld, urlPattern: string) {
    const { screen: { page } } = this;
    const urlRegex = new RegExp(urlPattern);
    const key = `__requestCount:${urlPattern}`;
    this.globalVariables[key] = "0";
    page.on("request", (request) => {
        if (urlRegex.test(request.url())) {
            this.globalVariables[key] = String(Number(this.globalVariables[key] || "0") + 1);
        }
    });
});

// Polls until the count reaches the expected number (a request can land a
// moment after the UI updates), then holds for holdMs and checks it has not
// gone past it - an exact count has to rule out a late duplicate too.
Then(/^exactly (\d+) requests? to URLs matching "([^"]*)" should have been made$/, async function (this: ScenarioWorld, expected: string, urlPattern: string) {
    const key = `__requestCount:${urlPattern}`;
    if (this.globalVariables[key] === undefined) {
        throw new Error(`Not counting requests to "${urlPattern}" - "I start counting requests to URLs matching" must run first.`);
    }
    const count = () => Number(this.globalVariables[key]);
    const target = Number(expected);
    await waitFor(() => count() >= target, {
        timeout: 15000,
        expected: `at least ${target} request(s) to URLs matching "${urlPattern}"`,
        describeActual: async () => `${count()} request(s) made`,
    });
    const holdMs = 3000;
    await new Promise((resolve) => setTimeout(resolve, holdMs));
    if (count() !== target) {
        throw new Error(`Expected exactly ${target} request(s) to URLs matching "${urlPattern}", found ${count()} (checked again ${holdMs}ms after reaching ${target}).`);
    }
});
