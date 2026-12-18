# INSINKERATOR_EU_ADMIN automation notes

Peracto Admin for the InSinkErator EU storefront. Runs the shared suite `src/features/CARBON_ADMIN_SHARED_features/` only.

Shared Peracto Admin quirks: see config/CARBON_ADMIN_config/NOTES.md

## Environments
- `env/INSINKERATOR_EU_ADMIN_STAGING.env` -> `https://staging-peracto.insinkerator-eu.work` (staging, free rein). Host live-verified when scaffolded (2026-08-25).
- `env/INSINKERATOR_EU_ADMIN_PROD.env` -> `https://peracto.insinkerator.eu` (production, added 2026-11-30): READ-ONLY. The prod gate drops every `@mutates-admin-data` scenario (64 of the 96 run). `PROJECT=insinkerator_eu_admin_prod` reads `INSINKERATOR_EU_ADMIN_PROD_ADMIN_EMAIL`/`_PASSWORD` first; none exist yet, so it falls back to the generic `ADMIN_*` pair, which works on prod (first live run 2026-11-30: 59/64, no retried passes). Articles, Article Categories, Product Variants and Redirects are empty on prod and can't be seeded (read-only), so their filter rows are excluded via EXCLUDE_TAGS. The 5th red is the known admin reset-password reCAPTCHA error, also on prod.
- `env/INSINKERATOR_EU_ADMIN_RELEASE.env` -> `https://1-2-0-peracto.insinkerator-eu.work` (release 1-2-0, IE-463 PHP upgrade, added 2026-12-03), treated as staging. Own API/database, an older staging snapshot without the 2026-11-30 fixtures.

## Test accounts and data
- User type (`users.json`): `admin`.
- Creds: `INSINKERATOR_EU_ADMIN_ADMIN_EMAIL` / `INSINKERATOR_EU_ADMIN_ADMIN_PASSWORD` (`PROJECT=insinkerator_eu_admin`). Currently COMMENTED OUT in `.env` (2026-10-22): the account returns "Insufficient role" on this environment. With them disabled the run falls back to the generic `ADMIN_EMAIL`/`ADMIN_PASSWORD`, which is not known to work here either.
- Fixing this needs an account with sufficient role from the client/AM side, not a test change.
- UPDATE 2026-11-29: login now works via the generic `ADMIN_EMAIL`/`ADMIN_PASSWORD` fallback (first real full run: 78/96).
- 2026-11-30 full regression: 93/96, no retried passes. The 3 reds are the expected ones (attribute group/set save 400, admin reset-password reCAPTCHA).
- 2026-11-30: deleted a leftover active promotion "Velstar Test Content 2026-11-29 21:17:27" left by a failed "Creating a new Promotion, then deleting it" run. Code-less and active, it applied to every storefront basket (broke PROMO10 on the EU storefront). After any failed run of that scenario, check Promotions for leftovers.
- Staging fixtures, seeded 2026-11-30 because these lists were empty (same fix as UK admin). Do not delete:
  - Element "Velstar Test Element" (id 31) - backs "Editing an existing Element's name".
  - Product "Velstar Test Variant Product" (id 67, SKU `VELSTAR-TEST-VARIANT-PARENT`) with one Size=Large variant (SKU `VELSTAR-TEST-VARIANT`) - backs the Product Variants SKU filter.
  - The edit scenarios rename and then restore these, so a mid-scenario failure can leave a fixture renamed.

## Known site defects (expected red)
- Attribute Group / Attribute Set save: PUT returned 400 "The type of the "id" attribute must be "int", "string" given." even when saved unchanged (live-verified 2026-11-29). Same backend defect as UK admin and Keylite. FIXED on staging by 2026-12-07: both edits save and restore (rerun 5/5 on editing-attributes-and-config). Release and prod unchecked.
- Admin Forgotten Password returns "Recaptcha token not in header: g-recaptcha-response" on staging (2026-11-29) AND prod (2026-11-30). Probed live 2026-11-30: on both hosts the admin app loads no reCAPTCHA script at all (`window.grecaptcha` undefined, no google.com/gstatic requests, even after waiting), and `POST /users/reset-password` goes out without the header. Not a timing race, so a wait won't fix it. A manual retest reportedly worked; not yet established which flow was used (the Edit User page's Reset Password is a different, non-reCAPTCHA flow, as on HIB).

