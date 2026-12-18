# JIGSAW24_SERVICES automation notes

Jigsaw24 Services storefront (the Jigsaw24 corporate IT services site): a Peracto Next.js content site with Algolia content search, enquiry forms and no basket, account or checkout. Runs `src/features/JIGSAW24_SERVICES_features/` (8 features, built 2026-12-08 from a live inspection of staging). Sister site: `config/JIGSAW24_MEDIA_config/NOTES.md` (same front end and testids, different content). Admin is a separate project: `config/JIGSAW24_SERVICES_ADMIN_config/NOTES.md`.

## Environments
- `env/JIGSAW24_SERVICES_STAGING.env` -> https://staging.jigsaw24services.pub. Free rein, but see "Forms" below.
- No release or production env. Live is www.jigsaw24.com (CMS links on staging point there); if a production env is added, all CLAUDE.md production rules apply.
- `PARALLEL=1`, `RETRY=1`, `SCRIPT_TIMEOUT=25000`, `BLOCK_REQUEST_HOSTS=cookiebot.com` (hides the Cookiebot banner; its blocked requests log "Failed to load resource", which the console checks ignore).

## Test accounts and data
- Guest only (`users.json` defines `guest`). No login on this site.
- Fixtures: resource `/resource/providing-ipads-to-care-homes-with-nhsx`, search term "apple" (finds the article "Compatibility: the key to great user experience"). If either disappears, re-pick from `/sitemaps/articles.xml` / a term that returns a hit.

## Known site defects (expected red)
- FIXED 2026-12-08 (redirect added, see below): header and menu "GET IN TOUCH" link to `/contact`, a 404 on staging. Live answers it with a 308 to `/about/contact-us`: staging is missing the redirect. `global-layout.feature` "Get in Touch".
- 2026-12-08: added both missing redirects in the staging admin (Configuration > Redirects, exact match, active, code 301, which the storefront serves as 308 like live): id 5 `/contact` -> `/about/contact-us`, id 6 `/solutions/apple-in-enterprise` -> `/solutions/apple-for-business`. The storefront still 404'd both after 30 minutes, while menu edits show instantly, so it appears to load redirects only at build/deploy time; the two reds clear after the next staging storefront deploy. Confirmed by 19:50 the same day: both now 308 to the right pages, and the full run was 66/66.
- FIXED 2026-12-08 (redirect added, see below): homepage hero links to `/solutions/apple-in-enterprise`, a 404 on staging; live 308s to `/solutions/apple-for-business`. `homepage.feature`.
- Not asserted: robots.txt lists `/sitemaps/products.xml` and `product_images.xml`, both 403 (no products here); `categories.xml`/`locations.xml` are empty. The 404 page and `/search` have an empty `<title>`.

## Forms
- Forms are submitted for real on staging since 2026-12-08 (user's request): contact form (`/about/contact-us`, form "Footer: Contact us") and the newsletter preference centre (staging's own `/about/preferences`, form "Contact us: Newsletter preferences"; the footer Subscribe link goes to the LIVE page, which is never used). The contact form's "I'd like to get in touch with..." dropdown lists real departments (the test picks "Marketing team"), so a submission may notify that team. Scenarios are tagged @submits-real-form and use Velstar Test / qa-...@velstar-test.co.uk data, findable in Peracto Admin > Content > Forms > Form Submissions. Success = POST /form-submissions 201 (contact: /thank-you, "Thanks!"; `thank-you` is in pages.json). Each regression run adds one submission per scenario.
- The footer newsletter "Subscribe" is a link to www.jigsaw24.com/about/preferences, not a form.

## Quirks and gotchas
- Menu drawer: a Headless UI dialog. Tier one `nav-tier-one`, sub-panels `nav-tier-two`; the sub-panel overlays tier one, so go back before clicking another tier. Desktop opens from the navigation bar's "Menu" (`a[aria-label=Menu]`), mobile from `brand-bar__menu-items__item`.
- Search: suggestions are `search__hits` under the header; results page is `[data-testid=search-page]` with no per-result testids (h3 titles). The staging Algolia index (`staging_j24_services_content`) is sparse: "security" finds nothing despite the Cyber security page.
- Many CMS links are absolute to the live www.jigsaw24.com; link checks only request first-party relative links.
- Contact page has no h1 (its heading is an h3).

## Scope
- No SEO checks (head tags, JSON-LD, noindex, robots.txt): removed 2026-12-08 at the user's request. `status-codes.feature` keeps the 200/404 checks.

## Runs
- 2026-12-08 first full run: 63/66, no retried passes. Reds: the two redirect gaps above, plus a 404-page page-ID gap in our config (fixed the same day: `not-found` in pages.json).
- 2026-12-08 baseline: 64/66, no retried passes. Only the two redirect gaps are red.
- 2026-12-08 19:50, after the redirects took effect: 66/66. One retried pass: "solutions hub page renders fully" timed out (25s) on the initial page load, then passed. /solutions answered in ~1.7s straight afterwards, so it looks like a one-off slow response (possibly a cold start after the deploy). Watch for a repeat before raising timeouts.

_Last reviewed: 2026-12-08._
