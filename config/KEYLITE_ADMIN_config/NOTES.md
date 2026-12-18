# KEYLITE_ADMIN automation notes

Peracto Admin back office for Keylite Roof Windows. Runs the shared suite `src/features/CARBON_ADMIN_SHARED_features/` plus Keylite's own `src/features/KEYLITE_ADMIN_features/` (Size Finder). Storefront is a separate project (`config/KEYLITE_config/NOTES.md`).

Shared Peracto Admin quirks: see config/CARBON_ADMIN_config/NOTES.md

## Environments
- `env/KEYLITE_ADMIN_STAGING.env` -> `https://staging-peracto.keyliteroofwindows.pub/` (staging, CRUD OK).
- `env/KEYLITE_ADMIN_RELEASE.env` -> `https://2-1-0-peracto.keyliteroofwindows.pub/` (release, CRUD OK). Was temporarily rolled back to `2-0-0-peracto` from 2026-09-15 to 2026-09-27 at the user's request; back on 2-0-1 from 2026-09-27, moved to 2-1-0 on 2026-11-11 at the user's request. Ask the user before moving it to another branch.
- `env/KEYLITE_ADMIN_PROD.env` -> `https://peracto.keyliteroofwindows.com/` (production, added 2026-12-01). STRICTLY READ-ONLY: `@mutates-admin-data` is filtered out, and the admin write steps refuse to run on production. Credentials: `KEYLITE_ADMIN_PROD_ADMIN_EMAIL`/`_PASSWORD` (`PROJECT=keylite_admin_prod`). First full run 2026-12-01: 64/65 (3 retried). The Promotions red and 2 of the retries were the slow list API (~8.5s, rows at 11-14s) beating the first-item click's 8s window. The shared first-item-redirects.feature now waits up to 30s; rerun 23/23 with no retries. Prod admin is generally slow: the sidebar once took over 15s after login, and the Product Variant Options CSV export once took over 20s (both passed on retry). No `EXCLUDE_TAGS`.

## Test accounts and data
- User type (`users.json`): `admin`, reading `KEYLITE_ADMIN_ADMIN_EMAIL`/`_PASSWORD` (`PROJECT=keylite_admin`). Login re-verified 2026-10-22.
- Each release branch has its own seeded database: "Invalid credentials" (not a timeout) on a new branch usually means the account/password was not seeded there, not that the creds are broken generally (seen on 2-0-0, 2026-09-15).
- The admin account's own address book ran out of a safely freeable Delivery address (11 addresses, 2026-09-14), which is why the shared address-book scenarios now use a disposable new user.
- Fixtures used by the storefront suite, do not delete: Promotion id 39 (Engineer Discount, code `20SKI2025`), Form id 13 ("Contact Query"), the Size Finder record for serial `1100160000014`, and product id 113 "Velstar Test Algolia Fixture" (SKU VELSTAR-ALG-FIXTURE, renamed every run by the storefront's algolia-product-sync.feature, added 2026-12-17). Forms 2 (Free Swatch Request) and 25 (Roof Window Replacement Enquiry) now receive one Velstar Test submission per storefront staging regression run.

## Tenant differences
- Bespoke tab: Size Finder (`nav-products-size-finder`, under Products, `/size-finder`) holds real installed-window records (serial, window code, height, width). `size-finder.feature` only checks the tab opens its page (content not yet explored).
- Country option is labelled "United Kingdom Of Great Britain & Northern Ireland" (Ireland also present); other tenants say "United Kingdom". Handled by the unambiguous-prefix fallback in `form.ts` / `admin-address-book.ts`.
- Product variant form has tenant-only required fields: `navSku`, `navProductName` (client-side required) and `leadTimeGB`, `leadTimeIE` (API-required, no client validation; omitting them gives a bare 500). All four are mapped in this tenant's `product-variant-detail.json` and filled by "if present" steps.
- Only 7 attribute groups (2026-09-28), so a new row is visible unfiltered; the settle after Apply in the filtered deletes matters here.

## Known site defects (expected red)
- 2-0-1-peracto (new in 2-0-1, confirmed 2026-09-28): saving ANY existing attribute group or attribute set silently fails. `PUT /attribute-groups/1` and `PUT /attribute-sets/1` return 400 "The type of the "id" attribute must be "int", "string" given" (payload sends the IRI `"/attribute-sets/1"` as `id`). The Attribute Group/Set name scenarios in `editing-attributes-and-config.feature` stay red until fixed. Never raised with the developers, so never fixed on any Keylite branch. (reports/KEYLITE_ADMIN_RELEASE/report.json from 2026-10-20 is a --dry-run, every step skipped; it is not a pass.) Re-verified 2026-12-02 on STAGING (staging-api): same 400 on both PUTs, admin now shows an error toast. These are the only 2 reds in the 2026-12-02 14:08 staging regression (95/97, no retried passes). Same defect on Insinkerator admin staging. Production comparison (2026-12-02, read-only): admin front-end bundles are identical to staging apart from env URLs, and GET /attribute-sets/1 returns the same data (`id: 1`) on both, but the API differs (docs.jsonld ~2,500 diff lines, staging has newer API Platform output). So the 400 comes from the staging API's stricter id handling and probably does NOT exist on production yet; if so it ships with the next API deploy. Not confirmed on prod (admin prod is read-only). Jira (checked 2026-12-02): same root cause already raised and fixed on other projects as a code fix: MIPA-185, AT-188, AT-191, HIB-180 (all Done). Raised as KEYL-514 on 2026-12-02 (High, blocks KEYL-355). The staging API is KEYL-355 (Peracto API 79.1 / Symfony 7.4 / PHP 8.4, status READY TO DEPLOY), so that fix needs porting to Keylite before KEYL-355 goes live.

## Quirks and gotchas
- RETRACTED: the product variant save "real backend 500" (2026-09-16) was test gaps: the 22-char generated SKU exceeded the 20-char limit (422), and Lead Time GB/IE were missing (500). Both fixed; the scenario passed on 2026-09-27.
- A missing tenant-only required field silently blocks Save with no toast or request. Check for inline "is a required field" text before suspecting a redirect race.
- Report collision history: a 2026-09-14 Keylite_ADMIN run showed "7 failed" in the terminal but 0 in the report because another project overwrote the shared `report.json`. Fixed with per-project `JSON_REPORT_FILE`; parse `reports/KEYLITE_ADMIN_<ENV>/report.json` per scenario rather than trusting a log tail.
- Diagnostic scripts once left disposable "Velstar Test Product" records (ids 89-91, cleaned up). Always delete what ad hoc scripts create. Correction 2026-12-02: product 89 ("Velstar Test Product 1789375739950", draft) was still there; deleted via the staging API (DELETE 204, then 404). Ids 90 and 91 are now real em.glaze products, not test data.

## Coverage and gaps
- Full shared suite plus Size Finder. Results: 119/121 on 2-0-0 (2026-09-27, country label, since fixed), 117/121 on 2-0-1 (2026-09-28, attribute save 400 plus a filter-delete race of ours, since fixed).
- Gap: Size Finder content and search behaviour are not tested.

## Tips for extending
- Keylite-only fields go in this tenant's mapping files with "if present" steps, never in the shared feature files.
- When the release host moves, update `hosts.json` `release_branch` and the 3 URL literals in `env/KEYLITE_ADMIN_RELEASE.env` together, then run `logging-in.feature` first to catch the per-branch credentials gap.

_Last reviewed: 2026-10-24. Sources: memory notes + feature file comments._
