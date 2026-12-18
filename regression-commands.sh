#!/usr/bin/env bash
# Full regression run commands, one per environment, plus a few targeted runs under
# their project. Copy/paste the line you need.
# Commented out on purpose: this is a reference, not something to run end to end
# (it would place real staging orders across every storefront).
#
# Order per project: storefront staging, release, prod, then admin staging, release, prod.
# _PROD envs are production: orders, form submissions and admin writes are filtered out
# automatically. Project context, known defects and fixtures: config/<PROJECT>_config/NOTES.md.
#
# Run `nvm use` first (Node 22+). Useful variants of any line below:
#   ... ./run_tests.sh regression --dry-run      lists the scenarios without opening a browser
#   ... FEATURE_PATH=src/features/<PROJECT>_features/<file>.feature ./run_tests.sh regression
#                                                one feature only (put FEATURE_PATH before ./run_tests.sh)
#   ... ./run_tests.sh smoke                     the @smoke subset
#
# _RELEASE envs point at a per-release host that is destroyed once that release is merged to
# staging, so a dead release host is expected. Before running one, point the env's hosts.json
# entry and LOGIN_URL/GUEST_URL/LOGIN_SUCCESS_URL at the current release host.

# ---- Andy Thornton ----
# COMMON_CONFIG_FILE=env/ANDY_THORNTON_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/ANDY_THORNTON_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/ANDY_THORNTON_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/ANDY_THORNTON_ADMIN_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/ANDY_THORNTON_ADMIN_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/ANDY_THORNTON_ADMIN_PROD.env ./run_tests.sh regression

# ---- Benchmarx ----
# COMMON_CONFIG_FILE=env/BENCHMARX_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/BENCHMARX_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/BENCHMARX_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/BENCHMARX_ADMIN_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/BENCHMARX_ADMIN_PROD.env ./run_tests.sh regression
# Admin Peracto upgrade checks only (BEN-233):
# COMMON_CONFIG_FILE=env/BENCHMARX_ADMIN_STAGING.env FEATURE_PATH=src/features/BENCHMARX_ADMIN_features/peracto-upgrade.feature ./run_tests.sh regression
# Forms only (real Velstar Test submissions):
# COMMON_CONFIG_FILE=env/BENCHMARX_RELEASE.env FEATURE_PATH=src/features/BENCHMARX_features/forms.feature ./run_tests.sh regression

# ---- Carbon Admin ----
# COMMON_CONFIG_FILE=env/CARBON_ADMIN_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/CARBON_ADMIN_RELEASE.env ./run_tests.sh regression

# ---- HIB ----
# COMMON_CONFIG_FILE=env/HIB_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/HIB_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/HIB_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/HIB_ADMIN_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/HIB_ADMIN_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/HIB_ADMIN_PROD.env ./run_tests.sh regression

# ---- Indespension ----
# COMMON_CONFIG_FILE=env/INDESPENSION_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INDESPENSION_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INDESPENSION_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INDESPENSION_ADMIN_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INDESPENSION_ADMIN_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INDESPENSION_ADMIN_PROD.env ./run_tests.sh regression

# ---- Insinkerator (UK) ----
# COMMON_CONFIG_FILE=env/INSINKERATOR_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INSINKERATOR_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INSINKERATOR_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INSINKERATOR_ADMIN_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INSINKERATOR_ADMIN_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INSINKERATOR_ADMIN_PROD.env ./run_tests.sh regression

# ---- Insinkerator EU ----
# COMMON_CONFIG_FILE=env/INSINKERATOR_EU_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INSINKERATOR_EU_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INSINKERATOR_EU_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INSINKERATOR_EU_ADMIN_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INSINKERATOR_EU_ADMIN_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INSINKERATOR_EU_ADMIN_PROD.env ./run_tests.sh regression
# IE-463 PHP upgrade checks only (API, failed-call journeys, XML sitemaps; run on release and staging and compare):
# COMMON_CONFIG_FILE=env/INSINKERATOR_EU_RELEASE.env FEATURE_PATH="src/features/INSINKERATOR_EU_features/{api-contracts,platform-upgrade-health,sitemaps-xml}.feature" ./run_tests.sh regression

# ---- Intapart ----
# COMMON_CONFIG_FILE=env/INTAPART_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INTAPART_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INTAPART_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INTAPART_ADMIN_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INTAPART_ADMIN_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/INTAPART_ADMIN_PROD.env ./run_tests.sh regression
# Smoke only:
# COMMON_CONFIG_FILE=env/INTAPART_STAGING.env ./run_tests.sh smoke
# COMMON_CONFIG_FILE=env/INTAPART_RELEASE.env ./run_tests.sh smoke
# IN-45 Next.js upgrade checks only (BEN-379 equivalents; run on both and compare):
# COMMON_CONFIG_FILE=env/INTAPART_RELEASE.env FEATURE_PATH="src/features/INTAPART_features/{global-layout,navigation,search,category-plp,footer-newsletter-signup}.feature" ./run_tests.sh regression
# Checkout and payments only (real staging-API orders, Opayo sandbox):
# COMMON_CONFIG_FILE=env/INTAPART_STAGING.env FEATURE_PATH="src/features/INTAPART_features/{guest-purchase-journey,logged-in-purchase-journey,payments,checkout-validation}.feature" ./run_tests.sh regression
# Forms only (real Velstar Test submissions: contact, enquiries, register, password reset):
# COMMON_CONFIG_FILE=env/INTAPART_STAGING.env FEATURE_PATH="src/features/INTAPART_features/{forms,register,pdp-content-and-navigation,logging-in}.feature" ./run_tests.sh regression

