@regression
Feature: Site health - real 404s and no failed API calls

  # Built 2026-12-16. KOOLTECH already returns a real 404 for missing pages
  # (several sister storefronts return 200, a "soft 404"), so this guards
  # against a regression there.
  Scenario Outline: A missing <kind> returns a real 404
    Then requesting the path "<path>" should return status 404
    Examples:
      | kind     | path                                  |
      | product  | /products/velstar-no-such-product     |
      | category | /category/velstar-no-such-category    |
      | page     | /velstar-no-such-page                 |

  # Logged in on purpose: as a guest, the first page view fires its price
  # and stock lookups before the guest session exists and they return 401
  # (known defect, see NOTES.md), which would drown out anything new.
  # FOUND 2026-12-16 (staging AND production): the last breadcrumb, the current page, links
  # to /category/null on a PLP and /products/null on a PDP, so Next.js
  # prefetches /category/null.json and gets a 404 (clicking it would 404
  # too). Expected red until the breadcrumb gets the real slug.
  Scenario: Browsing the core pages logged in raises no failed API calls
    Given I am navigating the page as a "logged in" user
    And I start monitoring failed network responses from hosts matching "kooltech\.(pub|co\.uk)$"
    When I am on the "home" page
    And I wait for the page to settle
    And I am on the "air-conditioning-plp" page
    And I wait for the page to settle
    And I am on the "cable-pdp" page
    And I wait for the page to settle
    And I navigate directly to the path "/search?q=MSZ"
    And I wait for the page to settle
    And I am on the "basket" page
    And I wait for the page to settle
    And I am on the "account" page
    And I wait for the page to settle
    And I am on the "account-orders" page
    And I wait for the page to settle
    Then there should be no failed network responses
