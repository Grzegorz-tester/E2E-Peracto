# INTAPART_ADMIN automation notes

Intapart's Peracto Admin. Runs the shared suite `src/features/CARBON_ADMIN_SHARED_features/` only (no bespoke features yet). Config copied from `CARBON_ADMIN_config` on 2026-12-01. Storefront is a separate project: see `config/INTAPART_config/NOTES.md`. For quirks common to every Peracto Admin tenant, see `config/CARBON_ADMIN_config/NOTES.md`.

## Environments
- `env/INTAPART_ADMIN_STAGING.env` -> https://staging-peracto.intapart.pub. Free rein (create/edit/delete), `@mutates-admin-data` scenarios run. Its API (`staging-api.intapart.pub`) also backs the storefront's feature-next-15 release, so data changed here shows on both storefronts.
- No release or production admin env. `peracto.intapart.com` did not load (2026-12-01); if a production admin env is added it must be read-only.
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
