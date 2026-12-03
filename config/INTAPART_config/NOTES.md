# INTAPART automation notes

Intapart storefront (recycled vehicle parts, Peracto, Next.js pages router). Set up 2026-11-26 for IN-45 (Next.js 14.2.35 -> 15/16, React 18 -> 19). Runs `src/features/INTAPART_features/`. Its Peracto Admin is the separate `INTAPART_ADMIN` project (`config/INTAPART_ADMIN_config/NOTES.md`).

## Environments
- `env/INTAPART_STAGING.env` -> `https://staging.intapart.pub/` (staging, Next 14.2.35, free rein: real orders OK).
- `env/INTAPART_RELEASE.env` -> `https://feature-next-15.intapart.pub/` (IN-45 branch, Next 15.5.29 on 2026-11-26). Treated as staging. Shares the staging API (`staging-api.intapart.pub`), so orders, basket and form submissions land in staging.
- `env/INTAPART_PROD.env` -> `https://intapart.com` (live, read-only, added 2026-12-01). Never place orders, submit forms or register there; PRODUCTION_UNSAFE_TAGS keep those out. There is no live test account, so `EXCLUDE_TAGS=@requires-test-account` drops every scenario that logs in. To add one: `INTAPART_PROD_LOGGED_IN_*` in `.env` (`PROJECT=intapart_prod`), then remove that exclusion.
- Tags: `@submits-real-form` on contact, PDP enquiry, no-results enquiry, newsletter and password reset; `@requires-test-account` on scenarios that log in; `@not-on-production` on the valid promo (staging fixture).
- curl from this machine fails the TLS handshake to feature-next-15 (local security proxy); Chromium is fine.

## Test accounts and data
- User types: `logged in`, `guest`. Credentials: `INTAPART_LOGGED_IN_EMAIL` / `INTAPART_LOGGED_IN_PASSWORD` (`PROJECT=intapart`). Login lands on the homepage ("Hi <name>. You're signed in."), so `LOGIN_SUCCESS_URL` is the bare host.
- Test product: `/products/r-door-mirror-103535` (BMW 5 Series mirror, £360). Staging does not reduce stock after an order, so it stays purchasable.
- Test reg `AB12CDE` resolves (staging API `/car-details`) to a 2017 Vauxhall Astra. Each check is a real reg lookup, so keep to one per scenario.
- Fixture, do not delete: staging promotion 2 "Velstar Test 1% Off" (identifier `velstar-test-1-percent`, code `VELSTARTEST1`, 1% off, 999999 uses, priority 999, no end date), created 2026-12-01 with the code added before the first save so it never auto-applies. Backs the valid promo scenario (£360.00 -> £356.40) and the admin promotion scenarios. Staging had no promotions before.
- Delivery options differ: staging "Small: £1.00" and "Test Delivery Service: £9.99" (neither preselected); live only "Small - Express: £12.50" (preselected).
- Opayo Cancel after a decline returns the shopper to `/basket` with the basket intact (staging, 2026-12-01).
- Order detail is `/account/orders/<id>`; the orders list rows are clickable `tr[data-testid="order-<id>"]`, not links. The page shows order number, delivery address, note and method, product card and totals, with no headings or testids around the address blocks.
- Payment: Opayo sandbox hosted pages, `default` Opayo test card (frictionless Visa). Delivery "Test Delivery Service: £9.99" exists on staging. Orders are named "Velstar Test" with delivery note "Velstar Test - automation, please ignore". Order 000458 placed 2026-11-26; orders 463/464 left unpaid by investigation probes.
- Phone validator rejects Ofcom's fictional 07700 900xxx range; use 07912345678.
- Fixtures on the shared account, do not delete: default delivery address "Fred Smith" (W4 4QN) and default billing "Bob Johnson" (MS25GB). Profile name set to "Velstar Test" by my-account.feature from 2026-11-26.
- Compatible-part fixture: `/products/l-door-mirror-126797` (Vauxhall Astra mirror) fits AB12CDE; the BMW mirror doesn't.
- Staging form emails don't go to Intapart staff (confirmed by the user 2026-11-26): forms, enquiries, registration and password resets are submitted for real with "Velstar Test" data and throwaway guest.qa.<timestamp>@velstar.co.uk addresses.
- No promotion fixture: promo codes beyond the invalid-code message need a test promotion (VELSTARTEST1 pattern) created in the staging admin; we have no admin credentials yet.

