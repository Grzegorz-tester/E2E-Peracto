# INTAPART_ADMIN automation notes

Intapart's Peracto Admin. Runs the shared suite `src/features/CARBON_ADMIN_SHARED_features/` only (no bespoke features yet). Config copied from `CARBON_ADMIN_config` on 2026-12-01. Storefront is a separate project: see `config/INTAPART_config/NOTES.md`. For quirks common to every Peracto Admin tenant, see `config/CARBON_ADMIN_config/NOTES.md`.

## Environments
- `env/INTAPART_ADMIN_STAGING.env` -> https://staging-peracto.intapart.pub. Free rein (create/edit/delete), `@mutates-admin-data` scenarios run. Its API (`staging-api.intapart.pub`) backed the storefront's old feature-next-15 release too; release-1-8-0 (from 2026-12-08) has its own API, so staging admin changes no longer show there.
- `env/INTAPART_ADMIN_RELEASE.env` -> https://1-8-0-peracto.intapart.pub (added 2026-12-08), treated as staging (CRUD OK). Uses the release API `1-8-0-api.intapart.pub`, the same as release-1-8-0 (the devs repointed it the same day; it was briefly on `staging-api`). The `INTAPART_ADMIN_*` credentials work there (logging-in.feature 5/5).
- `env/INTAPART_ADMIN_PROD.env` -> https://peracto.intapart.com (added 2026-12-14, STRICTLY READ-ONLY: no create/edit/delete; write scenarios are filtered out, 62 scenarios run). Uses the same automation account as staging (`PROJECT=intapart_admin`, `INTAPART_ADMIN_ADMIN_*`), which was added to live on 2026-12-14. Live API is `https://api.intapart.com`; it has 0 article categories (staging 1).
- `PARALLEL=1`, `RETRY=1`, `SCRIPT_TIMEOUT=20000`, `EXCLUDE_TAGS=@requires-product-variants @requires-redirects`.

## Test accounts and data
- `users.json` type `admin`, credentials `INTAPART_ADMIN_ADMIN_EMAIL` / `INTAPART_ADMIN_ADMIN_PASSWORD` (`PROJECT=intapart_admin`). Added 2026-12-01; it is a personal staff login, so swap it for a dedicated test account when one exists.
- Fixture, do not delete: promotion 2 "Velstar Test 1% Off" (code `VELSTARTEST1`), see the storefront notes. Backs the shared promotion edit/filter scenarios and the storefront's valid promo scenario.
- Staging data left by automation: redirect `/qa-1796137378819` (seen 2026-12-01) and `qa-` users from the address-book scenarios.

## Known site defects (expected red)
- Products > Export Product Data > "Export Products" never downloads: no file and no toast after 180s (checked by hand 2026-12-01), while the other 8 exports work. Possibly the catalogue size; needs a dev to look. products-export.feature "Exporting Products downloads a real product CSV" stays red.

## Quirks and gotchas
- Add User has a required "Customer Type" react-select (Trade/Personal, `[data-testid='user-types']`). Left empty, Save is blocked client-side ("This is a required field", no API call, no toast). Mapped as "User Customer Type" in `user-detail.json` and filled by the shared address-book Background's "react-select if present" step (a no-op on other tenants).
- The content editor's Save is `button[title='Save']` (no testid), mapped as "Save content" in `common.json`, same as Benchmarx.
- Product Variants list is empty (no variant products), hence `@requires-product-variants`. Redirects had no real rows, only an automation leftover, hence `@requires-redirects`.
- Has a "Test Harnesses" nav section (not covered).

## Coverage and gaps
- 2026-12-01 first runs: 84/96, then 93/94 after the fixes above (Save content selector, Customer Type, promotion fixture, 2 exclusions). Only red: the Products export.
- Not covered: Test Harnesses; checking admin changes on the storefront (one host per project).

_Last reviewed: 2026-12-01._
- 2026-12-08 15:48 first full run on the 1-8-0 release admin (release API `1-8-0-api`): 93/94, 0 retried. Only red: the same Products export that never downloads (staging's known defect, also on release).
- 2026-12-08 export recheck (user reports it works on staging by hand): with the automation account, `GET /export/product.csv` returns **500 `{"message":"Internal Server Error"}`** on BOTH `staging-api` and `1-8-0-api`, so no download: a server error, not just a slow export. Unresolved why a manual export on staging works (different account or role? different trigger?).
- 2026-12-10 11:48 staging full run: 93/94, 0 retried. Only red: the known Products export (no download in 20s).
- 2026-12-10: bug raised with the devs for the Products export 500 (ticket ID not recorded here yet). (Superseded 2026-12-14: PM decided not to fix, see below.) Per the user, the export fails on the production admin too (not covered by automation: there is no production admin env).
- 2026-12-14 12:51 first live admin run (read-only, 62 scenarios): 58/62, 0 retried. 3 list-filtering reds were empty lists, not defects: live has 0 promotions, 0 articles, 0 article categories (the "first item or genuinely empty" scenarios passed for all three). `@requires-active-promotions @requires-articles` now excluded on INTAPART_ADMIN_PROD (59 scenarios). Only remaining red: the known Products export (no download; same export 500 as staging).
- 2026-12-14 14:16 live admin run (59 scenarios after the empty-list exclusions): 58/59, 0 retried. Only red: the Products export (no download in 20s). DECISION 2026-12-14: the Project Manager has decided not to fix the Products export (staging, release or live), so it is an accepted known defect: expected red on every Intapart admin env, not a regression. Do not chase it.
- 2026-12-14: the Products export is listed in `known-issues.json` in this folder, so every Intapart admin PDF report (staging, release, live) badges it KNOWN ISSUE with the PM decision. It still counts as failed. If it ever passes, the report flags the entry as stale: remove it.
