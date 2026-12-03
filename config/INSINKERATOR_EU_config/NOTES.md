# INSINKERATOR_EU automation notes

InSinkErator EU multi-market storefront (Peracto, locale-prefixed routes such as `/en-gb`, `/de`). Runs `src/features/INSINKERATOR_EU_features/`, ported from the P3Playwright repo's `insinkerator_eu` tests. The UK suite (`INSINKERATOR_features`) was ported from this one. The ISE Service Portal is a separate project.

## Environments
- `env/INSINKERATOR_EU_STAGING.env` -> `https://staging.insinkerator-eu.work/` (staging, free rein: real CyberSource test-mode orders and registrations OK).
- `env/INSINKERATOR_EU_PROD.env` -> `https://www.insinkerator.eu/` (production, added 2026-11-30): no real orders, registrations or form writes. 37 of the 44 scenarios run; the prod gate drops the 7 tagged ones (see Coverage). `PROJECT=insinkerator_eu_prod` reads `INSINKERATOR_EU_PROD_LOGGED_IN_*` (added 2026-11-30).
- Prod customer accounts are a per-country flag: with Portugal selected, login lands on `/` and every `/account*` route redirects home; with France, everything works (confirmed live 2026-11-30, staging works for both). my-account.feature therefore selects France on every env; the rest of the suite stays on Portugal. `I should be redirected to the login success page` (checks `LOGIN_SUCCESS_URL`) replaces the hard-coded `/account` redirect check there. Read-only smoke 2026-11-30: health check, global layout (incl. warranty finder, NOT WAF-blocked unlike UK prod), navigation, shop PLP, 9/9; logging-in 3/3; my-account (France) 3/3. Full prod regression after the market/product fixes (2026-11-30): 38/38, no retried passes.
- `env/INSINKERATOR_EU_RELEASE.env` -> `https://1-2-0.insinkerator-eu.work/` (release 1-2-0, IE-463 PHP upgrade, added 2026-12-03), treated as staging. Own API (`1-2-0-api.insinkerator-eu.work`) and own database, an older staging snapshot; same test accounts work. It shares STAGING's Algolia index (`staging_insinkerator_eu_product`) and serves staging's sitemap files, so never run the product indexer from the release (it would write release product ids into staging's index).
- `API_BASE_URL` is set per env (staging-api / 1-2-0-api / api.insinkerator.eu) for api-contracts.feature.
- `hosts.json` also has `dev` (`localhost:3001`).
- Admin site is a separate project: `INSINKERATOR_EU_ADMIN` (staging + prod).

## Test accounts and data
- User types (`users.json`): `logged in`, `guest`.
- Credentials: `INSINKERATOR_EU_LOGGED_IN_EMAIL` / `INSINKERATOR_EU_LOGGED_IN_PASSWORD` (`PROJECT=insinkerator_eu`). Restored 2026-10-22 after the `.env` wipe; login needs "Accept cookies" dismissed first.
- The logged-in account (`accountTestUser_1` in the source suite) is SHARED by every logged-in scenario: change-password sets the password to itself on purpose.
- Promo code `PROMO10` -> promotion "Automation QA Test Promo", success message "Promotion PROMO10 is now applied". Set up on staging for automation (2026-09-05); do not delete.
- Payment: the `default` CyberSource test card works here (unlike UK, which needs `mastercard`).
- Markets: ecommerce is per country AND per environment. Staging: Portugal and France ecommerce, Poland non-ecommerce. PRODUCTION: Portugal and Poland are both NON-ecommerce, France is ecommerce (confirmed live 2026-11-30). Non-ecommerce markets have no prices, Add to basket, basket or customer account area: login lands on `/`, `/account*` and `/basket` redirect home, header basket icon hidden. So every feature that runs on prod and needs ecommerce selects France (basket, accessories PLP, PDP content, configurator, mid-session switch, my-account); prod-excluded journeys (purchases, promo) keep Portugal. Poland was briefly switched to full ecommerce on 2026-09-05 by the business, then reverted.
- Known-simple purchase product: sink flange (`/products/sink-flange-oil-rubbed-bronze`). PDP content + configurator product: `/products/evolution-plus-750-ec` (since 2026-11-30; has every PDP block and 26 priced options on staging and prod). `standard-460` is a 404 on production although it's still in prod's products sitemap; it remains in logged-in-purchase-journey.feature's comments only.
- Warranty finder registers a fresh product each run (no fixture to protect). Product registration covers the EU domain only (UK form out of scope, INSE-764).

## Known site defects (expected red)
- Accessories PLP "Price NaN €": filtered to "Air Switch" + sorted price low-to-high + after Load More, every price renders "Price NaN €" (3/3 repros, confirmed 2026-09-05). The sort step fails with a "prices were: [...]" diagnostic on purpose.
- Configurator price mismatch: PDP-advertised delta for an extra differed from the basket by about €4.90 (2026-09-05) and €5.75 (2026-11-30). The 2026-11-30 one was NOT a site bug: a leftover active test promotion (see Quirks) was discounting the basket; after deleting it the basket matched exactly. The 2026-09-05 case may have been the same; treat it as unconfirmed.
- Poland non-ecommerce PDP, STAGING ONLY: "Where to buy" button is DISABLED on every attempt, modal unreachable. On production it works (opens "Distributors in Poland", 2026-11-30). Since 2026-11-30 the scenario asserts the correct behaviour, so it is expected red on staging only.
- Client-side click from the Shop PLP to `standard-460` leaves the PLP grid rendered although the URL changed (SPA rendering bug, confirmed 2026-08-15). Tests navigate to the sink flange instead.
- Accessories PLP: Load More stops updating the count while the Filter & Sort drawer is open (confirmed 2026-08-15). Close the drawer via its own Close button first.
- Sitemap "locations" has one stale entry that returns HTTP 200 with a client-rendered "404 - We couldn't find the page" (verified 2026-08-15); asserted via rendered content, not status.
- Promo form applies ANY code with no validation, no error, no request (as of 2026-09-05). No invalid-code scenario until real validation exists.

- Release 1-2-0 only (2026-12-03): every reCAPTCHA-protected form fails with "Invalid reCAPTCHA" (newsletter, Forgotten password, de product registration, warranty finder registration). The release uses staging's reCAPTCHA site key and its domain isn't on that key's allowed list: the badge reads "ERROR for site owner: Invalid domain for site key" (staging: "protected by reCAPTCHA"). Environment config, needs a dev to add the domain; not the PHP upgrade.

## Quirks and gotchas
- Leftover admin test promotions break storefront baskets: a failed run of the shared admin "Creating a new Promotion, then deleting it" scenario (EU admin staging, 2026-11-29 21:17) left an active, code-less promotion "Velstar Test Content <timestamp>". It applied to every basket, replaced the PROMO10 success message and skewed configurator basket totals. Deleted 2026-11-30. If PROMO10 or basket totals fail oddly, check staging admin Promotions for "Velstar Test Content" rows first.
- Prices of 1000+ render with a space thousands separator ("1 014,45 €"); the shared `parsePrice` (price-helper.ts) handles it since 2026-11-30.
- Quiq chat widget is implemented and maintained by the client, not us: out of scope. Don't test it or report its failures (e.g. the `Quiq is not defined` page error on every template), and ignore its console errors in any console-error check.
- Every fresh page load shows a mandatory "Choose your country" modal: dismiss with "Accept cookies" then "Select Portugal" (or Poland) if present. Mid-session switching via the utility bar is covered separately.
- Country-selector buttons intermittently vanish or become unclickable under heavy run volume (suspected rate limiting, unconfirmed, 2026-09-05). Usually passes on the 2nd or 3rd attempt.
- WAF: staging intermittently serves "Your request has been blocked for security reasons", e.g. on direct navigation to `/login` (my-account.feature). The AfterStep hook reports it as "BLOCKED BY SITE FIREWALL". Worse under heavy volume. Allowlisting the runner needs the account manager.
- Cookie banner (OneTrust) reappears mid-session and swallows `force: true` clicks and checks (Secure Checkout never leaving `/basket`; "same as delivery" Radix checkbox not toggling 6 times in a row). Use the non-forced `..., dismissing the "X" if it interferes` click and check steps; the check variant was added for this site.
- The reappearing banner covers the login form's Sign In button and Forgotten password link (below the fold at 1280x720), so plain `I click on the "Sign In" button` hits the banner and login silently stays on `/login` (6 reds, 2026-11-29). Every Sign In / Forgotten password click now uses the `click precisely ..., dismissing the "Accept cookies" if it interferes` variant.
- The first click after a page load (Menu, Add to Basket, quantity "+") was intermittently lost before the page became interactive (2026-11-29). `SETTLE_AFTER_NAVIGATION=true` in `env/INSINKERATOR_EU_STAGING.env` makes every `I am on the "X" page` wait for network idle (8s cap) + 1s. Adds a few seconds per navigation.
- RETRIED triage (2026-11-29 staging run, 44/44, 4 retried): 3 were our "if present" click step re-clicking "Select Portugal" after the country switch's page reload outlasted its 4s hidden-check (the click had worked); fixed 2026-11-30 in click.ts (only re-clicks while still visible). The 4th: guest purchase "Use this address" stayed disabled after picking a "Rua Augusta" suggestion, first attempt only; no screenshot survived, cause unconfirmed. Watch it: if it repeats, look at the failure screenshot before changing the address step (it never re-searches once the list has closed).
- Timeouts: `SCRIPT_TIMEOUT=20000` is low. Steps with their own polling ("if present", address autocomplete, dismiss-check) carry explicit 45000-60000ms overrides; budget for one extra loop iteration.
- Promo UI changed 2026-08-15: `add-promotion-form__button` only opens the field; a separate "Apply" button submits.
- Algolia PLP: changing sort legitimately resets Load More pagination (e.g. 22 -> 11); the step waits for the count to settle.
- Basket extras: the "Additional Services" upsell reuses the extras testids; selectors count only ticked rows (`aria-checked="true"`), fixed 2026-10-12 for UK and EU.
- Accessories: `/our-accessories` is a landing page; its "Shop" CTA reaches `/category/accessories`. The header "Shop" link goes to `/category/shop`. "Our Accessories" expands to a tier-2 "View All" in the nav drawer.
- Search drawer close needs a real mousedown-pause-mouseup gesture.
- Comparatively stable site when not WAF-blocked (contrast HIB).

## Coverage and gaps
- 19 feature files: health check, logging in, my account, basket (incl. PROMO10), guest + logged-in purchase, accessories PLP, shop PLP (mobile filters), PDP content, configurator, mid-session country switch, Poland non-ecommerce journey, product registration, warranty finder, search drawer (+ direct /search?q= load and reload), sitemap redirects, footer newsletter, navigation (no full reload), global layout (console errors).
- Benchmarx BEN-379 (Next 15 / React 19) regressions mapped here 2026-11-26: BEN-389 search-drawer.feature, BEN-390 global-layout.feature, BEN-392 warranty-finder.feature (not-found lookup = server action), BEN-393 + BEN-400 + BEN-401 accessories-plp.feature (load more, 3 sort options, 11 per batch), BEN-394 navigation.feature, BEN-395 footer-newsletter-signup.feature, BEN-402 shop-plp.feature. BEN-391 N/A (no store finder). All 11 scenarios passed first time on staging 2026-11-26.
- Console baseline on staging (ignored in global-layout.feature): CSP "[Report Only]" violations, "Failed to load resource" (missing flag SVGs, a tracking script SSL error), reCAPTCHA "requestStorageAccess". Anything else is new.
- Production-unsafe tags (added 2026-11-30 with the prod env): both purchase journeys `@places-real-order`; de registration submit and the warranty lookup (registers a product first) `@completes-registration`; newsletter submit `@submits-real-form`; Orders page `@requires-order-history`; PROMO10 promo `@not-on-production` (staging-only promotion). Tag any new write scenario the same way.
- IE-463 (PHP upgrade, 2026-12-03): api-contracts.feature (entrypoint, public/401 endpoints, 404 format, shopper login + own user record, 11 scheduled tasks registered, 17 settings sections load), platform-upgrade-health.feature (direct 200s, no failed fetch/XHR as guest incl. add to basket, and logged in), sitemaps-xml.feature. 57/57 on staging, release and prod. A shopper token gets 403 on the /addresses, /orders, /baskets collections on this tenant (admin-only, all envs), hence the /me + /users/{id} check. The "admin" user type (generic `ADMIN_*`) is only used for the API task/settings reads.
- Release 1-2-0 full regression 2026-12-03: 97/102. Reds: the 4 reCAPTCHA forms (see Known site defects) and Poland Where to buy (same as staging). Billing address passed on retry.
- Not covered for IE-463: Algolia sync (shared index, see Environments), the release's own sitemap generation (serves staging's files), payment webhooks/imports.

## Tips for extending
- Every Background needs the cookie + country dismissal. Pick France for anything needing ecommerce that runs on prod; Poland for non-ecommerce gating.
- Use dismiss-aware, non-forced clicks anywhere in basket/checkout.
- Keep failing loudly on real site bugs (NaN prices) rather than tolerating them.
- Fixes here usually apply to UK too (shared testids); check `config/INSINKERATOR_config/NOTES.md`.
- The 2026-09-05 fixes were also written up for porting to a sibling plain-Playwright repo (memory note `project_insinkerator_eu_2026-09-05_fixes`).
- 2026-11-22 duplicate trim: removed product-registration.feature en-gb successful submit; warranty-finder.feature submits the same /en-gb form with the same success check before its lookup.

_Last reviewed: 2026-12-03. Sources: memory notes + feature file comments._
