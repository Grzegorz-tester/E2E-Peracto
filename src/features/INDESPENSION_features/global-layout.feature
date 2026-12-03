@regression
Feature: Global layout

  # IND-831 (Next 15.5.28 / React 19 / Node 24). Ported from Benchmarx
  # BEN-390 (after the same upgrade, a React 19 crash took down branch pages)
  # and the general "no React errors on any template" check. One row per page
  # template that api-health.feature does not already walk (that covers PLP,
  # PDP, search, basket, towbars and the account pages).
  #
  # Fails on any 4xx/5xx fetch/XHR from an Indespension host, an uncaught page
  # error, or an unexpected console error (a hydration mismatch or a failing
  # Next.js server action shows up here).
  #
  # Ignored, CONFIRMED 2026-12-02 on staging and production: the same noise as
  # api-health.feature (requestStorageAccess, geolocation denial, the staging
  # Google Maps referrer error, Cookiebot blocked on prod, report-only CSP for
  # reCAPTCHA), plus the Trustpilot TrustBox widget's 400 on production's home
  # page (third party). Nothing else was logged on either host.

  Background:
    Given I start monitoring failed network responses from hosts matching "indespension\.(pub|co\.uk)$"
    And I start monitoring console errors, ignoring messages matching "requestStorageAccess|GeolocationPositionError|user position|RefererNotAllowedMapError|Google Maps|consent\.cookiebot\.com|\[Report Only\]|widget\.trustpilot\.com"

  Scenario Outline: The <template> template loads without failed data calls or console errors
    Given I navigate directly to the path "<path>"
    And I wait for the page to settle
    Then the "title" should be displayed
    And there should be no failed network responses
    And there should be no unexpected console errors

    Examples:
      | template         | path             |
      | home             | /                |
      | category landing | /trailers        |
      | towbar PDP       | /products/ta1006 |
      | content page     | /about           |
      | contact form     | /contact         |
      | login            | /login           |
      | register         | /register        |
      | branch finder    | /branches        |
      | sitemap          | /sitemap         |
