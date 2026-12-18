# PIZZAEXPRESSLIVE_ADMIN automation notes

Peracto Admin back office for PizzaExpress Live. Runs the shared suite `src/features/CARBON_ADMIN_SHARED_features/` plus its own `PIZZAEXPRESSLIVE_ADMIN_features/` (added to `FEATURE_PATH` 2026-11-14 for PE-76). Storefront is a separate, production-only project (`config/PIZZAEXPRESSLIVE_config/NOTES.md`).

Shared Peracto Admin quirks: see config/CARBON_ADMIN_config/NOTES.md

## Environments
- `env/PIZZAEXPRESSLIVE_ADMIN_STAGING.env` -> `https://staging-peracto.pizzaexpresslive.pub` (staging, CRUD OK). `SCRIPT_TIMEOUT=35000`, `EXCLUDE_TAGS` for the not-applicable empty lists (see First full run).
- No release or production admin env (as of 2026-10-24). Host was live-verified as Peracto Admin when scaffolded (2026-08-25).

## Test accounts and data
- User type (`users.json`): `admin`, reading `PIZZAEXPRESSLIVE_ADMIN_ADMIN_EMAIL`/`_PASSWORD` (`PROJECT=pizzaexpresslive_admin`). Restored to `.env` and login-checked OK on 2026-10-22.
- Fixture: "Ivo Neame Trio" is a DRAFT event (product id 1898 on 2026-11-14) used by the PE-76 event-save scenarios, so nothing changes on the storefront. Each scenario restores what it changes.
- Staging data (2026-11-14, via the API): 0 orders, 0 promotions, 0 addresses, 0 shipping services, 0 categories, 0 locations; 1880 products, 3576 variants (all draft), 23 users. Orders are expected to stay at 0 on every environment: Peracto holds no orders for this tenant, all ticket sales are handled by Spektrix (confirmed by the user 2026-11-19). So order export, order detail/tax, Create Order and the PE-76 order scenarios (ORD-02..04, DB-04/05) are NOT APPLICABLE here, not blocked; the shared suite's Orders tab only proves the empty list renders. Export Order Data with 0 orders does nothing at all (no download, no request).

## Tenant differences
- Config gaps filled 2026-09-10 when content-creation was promoted: "Create New Page"/"Create New Article" keys and the whole `orphaned-pages.json` (copied from Carbon Admin).
- `content-page-new`/`content-article-new` page ids were missing from `pages.json` (16 of 17 other admin tenants had them), so content-creation failed with "Failed to find page name from current route: /content/edit/page/" and then "selector: expected string, got undefined". Added 2026-12-09, copied from Carbon Admin; content-creation now reaches Save.
- An orphaned tenant-specific copy of content-creation/tasks/product-management existed here but never ran; removed in the 2026-09-10 duplicate cleanup.

## Known site defects (expected red)
- Admin tasks: every task's play button gets HTTP 500 from the API (2026-12-09). Bug ticket raised by the user 2026-12-10; tasks.feature stays red until fixed.
- (RETRACTED 2026-12-10) "Content save dropdown never opens" was a test bug, not a site bug: `Save content` was mapped to `button:has(svg[data-icon='save'])`, which matches the save dropdown's own toggle, so Save was never picked and no request was sent. Now `[data-testid='content-save']` (as Carbon); a manual probe got POST /contents 201 + "Content successfully saved!", and content-creation + editing-content page/article pass 4/4.

## PE-76 (Peracto 79 / Symfony 7.4 / PHP 8.4) findings, 2026-11-14
- `pe76-admin-writes.feature` (tag `@PE-76`): logout ends the session (incl. back button), Settings > Utilities > Key Category Label save/restore, new user role change + Disabled status then delete, draft event attribute (Pre Title) save/restore, child event price 19.99 round-trip/restore. 5/5 passing on staging.
- `pe76-api-auth.feature` (tag `@PE-76`, API-level, needs `API_BASE_URL` in the env): AUTH-02 refresh_token + bearer cookies are HttpOnly/Secure/SameSite=None; AUTH-03 cookie-only refresh returns 200 and rotates the token; AUTH-04 a used refresh token replayed in the body returns 401 (on Peracto 72; PE-76 adds a ~20s grace period, see First full run). 3/3 passing 2026-11-14. If PE-76 deliberately changes SameSite, update the expected value.
- Auth storage: the admin keeps `token`, `refresh_token`, `expires_at` in localStorage and sets no cookies. The API's `/auth` already returns `bearer` and `refresh_token` cookies (HttpOnly, Secure, SameSite=None) and on Peracto 72 refresh tokens were single-use (replay -> 401); PE-76 keeps a used one valid for ~20s. The admin simply sends the refresh token in the body.
- CONFIRMED config gap (pre-existing, not PE-76): no `seo_title`/`seo_description` attributes exist on this tenant, yet the product page shows a Search Engine Listing Preview Edit panel; saving it toasts success but the value is sent as a stray top-level `attribute-seo_description` key and dropped. ADM-09 cannot pass as written.
- Product pages show "You've made changes to this form." on load with no edits made (baseline behaviour, noted in case it changes after the upgrade).

## Coverage and gaps
- Shared suite plus PE-76 files. First full run 2026-12-09, see above.

## First full run 2026-12-09 (85/104)
- Staging data (API, 2026-12-09): 0 orders, promotions, categories, locations, shipping services, and 0 Elements; 1 attribute set, named "Event". 11 reds are this empty data, not test or site bugs: list-filtering (Promotions, Categories, Shipping Services), order-filtering x2 (orders are N/A, Spektrix), editing a Location/Shipping Service/Category/Promotion/Element, image-picker (Category). Not applicable to this project (user, 2026-12-10), so excluded via `EXCLUDE_TAGS` in the env file: `@requires-orders @requires-active-promotions @requires-shipping-services @requires-locations @requires-categories @requires-elements` (the last three were added to the shared suite for this). Product and variant data comes from Spektrix and Peracto Admin is only used to view it (user, 2026-12-10), so `@creates-products` (product-management, product-variant-management) is excluded too. Suite is 91 scenarios after exclusion. Viewing/filtering/exporting products and variants still runs.
- Fixed: `Default Attribute Set Name` was "Default" (Carbon's); the tenant's only set is "Event". Product creation now passes. Leftover draft test products 1929 and 1932 (VEL-TEST-* SKUs) deleted via the API 2026-12-10.
- Variant scenario stopped at the variant add form (Save sent no request); moot since product/variant creation is excluded for this tenant.
- REAL: every task's play button (product_import, product_relations_import, product_archive, product_indexer) gets HTTP 500 from the API. Confirmed via network log.
- AUTH-04 change is INTENDED (devs, 2026-12-10): a used refresh token keeps working for ~20s after first use (grace period for concurrent refreshes), then 401. Measured: immediate replay 200, +30s 401. AUTH-04 is now two scenarios (works during grace / rejected after a 30s wait), 4/4 passing. Not a defect.
- Content: the 4 create/edit page/article reds were the `Save content` selector bug (see Known site defects), fixed 2026-12-10.

## Tips for extending
- Any bespoke PizzaExpress Live admin tab gets its own file in `PIZZAEXPRESSLIVE_ADMIN_features/`, and that glob must be added to `FEATURE_PATH`.

_Last reviewed: 2026-12-10. Sources: memory notes + feature file comments._
