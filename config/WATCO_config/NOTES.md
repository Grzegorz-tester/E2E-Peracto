# WATCO automation notes

Watco UK storefront (watco.co.uk), the reference market for 8 Watco storefronts. Search/listing is Bloomreach-driven, card payments go through Adyen, PDP reviews are a Feefo widget. Runs `src/features/WATCO_features/` (UK VAT suite + UK-only PDP extras) plus the shared `src/features/WATCO_SHARED_features/`.

This file also holds the knowledge shared by every market (see "Shared across all Watco markets" below). Market files (`config/WATCO_<REGION>_config/NOTES.md`) only add market-specific facts.

## Shared across all Watco markets

### Shared suite (`src/features/WATCO_SHARED_features/`)
- Built 2026-09-06/07 and wired into every market's staging AND prod `FEATURE_PATH` (alongside that market's own VAT folder). 12 files, 24 scenarios: address-book, basket (3), change-password, forgotten-password, home, login (2), order-history, pdp (3), plp-browse-filter-sort (6), quote (2), search (2), vat-toggle.
- Edit only the shared `.feature` files for golden-path behaviour; never copy them into a market folder. Market differences live purely in each market's `config/WATCO_<REGION>_config/` (routes, translated mappings).
- Design rules that keep it market-agnostic: no locale text in Gherkin; positional keys ("first category link", "second brand filter checkbox"); sort chosen by ordinal ("3rd" = Price Low to High on staging-uk's order: Most Popular, High-Low, Low-High, A-Z, Z-A), so each market's dropdown order must be re-verified; address-book scopes to its own typed marker "Velstar Test Automation Address" and always deletes it again.
- Search term "epoxy" is relied on by pdp/basket/quote and the VAT suites in every market. basket.feature's two-product scenario also searches "mixing stick" (English): not confirmed to return a result on non-English markets.
- Scenarios added 2026-09-09 (vat-toggle, both search scenarios, quote, pdp colour swatch + reviews) were only confirmed on staging-uk. Their element keys ("Ex VAT toggle", "search results heading", "colour option swatches", "reviews section", "Add to quote", quote keys) and the `quote-list`/`quote-detail` pages exist ONLY in `WATCO_config` as of 2026-10-24, so expect them to fail on the other 7 markets until mapped (inferred from config, not a live run).

### Known site defects (all markets)
- PLP price sort is genuinely broken in both directions (confirmed 2026-09-09 on staging-uk AND watco.co.uk prod, client ticket raised). The two "Sorting by price" scenarios are EXPECTED RED until Watco fixes it. Don't re-scope selectors hunting another false positive; check the ticket first. Lead (unverified): the sort uses a cached/default price rather than the displayed "From" price.
- Product links in search results and PLP "View product" cards are absolute URLs to an internal Bloomreach content host that doesn't resolve publicly (confirmed on staging). Use `I click on the "X" link via its href on this origin`, which rewrites the host.

### Quirks and gotchas (all markets)
- Adyen drop-in: on markets offering several methods (BE-FR/BE-NL open on "Bancontact card", which has no CVC) the step selects the "scheme" card method and scopes fields to `.adyen-checkout__payment-method--selected`, because unselected methods stay mounted hidden. The pay button mapping must be scoped the same way (done for BEFR/BENL); an unscoped one silently clicks Bancontact's hidden button and the page just stays on payment. Confirmed live 2026-10-24.
- RETRACTED: "PLP sort/filter/pagination broken on prod" (2026-09-09). Prod `/floors` has a static Bestsellers block above the real grid using the same `.card-fresh` component; unscoped selectors read its never-changing first card. A ticket had already gone to the client before this was caught. UK `plp.json` keys are scoped to `#results-container`; sibling markets still use bare `.card-fresh` (staging has no Bestsellers block, so it is a no-op there, but check any prod "first card" assertion).
- "Update basket" form action is untranslated `/basket/update` on every market, even where the basket page route is translated. Fixed 2026-09-07 in BENL/NL/FR/DE/PL/BEFR mappings.
- `added-to-basket` route must be each market's real translated route (FR/DE/PL/BEFR had the English placeholder until 2026-09-07).
- Basket "Update" button stays disabled until the quantity value changes; clicking it earlier (even forced) is a silent no-op. Wait for enabled.
- Native `confirm()` dialogs are auto-dismissed by Playwright; use `..., accepting the confirmation dialog` for JS-confirm deletes (address book).
- The cookie preference-centre overlay reappears mid-scenario and swallows `force: true` clicks. Every significant click carries `, removing the "cookie preference centre overlay" overlay if it interferes`; the `dismissing ... if it interferes` variant was needed on PL. A missing clause on "Save details" caused the 2026-09-07 account-profile failure.
- Marketing-agreement `<label>` wraps a long paragraph: needs a precise (non-forced) click.
- "Enter address manually" link's handler binds late; use the `retrying until the ... appears` click, never a blind double-click (it toggles).
- Ex VAT / Inc VAT toggle is a full-page `/toggle-tax/...` link; both labels are always in the DOM, one hidden via `d-none`, so text checks can't see the state.
- Zero-results search still renders a "you might like" carousel with `.card-fresh` cards; assert the "Products (0)" tab / "Viewing 0 of 0" count instead.
- Filtering, sorting and paginating are full navigations and the page size hides count changes; assertions compare the first card title before/after.
- PDP colour options are custom `<div>` swatches (`.product-configurable__swatch`, "current" class), not native inputs.
- Login: the generic `I am navigating the page as a "X" user` flow times out on Watco; log in through the form steps (as quote.feature does). Only `WATCO_STAGING.env` sets `LOGIN_URL`/`LOGIN_SUCCESS_URL`.
- RETRACTED (WAT-305): "account profile Save details doesn't persist VAT". Real cause: Company, Job function and Industry sector are required on the profile form but never collected at registration, so native HTML5 validation silently blocks the submit. Confirmed 2026-08-26 on every market; scenarios fill them first. Same lesson as other Peracto forms: check required fields before calling it a site bug.
- Express checkout never offers Pay on Account on any market (asserted by localised name where relevant).
- Prod registration has reCAPTCHA ("The form ReCaptcha has failed", 2026-08-26), hence `@completes-registration` is excluded on prod.

### Accounts, data and safety (all markets)
- User types (every `users.json`): "account test user 1", "account test user with vat", "guest". Credentials come from `.env` as `<PROJECT>_ACCOUNT_TEST_USER_1_EMAIL/_PASSWORD` and `<PROJECT>_ACCOUNT_TEST_USER_WITH_VAT_EMAIL/_PASSWORD`, where `<PROJECT>` is the env's `PROJECT=` slug upper-cased (e.g. `WATCO_DE`, `WATCO_DE_PROD`).
- Credentials history: all Watco vars were lost in the 2026-09-16 `.env` wipe and restored 2026-10-22; login check that day passed 28/32. Still invalid (as of 2026-10-22, need new passwords from the user): `ACCOUNT_TEST_USER_1` for BEFR, BENL, FR and NL PROD. Note: the 2026-10-20 audit note saying "no Watco credentials locally" predates the restore and is stale.
- "account test user with vat" is a shared, mutated account (basket and saved address persist). `logged-in-checkout-vat-persistence.feature` places TWO real Pay on Account (Adyen card on PL) orders per run on staging and expects the account to start at its VAT baseline; an interrupted run leaves it dirty and the next run fails loudly. Baseline values are in each market file's docblock.
- Order history needs a verified email; order-history.feature deliberately uses "account test user 1". On prod the order list is empty (no real orders allowed), so `@requires-order-history` is excluded there.
- change-password only exercises mismatch validation; forgotten-password only requests a reset. Never complete either: it would break the shared account everywhere.
- `account-profile-vat-save.feature` and the registration success scenario register a new throwaway account each run (accounts accumulate; known leak per the 2026-10-20 audit).
- Quote clean-up: the logged-in quote scenario deletes its own quote (UK, live-verified 2026-10-22, account at zero quotes). On prod it would create and delete a quote on the test user's account; the other 7 markets fail before creating anything.
- Prod (`*_PROD.env`): no orders, no registration, no real form submissions. Excluded tags: `@places-real-order`, `@completes-registration`, `@requires-order-history`; persistence scenarios also call `Given I require staging for this scenario`. As of 2026-09-07 the shared suite was wired on prod but not yet run there; UK prod was exercised for the PLP investigation on 2026-09-09.
- UK prod run 2026-11-10 (37 scenarios, 30 passed):
  - `basket-promo-code.feature` is staging-only (the code doesn't exist on prod) but wasn't tagged, so the `I require staging` guard failed it on prod. Now tagged `@not-on-production`.
  - Brand filter false failure: the first card ("Watco Concrex Flex") is also a "Watco Specialist" product, so it stays first after filtering. The scenario now compares the `PLP results count` ("Viewing 1 - 24 of N", `.resultsCount-container`; two copies per page, the key takes the first). On every non-UK market staging this element attaches empty and fills in a moment later.
  - Prod is intermittently very slow for the runner: home/PLP DOMContentLoaded from 2s up to 30s+, product grid up to 20-30s, while curl TTFB stays ~1s. The document and a Cloudflare `/cdn-cgi/challenge-platform/scripts/jsd/main.js` script were the slow requests (no `cf-mitigated` challenge header seen). Scenarios that fail vary from run to run and got worse with repeated runs in the same hour, so the site looks like it's throttling the runner. Same class as Andy Thornton prod. `SCRIPT_TIMEOUT=20000` is shorter than the 60s goto timeout, so slow loads die as "function timed out".
  - Both "Sorting by price" scenarios PASSED on UK prod AND UK + DE staging on 2026-11-10 (no retries on staging). Looks fixed; confirm against the client ticket before dropping the "expected red" note above.
  - Fix verified 2026-11-10: PLP feature 6/6 on UK staging and DE staging; brand filter passed on UK prod (on retry, during the slow spell).
  - Basket "Update basket" stayed disabled after "basket quantity increase" (prod, twice). CONFIRMED test-side race, not a site bug: the "+" handler is bound by the main script (production.*.js, 6s+ on slow prod); clicked before that it's a silent no-op. After a full load "+" works on prod and staging. Fixed with `I wait for the page to settle` before the click; basket.feature 3/3 on prod. Prod basket also shows a 3% "Adjustments" surcharge line on every basket (site banner), so "basket adjustments should not be displayed" doesn't hold on prod.
- Watco admin: no automated coverage (user, 2026-08-25: "watco is actually slightly different"). CONFIRMED 2026-10-24: it is the OLD server-rendered Peracto (v6.1) at `<storefront host>/peracto` (e.g. https://staging-uk.watco.pub/peracto), Symfony login form (`_username`/`_password`), DataTables lists; NOT the React Peracto Admin the CARBON_ADMIN_SHARED suite targets. Promotions at `/peracto/store/promotions` (88 legacy ones on staging-uk, all expired 2021-22). Roles are a multi-select on the user edit form (Super Admin/Admin/Sales/Marketing/Trade/User/...).
- Admin access (staging-uk): the Velstar "Test Automation" account (plus-aliased address in `.env`, not a storefront test user) was given the Admin role on 2026-10-24 at the user's request, using a 9xb colleague's login that must not be stored or reused. Other markets' admins unchecked.

### Onboarding a new Watco market
PLP category-slug regex, translated routes and mapping text, brand-filter/sort ordinal check, "Update basket" form action, real `added-to-basket` route, and whether "account test user 1" is email-verified (order history). Then add the UK-only keys listed above if those scenarios should pass.

## Environments
- `env/WATCO_STAGING.env` -> https://staging-uk.watco.pub (staging, free rein; slug `watco`).
- `env/WATCO_PROD.env` -> https://www.watco.co.uk (production, read-only rules; slug `watco_prod`).
- `env/WATCO_RELEASE.env` -> UK feature/release site, currently https://wat-389.uk.watco.pub (WAT-389, added 2026-12-22; slug `watco_release`). Treated as staging. It has its OWN database: staging-uk accounts don't log in there. Each other market has `env/WATCO_<MARKET>_RELEASE.env` -> https://wat-389.<market>.watco.pub (slug `watco_<market>_release`).
- Header comments in the `*_PROD.env` files describe the older "UI_AUTOMATION_HOST=production only" exclusion; the gate now also triggers on the `_PROD` suffix (see CLAUDE.md).

## Test accounts and data
- Admin login: `WATCO_ADMIN_ADMIN_EMAIL`/`WATCO_ADMIN_ADMIN_PASSWORD` (Velstar "Test Automation" account, Admin role, staging-uk only).
- FIXTURE, do not delete: staging-uk promotion id 647 "Velstar Test Automation - VELSTARTEST1 (do not delete)", code VELSTARTEST1, 1% basket line items percentage discount, all roles, unlimited, active 2026-10-01 to 2030-12-31. Backs `basket-promo-code.feature`.
- Admin quirk: saving a promotion with an empty end date fails with "Please enter a valid date and time", although older promotions have none. Set a far-future end date.
- Basket summary rows (Adjustments, Bulk discount) are always in the DOM, hidden via `hide` with £0.00; map them with `:not(.hide)` for "should not be displayed" checks.
- `WATCO_ACCOUNT_TEST_USER_1_*`, `WATCO_ACCOUNT_TEST_USER_WITH_VAT_*` (staging); `WATCO_PROD_ACCOUNT_TEST_USER_1_*`, `WATCO_PROD_ACCOUNT_TEST_USER_WITH_VAT_*` (prod). All working at the 2026-10-22 check.
- "account test user 1" is email-verified on staging-uk and has real past orders, so order-history runs. "account test user with vat" is NOT verified (can't view order history).
- UK registration requires email verification (unlike FR/BE-FR).

## Known site defects (expected red)
- PLP price sort (shared, above).

## Quirks and gotchas
- UK guest Pay on Account enforces a £500 minimum (new-customer minimum-order notice is UK and IE only). Pay on Account is always offered regardless of VAT.
- VAT validation accepts the XI (Northern Ireland) prefix and rejects a too-long GB number.
- Adyen test-card payments ARE automated (`I fill in the Adyen test card details`, card 4111..., no 3DS on staging): `guest-checkout-card-payment.feature` on all 8 markets, plus PL persistence. Apple/Google Pay sheets are not (Chromium has no ApplePaySession). No email-reading infrastructure.
- Only UK has the Bestsellers-scoped `#results-container` PLP keys and the quote/search/vat-toggle/pdp-extra mappings.
- Stale comment: `logged-in-checkout-vat-persistence.feature` still calls profile "Save details" a confirmed bug; superseded by the WAT-305 retraction.

## WAT-389 / WAT-400 front-end form validation (feature sites, 2026-12-22)
- Shared by all 8 markets: `src/features/WATCO_SHARED_features/form-validation.feature` (@WAT-389), run from `WATCO_RELEASE.env` (UK) and `WATCO_<MARKET>_RELEASE.env` (wat-389.<market>.watco.pub). Every staging/prod env sets `EXCLUDE_TAGS=@WAT-389` until it is released; drop that on release.
- No locale text in the Gherkin. `{msg:<key>}` reads `config/<PROJECT>_config/form-validation-messages.json`, copied verbatim from the WAT-400 attachments (update from the ticket, not the site). `{data:<key>}` reads `test-data.json` (market address data). Market differences in CMS forms are handled by the form's own `required` attributes (`every required field ... / no optional field ...`, `fill in every required field ... with test data`) and a structural summary check (`<label>: <error>` per invalid field).
- Market-dependent tags excluded per release env: `@uk-only` (real submissions/orders: the user approved them for UK only, 2026-12-22; and Lifting the Lid), `@catalogue-form` (UK/DE/FR/IE), `@sample-form` (UK/DE/FR/NL/PL/IE), `@sample-request-page` (UK/FR), `@product-question` (UK), `@change-email` (UK/FR/IE/BE-FR; not linked on DE/NL/PL/BE-NL), `@coverage-calculator` (not on FR's product).
- Products: Epoxy Gloss Coat (UK/IE/NL/BE-NL, FR/BE-FR "Laquesol Epoxy"), Epoxyguard on DE/PL (`form-validation-product` page id; regex must match the route or "I am on" waits forever).
- Every feature site has its OWN database: accounts `WATCO_RELEASE_*` (UK) and `WATCO_<MARKET>_RELEASE_ACCOUNT_TEST_USER_1_*` (registered 2026-12-22, plus-aliased, log in without email verification), each with profile filled and a "Velstar Test Automation Address" saved. Don't delete them.
- Generic steps: `assertions/verify-form-validation.ts`, `interactions/form-validation.ts`, `support-functions/form-validation.ts`.
- Gotchas: invisible reCAPTCHA sends one `api2/reload` by itself ~3s after load, so the "no challenge request" scenarios wait for it before counting. The bframe iframe is always in the DOM (hidden): assert "not visible". OneTrust is blocked per scenario. CMS forms share field ids, so CMS keys are scoped to the form. Checkout toggles and the quote-name pencil bind late: settle, then `retrying until ... appears`. Unticking "billing same as delivery" leads to `<checkout>/billing`. The feature sites are slow under parallel load: release envs use SCRIPT_TIMEOUT=45000 and PARALLEL=1.
- Known issues 1-7 and 9 labelled in each market's `known-issues.json`. Known issue 8 (login message squeezed) doesn't fail the overlap check; needs a manual look. REG-012 (@unverified over-length Phone): no length validation on the catalogue Phone field.

## Coverage and gaps
- Staging 28/28 on 2026-09-07 (before the 2026-09-09 shared additions). No full-run result recorded since.
- UK-only: `pdp-datasheet-and-cross-sell.feature`, pinned to "Watco Epoxy Matt Coat" because tabs/cross-sell are per-product CMS content (the "epoxy" search result has neither).
- 2026-10-24 gap audit (live crawl of staging-uk vs every feature file). Closed: guest checkout with card payment on all 8 markets (`guest-checkout-card-payment.feature`, per-market because the address is market data; all 8 passed live 2026-10-24, confirmation total = checkout total).
- Closed 2026-10-24: promo codes on UK (`basket-promo-code.feature`, valid 1% discount + removal, invalid code rejected; 2/2 live). Other markets need their own fixture in their own admin first.
- Still open from that audit, in priority order: promo codes on the 7 non-UK markets, delivery option selection/charge, lead-gen forms (Contact us, Request a sample/quote/catalogue, site visits, newsletter; may email real Watco staff, check with the AM before submitting), PDP coverage calculator / "Add all to basket" / Q&A, basket Quick Buy, logout / Contact preferences / Technical library, quote management beyond create, product finder. Plus mapping the 2026-09-09 shared keys on the 7 non-UK markets (see shared suite section).
- Admin: read-only suite added 2026-10-24 as its own project, `WATCO_ADMIN` (UK staging only, 21/21); see `config/WATCO_ADMIN_config/NOTES.md`.
- Not covered: confirmation emails.

## Tips for extending
- Add new golden-path scenarios to `WATCO_SHARED_features` and map their keys in all 8 configs, not just UK.
- Pin product-specific content (data sheets, cross-sell) per market only after confirming an equivalent SKU.
- 2026-11-22 duplicate trim (WATCO_SHARED): removed login.feature valid-login scenario; the identical login opens address-book.feature and change-password.feature in every market, staging and prod. Wrong-password scenario kept.

_Last reviewed: 2026-10-24. Sources: memory notes + feature file comments._
