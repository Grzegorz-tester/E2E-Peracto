# RUSSELLS_ADMIN automation notes

Russells Peracto Admin site. Runs the shared suite `src/features/CARBON_ADMIN_SHARED_features/` (about 120 scenarios). `src/features/RUSSELLS_ADMIN_features/` is on the `FEATURE_PATH` but empty: its earlier bespoke copies of content-creation/tasks/product-management were duplicates of the shared files and were deleted on 2026-09-10.

Shared Peracto Admin quirks: see config/CARBON_ADMIN_config/NOTES.md

## Environments
- `env/RUSSELLS_ADMIN_STAGING.env` -> `staging-peracto.russells-parts.work`. Staging: CRUD freely. `SCRIPT_TIMEOUT=35000`.
- No release or production admin env (only `staging` in `hosts.json`).
- Scaffolded 2026-08-25 in the admin coverage rollout; host live-verified as Peracto Admin before scaffolding.

## Test accounts and data
- `users.json`: `admin`. `.env`: `RUSSELLS_ADMIN_ADMIN_EMAIL/_PASSWORD` (`PROJECT=russells_admin`). Restored after the 2026-09-16 `.env` wipe and login-checked 2026-10-22.
- Not to be confused with the storefront's `RUSSELLS_WISHLIST_ADMIN_*` ("wishlist admin" storefront user).
- Staging fixtures, seeded 2026-12-01 because these lists were empty (API returned 0 items) and their scenarios had no row to open. Do not delete:
  - Article Category id 2 "Velstar Test Article Category" (locale en_GB) - backs the Article Categories Name filter.
  - Redirect id 2 `/velstar-test-redirect` -> `/` (301, active) - backs the Redirects From Path filter (the list only shows active redirects).
  - Element id 68 "Velstar Test Element (automation fixture - do not delete)" - backs "Editing an existing Element's name", which renames and restores it, so a mid-scenario failure can leave it renamed.

## Known site defects (expected red)
All live-verified 2026-12-01 by probing the API responses directly:
- Attribute Group and Attribute Set save: `PUT /attribute-groups/1` and `PUT /attribute-sets/1` return 500 Internal Server Error even when saving with nothing changed; the UI shows "Whoops, there was a problem...". Both "Editing an Attribute Group/Set's name" scenarios stay red. (Keylite and Insinkerator have a related 400 on the same saves; here it is a 500.)
- Location create: `POST /locations` returns 500 with a fully filled form, so "Creating a new Location" stays red. Nothing is created, so no clean-up needed.
- product_indexer task: the play button shows "There was a problem when attempting to run the product_indexer task." The other 10 tasks (sitemaps, cleanup, feeds, S3 import) run fine. tasks.feature stays red.
- Forgotten Password returns "Recaptcha token not in header: g-recaptcha-response": the admin app loads no reCAPTCHA script at all (`window.grecaptcha` undefined, no google requests), as on Insinkerator EU. Environment config, not a timing issue; "Resetting password" stays red.
- First full baseline 2026-12-01: 88/96. 3 more fixed by seeding (above), so 91/96 is the expected result, with only the 5 reds above.

## Tenant-specific differences
- Content save button text is "Save" (as on Indespension; MIPA/KOOL use "save"); the shared content-creation steps already handle this.
- Orphaned Pages menu has real pre-existing rows (confirmed live 2026-08-31). An earlier note claimed it was empty; that was a verification miss.
- Every task triggers successfully regardless of Active/Inactive status (confirmed live 2026-08-31).
- Task rows can attach to the DOM a moment after the table shell; a query straight after navigation can see 0 rows. The shared step already waits, but keep this in mind when debugging by hand.

## Coverage and gaps
- Shared suite only. No Russells-specific admin tabs identified.
- Baselined 2026-12-01 (see known defects). Every shared scenario fits this tenant; no tab is missing.

## Tips for extending
- Bespoke Russells admin coverage goes in `src/features/RUSSELLS_ADMIN_features/`; run `scripts/check-duplicate-admin-features.sh` before promoting anything to the shared folder.

_Last reviewed: 2026-12-01. Sources: memory notes + feature file comments._
