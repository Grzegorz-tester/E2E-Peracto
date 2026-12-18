# JIGSAW24_MEDIA_ADMIN automation notes

Jigsaw24 Media's Peracto Admin. Runs the shared suite `src/features/CARBON_ADMIN_SHARED_features/`. Config copied from `BENCHMARX_ADMIN_config` on 2026-12-08, minus Benchmarx's User Generated Content and kitchens mappings. Storefront: `config/JIGSAW24_MEDIA_config/NOTES.md`. Quirks common to every tenant: `config/CARBON_ADMIN_config/NOTES.md`.

## Environments
- `env/JIGSAW24_MEDIA_ADMIN_STAGING.env` -> https://staging-peracto.jigsaw24media.pub (API staging-api.jigsaw24media.pub). Staging: CRUD OK.
- No release or production admin env.

## Test accounts and data
- `users.json` type `admin` -> `JIGSAW24_MEDIA_ADMIN_ADMIN_EMAIL`/`_PASSWORD`: the standard staging test admin (same pair as KOOLTECH_ADMIN_ADMIN_*). The generic `ADMIN_*` pair holds an older password and is rejected here, so the prefixed variables must stay set.
- Fixture, do not delete: Element id 295 "Velstar Test element (automation fixture, do not delete)", seeded 2026-12-08 because Media had no Elements at all and editing-content.feature's Element scenario needs a first row to edit.

## Content-only tenant (confirmed live 2026-12-08)
- Nav: Dashboard, Content (Pages, Articles, Article Categories, Templates, Elements, Element Areas, Forms > All Forms/Form Fields/Form Submissions), Users (a direct link to /users, no All Users/User Groups submenu), Configuration (Settings, Navigation, Redirects, Tasks), File Manager. No Products, Orders, Promotions, Locations, Shipping Services or Countries; the API reports 0 of each.
- So `EXCLUDE_TAGS` drops `@requires-commerce` (tagged in the shared suite for exactly this) on top of Benchmarx's set. See `config/CARBON_ADMIN_config/NOTES.md`.
- "All Users" is mapped to `[data-testid='nav-users']` because there is no submenu; the shared "Users" then "All Users" clicks both land on /users.

## Quirks
- Newer content editor than Benchmarx: Save sits behind the "Open save menu" dropdown (`content-dropdown-save`), and "Save content" must be `[data-testid='content-save']`. The copied Benchmarx value `button[title='Save']` matched the dropdown toggle, so nothing saved (first run: every create/edit content scenario red, no data written).
- Address book: a new user (no customer group) gets 422 "maximum allowed number of addresses" on its first address; the "Default" group caps billing 1 / delivery 10. address-book-management.feature is tagged @requires-commerce and excluded here (no checkout on this site).
- Saving an existing Page shows no success toast (confirmed on Services); creating one does.

## Runs
- 2026-12-08: 42/42 after the fixes above, no retried passes.

_Last reviewed: 2026-12-08._