## Known site defects (expected red)
- **IN-45 REGRESSION, feature-next-15 only (2026-11-26):** opening any react-select dropdown crashes the page ("Application error: a client-side exception has occurred", `TypeError: findDOMNode is not a function`, removed in React 19). Breaks Contact (Type of Enquiry), PDP Make an Enquiry, Register (Customer Type), and likely checkout's Country field. Staging is fine. Red on RELEASE: global-layout "Opening a dropdown doesn't crash the page", forms contact, pdp enquiry, both register scenarios.
- `/parts-by-category` and `/parts-by-brand` crash ("Application error: a client-side exception", `TypeError: Cannot read properties of undefined (reading '0')`) on staging, feature-next-15 (2026-11-26) AND live intapart.com (confirmed 2026-12-01). Both are main-nav items. Not caused by the upgrade. global-layout.feature and content-pages.feature rows stay red; the content-pages titles for those rows are the nav names, not yet seen on a working page.
- `/checkout` logs `Unexpected token '.'` (a script parse error) on staging and feature-next-15. Checkout still works. Not asserted.
- Meta description: `<meta name="description">` has no content on every page checked (staging, feature-next-15 AND live). seo-and-status-codes.feature stays red. `/sitemap.xml` is 404 on all three (not asserted).
- Contact form: saves (201) but reloads onto the homepage with no confirmation message, on staging and feature-next-15. Asserted via the API response.
- Staging content only: a Sell Your Vehicle link is `href="www.rewardingrecycling.co.uk"` (no scheme), so it resolves to a broken intapart URL; live has https://. Not asserted.
- RELEASE only, environment: after Opayo payment the shopper is returned to `staging.intapart.pub/checkout/thank-you` (return URL set by the shared staging API), which redirects to the homepage. guest-purchase-journey.feature is red on RELEASE for this reason. The menu HOME link also points at staging there.
- RELEASE, intermittent (2026-12-01): the logged-in checkout once lost its basket mid-checkout (Order Summary "0 items, £0.00" at the delivery step, Continue would not open Billing, so "same as delivery checkbox" timed out). A rerun of the scenario on its own got past Billing and failed only at the known Opayo return-URL issue. Cause not confirmed; watch for a repeat.

## IN-45 / BEN-379 mapping (Benchmarx Next 15 regressions, re-checked here)
- BEN-389 search term ignored: search.feature (direct `/search?q=` load + reload). Passes on both.
- BEN-390 React errors: global-layout.feature (11 templates). Only the 2 known crashes.
- BEN-393 pagination: category-plp.feature (page 2 + reload). BEN-400 sort options (2 here), BEN-401 per page (20 here), BEN-402 mobile filters: category-plp.feature.
- BEN-394 full reloads: navigation.feature. BEN-395 newsletter message: footer-newsletter-signup.feature (toast).
- BEN-391/392 (branch finder, server actions): no equivalent; forms post straight to the Peracto API.
- 2026-11-26 first pass (29 scenarios): no regressions found. The general-regression gap fill then found the react-select findDOMNode crash above, which only shows when a dropdown is opened (none of the first 29 scenarios opened one).

## Quirks and gotchas
- Add to basket is disabled until a vehicle reg is checked on the PDP (also on live). Any reg enables it, compatible or not. The only visible difference is the alert icon: circle-check (fits) vs triangle-exclamation (doesn't).
- Used parts are single items: basket quantity is fixed at 1 (input disabled).
- Checkout: Collection = one point (Intapart, Daventry), then a Collection Options note, each with its own Continue (use "retrying until"). Logged-in Delivery shows the saved address first, needing its own Continue. Logged-in billing pre-selects inconsistently (Same as delivery / saved billing / nothing), so the test ensures "Same as delivery" is ticked via its label. Logged-in Review has only the T&Cs checkbox (guests also get a marketing opt-in), so the T&Cs mapping targets the box next to the /tcs link.
- Storefront react-selects have no classNamePrefix: use the "... plain react-select" step.
- The mobile menu lists top-level items as <a><h2> (Parts Finder, Parts By Category...), not categories.
- Opayo pages need the `opayo` entry in pages.json for the decline assertions.
- Login, Find Parts and Subscribe buttons are disabled until their inputs are filled.
- Filters live in an off-canvas drawer at every width; it closes with a CSS transform (still "visible" to Playwright), so use `should not be on screen`.
- Desktop and mobile copies of the header, utility bar and filters exist; mappings use `:visible` / `:nth-match`.
- Newsletter success is a react-toastify toast. feature-next-15's newer react-toastify dropped `.Toastify__toast-body`; match `.Toastify__toast`.
- A search with no matches shows an enquiry form, not a "no results" line.
- Search "turbo" matches by model (Porsche 911 Turbo), so names don't contain the term.
- No cookie banner on staging.

## Coverage and gaps
- 20 feature files, 64 scenarios (2026-11-26 general-regression gap fill on top of the IN-45 set): guest + logged-in + Click and Collect purchases, declined card, checkout validation, register, password reset, profile, address book, sign out, basket merge on login, invalid promo, parts finder by vehicle, compatible vs incompatible reg, PDP enquiry, PLP sorts/filters/reload/Clear all, mobile menu + no sideways scroll, contact + search enquiry forms, content pages, footer links, SEO head tags.
- 2026-11-27 final runs (64 scenarios): staging 60/64 (4 known defects: parts-by-category/brand crash, 2 meta description rows). feature-next-15 52/64: same 4, plus 5 react-select findDOMNode regression scenarios, plus 3 checkouts stopped by the Opayo return-URL environment issue (one of them once failed earlier at the added-to-basket popup, intermittent, passed that step on rerun).
- 2026-12-01 gap fill: valid promo (staging + release pass), order detail contents (in logged-in-purchase-journey), Opayo cancel after decline (payments.feature), Parts by Category/Brand content rows (red, known defect), production env (first run 44/51: the 6 known defects plus a staging-only delivery option, fixed), and the INTAPART_ADMIN project.
- Not covered: logged-in journeys on production (no live account), Parts by Category/Brand real content (pages crash everywhere), Opayo return on release (environment).
- guest-purchase-journey is tagged `@places-real-order`; add `as the final real submission` handling is already in place for a future prod env.

_Last reviewed: 2026-12-01._
