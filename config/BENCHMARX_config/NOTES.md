# BENCHMARX automation notes

Benchmarx Kitchens & Joinery storefront (Travis Perkins brand, Peracto on Next.js, Algolia search, Acuity-backed consultation booking, no basket or checkout). Runs `src/features/BENCHMARX_features/` (7 features, 24 scenarios, built 2026-10-24 from the QA smoke export `BEN-2026-10-24.json`). Admin is a separate project: see `config/BENCHMARX_ADMIN_config/NOTES.md`.

## Environments
- `env/BENCHMARX_STAGING.env` -> https://staging.benchmarx.pub. Free rein, BUT see "Consultation booking" below: the booking form talks to real branch calendars.
- `env/BENCHMARX_RELEASE.env` -> https://3-6-0.benchmarx.pub since 2026-11-23 (was https://next-15.benchmarx.pub, added 2026-11-11 for BEN-379, the Next.js 15.5.28 / React 19 / Node 24 upgrade; the next-15 sections below refer to that host). Treated as staging. Expected behaviour is always "same as staging": run both and compare.
- `env/BENCHMARX_PROD.env` -> https://www.benchmarxkitchens.co.uk (added 2026-12-10, `PROJECT=benchmarx_prod`). Production: all CLAUDE.md rules apply. `@submits-real-form` (forms.feature submissions) is filtered out, and booking stops before CONFIRM BOOKING as everywhere. Guest-only, no credentials needed.
- `PARALLEL=1`, `RETRY=1`, `SCRIPT_TIMEOUT=25000`. `BLOCK_REQUEST_HOSTS=getsitecontrol.com getsitectrl.com cookieyes.com` on staging and release (2026-12-03, see the 2026-12-02 run below).

## Test accounts and data
- Every scenario runs as a guest. `users.json` only defines `guest`; trade sign-in exists (`/trade-customers/Sign-in-or-register`) but isn't covered.
- Fixed fixtures: PDP `/kitchens/nordica-blue-true-handleless` (3 gallery images), search term "Soho Gloss White" (exactly 1 result), branch "Leeds" (LS11 0EY). If one disappears, re-pick from `/sitemaps/products.xml`.
- Booking contact details use "Velstar" / "Test", a unique email and a unique mobile number.

## Consultation booking (DO NOT CONFIRM)
- `/book-a-consultation` is 4 steps: branch (nearest 3 to a typed town), type (Online / In-branch), date + time, then "One last thing..." with contact details and CONFIRM BOOKING.
- Staging availability comes from `/api/acuity/availabilityDates|availabilityTimes` with REAL branch calendar ids. Confirming would book a real designer slot and email the branch, so `book-a-consultation.feature` stops with CONFIRM BOOKING visible and enabled. Get a test calendar or test branch before automating the confirm step or Qase BEN-122/123/124 (email, cancel, reschedule), which all start from a real booking.
- BEN-120 (branches that show the "Book a free design appointment" form instead of Acuity) isn't automated: which branches do this isn't exposed in any response we could find. Needs a branch name from QA.