# ---- ISE Service Portal ----
# COMMON_CONFIG_FILE=env/ISE_SERVICE_PORTAL_STAGING.env ./run_tests.sh regression

# ---- Jigsaw24 Media ----
# COMMON_CONFIG_FILE=env/JIGSAW24_MEDIA_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/JIGSAW24_MEDIA_ADMIN_STAGING.env ./run_tests.sh regression

# ---- Jigsaw24 Services ----
# COMMON_CONFIG_FILE=env/JIGSAW24_SERVICES_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/JIGSAW24_SERVICES_ADMIN_STAGING.env ./run_tests.sh regression

# ---- JTDove ----
# COMMON_CONFIG_FILE=env/JTDOVE_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/JTDOVE_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/JTDOVE_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/JTDOVE_ADMIN_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/JTDOVE_ADMIN_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/JTDOVE_ADMIN_PROD.env ./run_tests.sh regression
# Smoke only:
# COMMON_CONFIG_FILE=env/JTDOVE_STAGING.env ./run_tests.sh smoke
# COMMON_CONFIG_FILE=env/JTDOVE_RELEASE.env ./run_tests.sh smoke
# Kerridge-dependent features only (C&C stock, invoices, logged-in payment):
# COMMON_CONFIG_FILE=env/JTDOVE_STAGING.env FEATURE_PATH="src/features/JTDOVE_features/{basket,basket-shipping-and-collection,logged-in-purchase-journey,payments,my-account,pdp-product-rules,pdp-content-and-navigation,logged-in-delivery-checkout}.feature" ./run_tests.sh regression
# Footer menu link from admin (case 208, NOT in regression: menu cache can take 15+ minutes):
# COMMON_CONFIG_FILE=env/JTDOVE_STAGING.env FEATURE_PATH=src/features/JTDOVE_features/admin-navigation-on-storefront.feature ./run_tests.sh menu_cache

# ---- Keylite ----
# COMMON_CONFIG_FILE=env/KEYLITE_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/KEYLITE_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/KEYLITE_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/KEYLITE_ADMIN_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/KEYLITE_ADMIN_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/KEYLITE_ADMIN_PROD.env ./run_tests.sh regression

# ---- KOOL ----
# COMMON_CONFIG_FILE=env/KOOLTECH_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/KOOLTECH_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/KOOLTECH_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/KOOLTECH_ADMIN_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/KOOLTECH_ADMIN_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/KOOLTECH_ADMIN_PROD.env ./run_tests.sh regression

# ---- Lamona ----
# COMMON_CONFIG_FILE=env/LAMONA_ADMIN_RELEASE.env ./run_tests.sh regression

# ---- MIPA ----
# COMMON_CONFIG_FILE=env/MIPA_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/MIPA_RELEASE.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/MIPA_ADMIN_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/MIPA_ADMIN_RELEASE.env ./run_tests.sh regression

# ---- Pizza Express Live ----
# COMMON_CONFIG_FILE=env/PIZZAEXPRESSLIVE_STAGING.env ./run_tests.sh PizzaExpressLive_regression
# COMMON_CONFIG_FILE=env/PIZZAEXPRESSLIVE_PROD.env ./run_tests.sh PizzaExpressLive_regression
# COMMON_CONFIG_FILE=env/PIZZAEXPRESSLIVE_ADMIN_STAGING.env ./run_tests.sh regression

# ---- Russells ----
# COMMON_CONFIG_FILE=env/RUSSELLS_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/RUSSELLS_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/RUSSELLS_ADMIN_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/RUSSELLS_ADMIN_PROD.env ./run_tests.sh regression

# ---- Watco ----
# COMMON_CONFIG_FILE=env/WATCO_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/WATCO_BEFR_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/WATCO_BENL_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/WATCO_DE_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/WATCO_FR_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/WATCO_IE_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/WATCO_NL_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/WATCO_PL_STAGING.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/WATCO_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/WATCO_BEFR_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/WATCO_BENL_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/WATCO_DE_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/WATCO_FR_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/WATCO_IE_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/WATCO_NL_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/WATCO_PL_PROD.env ./run_tests.sh regression
# COMMON_CONFIG_FILE=env/WATCO_ADMIN_STAGING.env ./run_tests.sh regression
