# JIGSAW24_MEDIA automation notes

Jigsaw24 Media storefront (the media and post-production systems integration site): a Peracto Next.js content site with Algolia content search, an enquiry form and a newsletter form, no basket, account or checkout. Runs `src/features/JIGSAW24_MEDIA_features/` (8 features, built 2026-12-08 from a live inspection of staging, same file names as Jigsaw24 Services). Sister site: `config/JIGSAW24_SERVICES_config/NOTES.md` (same front end and testids). Admin: `config/JIGSAW24_MEDIA_ADMIN_config/NOTES.md`.

## Environments
- `env/JIGSAW24_MEDIA_STAGING.env` -> https://staging.jigsaw24media.pub. Free rein, but see "Forms" below.
- No release or production env. Live is media.jigsaw24.com (most homepage CMS links point there).
- `PARALLEL=1`, `RETRY=1`, `SCRIPT_TIMEOUT=25000`, `BLOCK_REQUEST_HOSTS=cookiebot.com pardot.com`.

## Test accounts and data
- Guest only. Fixtures: resource `/resource/customer-story-gorilla`, search term "apple" (returns the Apple partner page).

## Known site defects (expected red)
- Not tested (SEO checks removed 2026-12-08 at the user's request): the homepage meta description is empty, and resource listings (`/resources/articles`, customer-stories, events, videos, whitepapers) render it as the literal text "null" (server HTML has `<meta name="description"/>` with no content). `status-codes.feature`. The generic "non-empty" head-tag step treats "null"/"undefined" as empty since 2026-12-08. Live (media.jigsaw24.com) has the same two defects (checked 2026-12-08), so this is a production SEO issue, not staging drift; fixing it means setting the descriptions in the CMS, a client content decision. Expected red until then.
- FIXED 2026-12-08 (aligned with live): the footer linked to staging test pages "SE4May2023" (`/se4may2023`) and "SE test" (`/resources/se-test-4may`, 404). Deleted footer menu items 342 and 343 in the staging admin (Configuration > Navigation > Footer); the test page (content 275) and the article category themselves were left alone. Re-adding them only needs a Content item and an Article Category item under the footer menu. Remaining footer differences from live, not tested: live has "Tax strategy" and "Why Jigsaw24 Media", and labels "Terms & Conditions" where staging has "Terms and Conditions".
- Not asserted (raise with the client team): `/about/social-responsibilities` has relative links without a leading slash (`article/...`) that 404; the 404 page is a video and "glitch" GIF with no text, heading or `<title>`; the contact form shows leftover test fields ("Checkbox", "Option 1" to "option 4"); the enquiry form on customer stories (e.g. Gorilla) has no Email field and nothing required; the menu drawer has "Greg's Testing page" (to 9xb.com).

## Third-party noise
- Pardot (`pi.pardot.com/analytics`) answers the staging host with "This content isn't available. Contact the owner of this site for help." instead of JavaScript, so every page logs `Unexpected identifier 'content'` (confirmed via the Chrome debugger 2026-12-08, intermittent outside the suite). Blocked via `BLOCK_REQUEST_HOSTS`. Pardot tracking therefore doesn't work on staging; check it on live if it matters.

## Forms
- Forms are submitted for real on staging since 2026-12-08 (user's request): contact form (`/contact`, form "Contact us") and the footer newsletter (form 10 "Newsletter Signup", stays on the page with "Thank you, your email address has been submitted."). Scenarios are tagged @submits-real-form and use Velstar Test / qa-...@velstar-test.co.uk data, findable in Peracto Admin > Content > Forms > Form Submissions. Success = POST /form-submissions 201 (contact: /thank-you, "Thanks!"; `thank-you` is in pages.json). Each regression run adds one submission per scenario.
- Two newsletter forms render (mobile + desktop copies): mappings use `>> visible=true`.

## Quirks and gotchas
- Staging slugs carry CMS suffixes: navigation bar uses `/insights-2`, `/portfolio-3`, `/partners-2`, `/why-jigsaw24-media-3`; the menu drawer uses `/insights`, `/Partners`, `/why-jigsaw24-media`, `/events` (308 to `/resources/events`). All resolve; pages.json regexes accept both.
- Menu drawer: tier one is mostly links; only Portfolio drills down, into `nav-tier-three` (not -two like Services).
- Search index `staging_j24_media_content` is sparse. Unconfirmed: "remote" once showed suggestions but no results-page hits (2026-12-08); an earlier "avid" probe was a race with default suggestions, not a defect.
- Many content pages have no visible h1 (headings are split h2s); pick pages with an h1 for "page heading" checks.

## Scope
- No SEO checks (head tags, JSON-LD, noindex, robots.txt): removed 2026-12-08 at the user's request. `status-codes.feature` keeps the 200/404 checks.

## Runs
- 2026-12-08 first full run: 45/61 (13 were the Pardot console error, now blocked; 1 our content-page pick, fixed).
- 2026-12-08 baseline: 58/61, no retried passes. Reds: footer SE test link (fixed same day, global-layout 18/18), homepage empty and listings "null" meta descriptions (also on live).
- 2026-12-08 19:49: 59/61 (only the two meta-description reds, which live shares), but 4 retried passes (content-pages portfolio hub and customer story, navigation breadcrumb and client-side nav). All were staging slowness around the 19:50 deploy (25s+ page loads, a 15s link timeout, client-side navigation falling back to a full load or stalling); the Services run at the same time was affected too. Sampled straight afterwards: pages and RSC fetches 1.5-4s, no stalls, no mixed builds. Not a test or data issue; don't chase it unless retries keep appearing in normal runs, then hand it to the devs as a server-side issue.

_Last reviewed: 2026-12-08._