## Known site defects (expected red)
- SKU search: NOT A DEFECT, scenario removed 2026-12-03 (user decision). The search box placeholder reads "Search by style, colour, or range", so SKU search is not in scope for this site. Older run notes below that count a "SKU search miss" predate this.
- Header search shows default suggestions before Algolia answers for the typed term: wait for a matching suggestion before reading it.
- Ashford (the QA case's own example) has no bookable dates: Acuity returns `invalid_calendar` ("calendar 4707161 does not belong to appointment type 23814535"). Not asserted; the scenario uses Leeds instead (2026-10-24).
- Branch finder: searching before the Google Maps script loads (within about 1s of landing) crashes the page into a "500 Application Error" (`window.google.maps.Geocoder is not a constructor`). The scenario settles first, so it isn't red; worth raising (2026-10-24).
- Not asserted: the customer kitchens modal ignores Escape (X and backdrop click work). The QA case describes three consultation types; staging offers two.

## Quirks and gotchas
- Hydration: clicks on the PLP filter button, pagination, PDP thumbnails and the booking form do nothing if made straight after landing. Use "I wait for the page to settle" first.
- The PDP renders a desktop and a mobile copy of everything: mappings use `>> visible=true`.
- The PLP filter tick can land mid drawer animation: use "I check ..., retrying until it is checked".
- PDP thumbnail highlight does NOT move when a thumbnail is clicked; the main image's `alt` does, so that's what's asserted.
- The customer kitchens modal has no role/testid: mappings anchor on its "Browse by style" heading. "Click outside" uses the generic `I click outside the "X"` step (added 2026-10-24).
- Booking testids: the branch options carry `radio-select_option-[object Object]` (site bug, harmless); "Show branches" is title case in the DOM, upper case only via CSS.
- No sitemap index file: `/sitemaps/sitemap.xml` returns `{"error":"Not Found"}` on staging and production. Production's robots.txt lists `/sitemaps/<type>.xml` (products, categories, content, articles, locations, plus image/article-category ones); `sitemap.feature` samples those via the generic XML sitemap step. Staging robots.txt is `Disallow: /`.

## Coverage and gaps
- Covered (Qase): BEN-98 PDP, BEN-101/103/104 PLP, BEN-105 search, BEN-109 branch finder, BEN-116 sitemaps, BEN-117/118/119 customer kitchens, BEN-121 booking up to confirm.
- Admin cases BEN-110 to BEN-115 are covered by the shared admin suite (see the admin notes), except the "verify on the storefront" halves, which need a cross-site step.
- Not covered: BEN-120, BEN-122/123/124 (see above).

## BEN-379 Next.js 15 regression suite (added 2026-11-11)
- Test plan IDs are referenced in each scenario's comment (GL, NAV, HP, PLP, PDP, ACC, SRCH, BR, BK, FRM, CNT, SEO, RES). Run the same suite on `BENCHMARX_STAGING` and `BENCHMARX_RELEASE`; a scenario green on staging and red on the release env is a regression.
- New features: `global-layout`, `navigation`, `homepage`, `accessories-and-joinery`, `branch-pages`, `forms`, `content-pages`, `seo-and-status-codes`, `responsive-layout`; additions at the bottom of `shop-plp`, `pdp-content-and-navigation`, `search`, `branch-finder`, `book-a-consultation`.
- New generic steps in `src/step-definitions/base-steps/assertions/verify-page-state.ts`: path status code (no redirects followed, catches soft 404s), response body contains, page title, head tag non-empty / canonical matches current path, JSON-LD parses, browser Back, full-reload detection (client-side routing), page scroll lock, alphabetical sort order, no horizontal scroll.
- `pages.json` ends with a catch-all `content` page (`^/.+$`) so `common.json` keys resolve on any CMS page. Keep it LAST: page IDs match in file order.
- Cross-browser (XB-01): `UI_AUTOMATION_BROWSER=webkit` (or `firefox`) runs the same suite.
- Still manual (not automatable here or needs sign-off first): GL-03 cookie banner (none on staging), GL-06/GL-07 visual checks, PDP-03 Read more (not found on the fixture PDP), PDP-04 lightbox, BK-02 geolocation (permissions are denied by the framework), BK-06 real booking (real Acuity calendars), FRM-05 offline, TRK-*, CCH-*, PERF-*, A11Y-01, ENV-01.

## next-15 regressions found 2026-11-11 (staging 209/212, next-15 152/212)
Each is green on staging and red on next-15; re-verified by hand where noted.
- R1 search ignores ?q= ("All Products (141)"): 12 search scenarios.
- R2 branch pages fall over to the Peracto 500 page after load: 12 scenarios. Console shows `TypeError: s.findDOMNode is not a function` (removed in React 19, likely a map/transition library) as well as the server action error. Also makes the mobile branch page 410px wide.
- R3 branch finder never renders (spinner): 8 scenarios plus the mobile layout one.
- B1 booking step 1 lists no branches (Maps key RefererNotAllowedMapError): 4 scenarios.
- R4 customer kitchens modal: "Failed to load kitchen details", no Get this look cards.
- R5 blog `?page=2` ignored, page 1 shown again (verified by hand).
- R6 header links do a full document reload instead of client-side navigation (verified by hand: staging soft-navigates once hydrated, next-15 never does).
- R7 soft 404: `/kitchens/does-not-exist` returns 200 (staging 404). Also hides the stale-Algolia PLP links below, which is why PLP-01 is green on next-15.
- R8 every template logs "An unexpected response was received from the server." (a failing server action site-wide): all 15 console-baseline scenarios and 4 search-input ones.
- R9 newsletter sign-up: the server action fires with the email but the form never shows "Thanks for subscribing" (staging does). Confirmed 2026-11-12, 3 runs out of 3.

## Known staging defects found 2026-11-11 (pre-existing, not BEN-379)
- Algolia lists kitchens whose PDPs 404 (`/kitchens/eton-gloss-cream-true-handleless`, `/kitchens/eton-matt-white-true-handleless`): PLP-01 link check is red on both envs until the index is rebuilt.
- `/privacy-notice` (footer) is a 404 on staging and live; excluded from the footer link mapping.
- PDP console error `Cannot read properties of undefined (reading 'pointtype')`; ignored in the console baseline.
- Booking step 4 accepts a phone number of "123".
- Older articles hardcode absolute live links that 404 on live (e.g. `/article/blog/introducing-our-new-benchmarx-design`). Only relative links are checked.
- Trustpilot answers automated requests with 403; only first-party USP links are requested.
- Staging pages sometimes sit on a loading spinner for 10s+ under parallel load; content scenarios wait up to 30s for the content block.
- Header search: pressing Enter before Algolia answers for the typed term submits an empty query. Wait for a suggestion containing the term first.

_Last reviewed: 2026-11-11._

## Real form submissions (2026-11-12)
- Agreed with the user: contact, trade FAQ and contract kitchen enquiries and newsletter sign-ups from staging and next-15 land in the TEST Peracto admin (`staging-api.benchmarx.pub/form-submissions`), not with real branches. `forms.feature` submits them, tagged `@submits-real-form` (never runs on production).
- Test data is always explicit: name "Velstar Test", `qa-<timestamp>@velstar-test.co.uk`, phone 01234567890, postcode LS1 1AA, message "Velstar Test - automated QA submission (BEN-379), please ignore."
- Success: enquiry forms redirect to `/contact-us/thank-you` (contact and trade FAQ) or `/contract-kitchen-solutions/thank-you` with "Thank you for your enquiry"; the newsletter replaces the form with "Thanks for subscribing".
- Wait for the page to settle before submitting the newsletter: before hydration it submits natively as `/?email=...&customerType=homeowner` and nothing is saved.
- Bookings are still not confirmed: Acuity calendars are real.

## next-15 redeploy, run of 2026-11-18 (169/216)
- Fixed since 2026-11-12: R1 search, R2 branch pages render (React 19 crash gone), R3 branch finder renders, R4 customer kitchens, R5 blog page 2, R6 client-side navigation, R8 server action error, R9 newsletter.
- Still open: R7 soft 404 on /kitchens/does-not-exist. B1 Maps key (RefererNotAllowedMapError) now also breaks the branch page map, the branch finder search (the places input loses its #react-google-places-autocomplete-input id) and booking's location search.
- New on next-15: R10 the PLP sort has lost "Name A-Z" and "Name Z-A" (staging has 5 options, next-15 has 3). R11 the PLP shows 16 cards per page (staging 15): possibly deliberate, confirm with dev. C1 CookieYes logs "Looks like your website URL has changed" on every page (the CookieYes site is registered for staging's URL only; config, like B1); this is now the only console-baseline failure.
- "Clear all filters" failed once with the button detached mid-click: re-render race, not counted as a bug.
- CookieYes is now on staging too, so GL-03 (cookie banner) could be automated.

## next-15 run of 2026-11-19 (175/216)
- Fixed since 2026-11-18: R10 (name sort options back), R11 (15 cards per page again).
- Still open: B1 Maps key (branch page maps, branch finder map and search, booking location: 16 scenarios), C1 CookieYes registered URL warning (20 console scenarios), R7 soft 404 (2).
- NEW R12, confirmed by hand 2026-11-19: closing the PLP filter drawer drops the applied filter. Staging keeps 62 results, the chip and "Clear all"; next-15 goes back to 137 with no chip within 1s. The "Clear all filters" scenario fails on it; "Removing a filter chip" passes on next-15 only because the count is already back to unfiltered (a false pass while R12 is open). The 2026-11-18 "Clear all" failure was this too, not a re-render race.

## next-15 run of 2026-11-22 (176/216)
- Same open defects as 2026-11-19: B1 Maps key (RefererNotAllowedMapError: branch page maps, branch finder map and search, booking location, 17 scenarios), C1 CookieYes registered URL (20 console scenarios: 15 templates + 5 search edge cases), R7 soft 404 (2), plus the long-standing SKU search miss (1).
- R12 FIXED, verified live 2026-11-22: closing the drawer keeps the filter (62 results and chip held for 3s, 5 of 5 tries on next-15, same as staging). The "Clear all filters" first-attempt failure was a test race: while the drawer closes, two "Clear all" buttons are briefly visible and the click hit the one being removed (count stayed 62). shop-plp.feature now waits for the drawer to close and the page to settle first; passes first attempt on next-15 and staging.
- No new failures.
- 2026-11-22 redundancy cut, at the user's request (keep only scenarios testing genuinely different parts): 216 -> 161 scenarios. Same template checked repeatedly was reduced to one: branch pages 10 -> 1 (Leeds), content pages 14 -> 2 (ideas and inspiration, why choose us), trade landing/sign-in 2 -> 1, articles 5 + 3 link checks -> 1 merged, accessories landing 2 -> 1, subcategories 7 -> 2, detail pages 3 -> 1, homepage Browse buttons 4 -> 1 (Shaker, now also does PLP-07's range landing checks; shop-plp PLP-07 six-range outline removed), PDP per range 4 -> 1, BR-06 "Find a branch from 3 pages" removed (GL-01 and NAV-06 cover it), seo 404 rows for unknown page/kitchen/branch removed (own scenarios in content-pages, pdp, branch-pages), branch page console check removed (GL-05 branch row). Changed scenarios verified on staging 11/11. Kept on purpose: per-template console/SEO/responsive rows, search edge cases, sitemaps, form submissions, sort options. Expected next-15 counts now: B1 8, R7 1.

## next-15 run of 2026-11-23 (131/161, first full run after the redundancy cut)
- All 30 failures are known, no new ones and no retried passes: B1 Maps key (8: booking location 4, branch finder 3, branch page map marker 1), C1 CookieYes registered URL (20: 15 templates + 5 search edge cases; branch finder and branch templates also log the Maps error), R7 soft 404 (1), SKU search miss (1).

## 3-6-0 first smoke run, 2026-11-23 (smoke 31/56; staging same day 49/56)
- Release env repointed from next-15 to https://3-6-0.benchmarx.pub. Both smoke runs went to scratch report folders, so `reports/BENCHMARX_RELEASE/` still holds the last next-15 run.
- Red on both (known, not 3-6-0 issues): SKU search miss (1), CookieYes registered-URL console warning (5 search edge cases; now on staging too), `/kitchens/eton-gloss-cream-true-handleless` and `/kitchens/eton-matt-white-true-handleless` 404 from the All kitchens listing (stale Algolia records, 1).
- 3-6-0 only, verified by hand against staging:
  - S1 search ignores ?q=: `/search?q=oak` shows "All Products (142)", staging "Showing results for oak (9)". 9 search scenarios. Same symptom as R1 on next-15.
  - S2 `/branches` stays on `loading-spinner` forever (staging renders the finder and the A to Z list): 5 branch finder scenarios, and the booking form's branch options never appear either (4 booking scenarios). Same symptom as R3 on next-15.
  - S3 customer kitchens modal shows "Failed to load kitchen details": no description and no "Get this look" cards (staging has both). 1 scenario, 3 of 3 runs.
- Probable, 2 of 3 runs: removing the PLP filter chip leaves the count filtered (62, not 137). Looks like R12 back again; confirm by hand before reporting it.
- Console on 3-6-0 also logs "Failed to fetch RSC payload ... Falling back to browser navigation" for header/footer links (link prefetch failing). Staging doesn't. Not asserted by any smoke scenario.

## 3-6-0 first full regression, 2026-11-25 (115/161, no retried passes)
- Known, not 3-6-0 issues (1 + 20): stale Algolia links from the All kitchens listing (1); CookieYes registered-URL console warning (20: 15 templates + 5 search edge cases; the branch template also logs the Maps RefererNotAllowedMapError).
- S1 search ignores ?q= (8 search scenarios, includes the long-standing SKU miss). S2 `/branches` never renders (branch finder 5, booking branch options 4, mobile branch finder 1). S3 customer kitchens modal (1). B1 Maps key: branch page map marker (1).
- NEW on 3-6-0, not in the 2026-11-23 smoke:
  - S4 blog `?page=2` ignored, page 1 shown again (2 scenarios). Verified by curl 2026-11-25: staging page 2 starts "What is the 26 feet rule?", 3-6-0 page 2 repeats page 1 ("Carpenters use Benchmarx to transform old barn"). Same symptom as R5 on next-15.
  - Header links do a full page reload instead of client-side navigation (1). Matches the "Failed to fetch RSC payload ... Falling back to browser navigation" console message seen in the smoke run. Same symptom as R6 on next-15. Not yet verified by hand.
  - Newsletter never shows "Thanks for subscribing" (1, one run). Same symptom as R9 on next-15. Not yet verified by hand.
  - Branch page `branch__enlarge-map` link missing entirely (1). It was present on next-15 despite B1, so not just the Maps key. Not yet verified by hand.
- The PLP filter chip / R12 suspicion from the smoke run did not reproduce: all shop-plp filter scenarios passed.

## Staging regression, 2026-12-02 (135/161, no retried passes)
- Known (22): CookieYes registered-URL console warning C1, now on staging too (20: 15 templates + 5 search edge cases), SKU search miss (1), stale Algolia kitchen links from All kitchens (1).
- Fixed test-side, verified live on staging (4):
  - The Leeds branch is now named "Leeds Elland Road": booking step headings updated (2). The branch URL is still `/branches/leeds`.
  - A GetSiteControl widget (`<getsitecontrol-widget>`) now loads on staging and covers the mobile menu button, so the hamburger click never reached it (1). `getsitecontrol.com getsitectrl.com` added to `BLOCK_REQUEST_HOSTS` on the staging and release envs, same as Andy Thornton.
  - The branch page was redesigned on staging: "Get directions" lost its `branch__get-directions` testid (3-6-0 still has it). The mapping now matches the link by its Google Maps directions href and text.
- Was open (1): `branch__enlarge-map` ("Enlarge map") gone from the branch page. RESOLVED 2026-12-03: intended, part of the BEN-358 branch page rebuild (see below).
- CookieYes (C1) RESOLVED test-side 2026-12-03, agreed with the user: the banner is ignored completely by blocking `cookieyes.com` on staging and release. Root cause, verified live: the CookieYes site is registered to www.benchmarxkitchens.co.uk only, so on staging.benchmarx.pub and 3-6-0.benchmarx.pub its script throws an uncaught page error ("Looks like your website URL has changed") on every page load; live is clean. The real fix belongs with dev (a separate CookieYes site for non-production, or load CookieYes on live only). The cookie banner itself (GL-03) is therefore not tested on staging or release.

## Staging regression, 2026-12-03 (158/161, no retried passes)
- First full run after the 2026-12-02 fixes and the CookieYes/GetSiteControl blocks. Only known reds remain: "Enlarge map" missing from the branch page (awaiting QA), SKU search miss, stale Algolia kitchen links (2 PDPs 404).

## BEN-358 branch page rebuild (2026-12-03)
- Every branch page was rebuilt to the SEO wireframe (BEN-358, Option A) and reached staging with release 3.5.0 (BEN-397). Client sign-off of the final version: 2026-11-27. "Enlarge map" no longer exists; the branch "Leeds" is now "Leeds Elland Road" (URL still `/branches/leeds`).
- `branch-pages.feature` rewritten against the live staging page: hero (subtitle "Your local Benchmarx branch", H1 "Kitchens & Joinery in Leeds", contact card), CTAs ("Book a free consultation" first, "Trade customer" second to /trade-customers, same wording on every booking link, Get directions and Send a message), the sections (At this branch, "<Branch> - What customers say about Benchmarx", Finding us with map and general information, What to Expect, Trade customers, nearby branches, Explore next, opening hours and disclaimer, co-location callout), a nearby branch link, booking hand-off (lands on step 2 with `branchName=Leeds+Elland+Road`), and the 404. Staging 6/6.
- what3words: removed from the hero card and the map block on the client's request; it stays in the "Contact this branch" sidebar, so the tests only assert it's absent from those two places.
- Not asserted: section order (no generic step; the ticket puts What to Expect between Finding us and Trade customers), the hero image (placeholder until the client uploads per branch), the Trustpilot widget content.
- 3-6-0 (release) has an EARLIER BEN-358 build without the 2026-11-25 client changes: no "Your local Benchmarx branch" subtitle, no Trade customer hero button, reviews heading "What our customers say", booking link `branchName=Leeds`. 4 of 6 branch scenarios red there (2026-12-03). Raise with dev: if 3.6.0 ships after 3.5.0 without the merge, the client's changes would regress.

## Staging regression, 2026-12-09 (155/162, no retried passes)
- Stale Algolia kitchen links and the SKU search scenario are gone from the reds (links now pass; SKU scenario removed 2026-12-03).
- Fixed test-side (6), verified live: the branch finder and booking step 1 no longer use react-google-places-autocomplete, so `#react-google-places-autocomplete-input` doesn't exist. They're plain inputs ("Search by postcode, town or city" / "Enter Location *") that search on Enter, and Maps loads fine (no RefererNotAllowedMapError). Mappings now match by placeholder. Rerun of branch-finder + book-a-consultation: 10/10, first attempt.
- R7 soft 404 now on staging too: `/kitchens/does-not-exist` returns 200 for the document (real browser and curl; the 404s in the console are follow-up POSTs). The branded page and noindex are correct.
- 404 status codes are OUT OF SCOPE (user decision 2026-12-09): every "should return status 404" assertion and the two 404 rows in SEO-05 were removed. The branded 404 page and noindex checks stay. Don't re-add status-code checks for missing pages.
- 3-6-0.benchmarx.pub returned a 500 for that URL on 2026-12-09; not investigated.

## Production first run (2026-12-10)
- 146/156 first run -> fixed to all green bar 2 real live defects (changed features rerun on live 43/43 and on staging 47/48, the 1 being PLP-01's known staging Algolia defect).
- REAL LIVE DEFECT: footer "Travis Perkins plc" link is `href="/https://www.travisperkinsplc.co.uk"` (relative, 404s). Staging's is a correct absolute link. global-layout footer links scenario is expected red on live until the CMS link is fixed.
- REAL LIVE DEFECT: `/sitemaps/products.xml` lists `/kitchens/nordica-blue-true-handleless-01-nordica-blue-th`, which 404s. sitemap.feature products row is expected red on live.
- Live differs from staging in content (fixed test-side, verified live): contact/trade/contract form email field is `/form-fields/15` on live vs `/14` on staging (mapping now `input[type='email']`); menu tiers read "Shop by range:" with a colon (regex selector); homepage hero copy differs (now presence-only) and live has no "Browse by type" buttons (Browse Shaker scenario `@not-on-production`); live's Nordica Blue True Handleless has no thumbnails (thumbnail scenario uses Nordica White True Handleless, 6 thumbnails on both).
- PLP pagination failed once in the full run but passed in a probe and in the rerun: treat as transient unless it repeats.