- Release 1-2-0 (2026-12-03): `GET /tasks/{code}/run` returns 500 "Internal Server Error" for all 11 tasks (staging: 200, "The X task will begin shortly."). Every task there is also inactive with no schedule. Strongest IE-463 upgrade-regression candidate; needs the API logs. tasks.feature is red until fixed.

## Release 1-2-0 fixtures and data gaps (2026-12-03)
- Seeded, do not delete: Element "Velstar Test Element" (`/contents/31`), redirect `/velstar-test-redirect` -> `/` (`/redirects/2`). Element edit + Redirects filter then passed.
- Seeded 2026-12-03 (user's go-ahead), do not delete: Product "Velstar Test Variant Product" (`/products/69`, SKU `VELSTAR-TEST-VARIANT-PARENT`, draft, empty slug), its option Size (`/product-options/3`) and variant Size=Large (`/product-variants/3`, SKU `VELSTAR-TEST-VARIANT`). Created via the API, same shape as staging's id 67.
- Removed 2026-12-03 (user's go-ahead): Shipping Service 1's United Kingdom cost row (`shippingService=1;country=1`), as on staging 2026-11-30. 47 countries remain.
- Full regression 2026-12-03: 88/96 -> 90/96 after seeding the Element and redirect; the variant filter and shipping-service edit then passed on a targeted rerun, so the expected state is 92/96. Remaining reds: attribute group/set 400 + reset-password reCAPTCHA (both known, as staging) and tasks 500 (above).

## Quirks and gotchas (tenant-specific)
- 2026-12-07 staging regression 94/96. Reds: reset-password reCAPTCHA (known) and the attribute group edit, which ran its "Name" lookup while still on the list page. Fixed in the shared `I click precisely on the "X" element if present` step (waits 15s for the row, then up to 5s for the URL to change); attribute/config edits 5/5 and first-item/editing-content/existing-entities 28/28 after the fix. Expected staging state is now 95/96.
- The United Kingdom is NOT a delivery country on this tenant: any shipping-service cost row for it is rejected with 422 "country not valid for delivery". The only service ("Wizzair air transport", id 1) had a UK row and couldn't be saved even unchanged; on 2026-11-30 we removed just that row (47 countries remain, all valid). The shared Shipping Service create scenario picks the country via `Shipping Country Name` in `shipping-service-detail.json` (`Portugal` here; other tenants default to United Kingdom).
- Config gaps found by audit, filled from other tenants' values and only dry-run verified:
  - 2026-11-29: ported from UK admin and live-verified (12 failures fixed): `content-page-new`/`content-article-new`/`content-element-new` routes in pages.json; `Save content` (floppy-disk button, not `content-save`), `Delete Row`, `Confirm Delete Row`, `row checkbox` in common.json; `Create New Element`; orphaned-pages label XPaths using contains().
  - 5 `common.json` keys were missing (2026-09-10): `success toast`, `Back to list`, `Page Name`, `Article Heading`, `Save content`.
  - `Create New Page` / `Create New Article` keys and the whole `orphaned-pages.json` (2026-09-10).
  - `task name link` / `play button` mappings (2026-09-10).
- Uses Carbon Admin's dropdown-save convention (`Content Name`, `Open save menu`), not MIPA's; the added keys assume the same.
- Once a working account exists, live-verify all of the above before trusting failures or passes.

## Coverage and gaps
- Shared suite wired up, but effectively unverified on the real site because of the "Insufficient role" account.

## Tips for extending
- First job when creds arrive: login smoke, then a full run, checking the audited selectors above.
- Don't add EU-only scenarios to the shared folder; use a tenant folder and `scripts/check-duplicate-admin-features.sh`.

_Last reviewed: 2026-12-03. Sources: memory notes + feature file comments._
- 2026-12-08 prod run: 59/60, no retried passes. Only red is the known admin reset-password reCAPTCHA error ("Recaptcha token not in header: g-recaptcha-response"). 60 not 64 because the 4 empty-list filter rows are now excluded via EXCLUDE_TAGS, so this is the expected prod state.
