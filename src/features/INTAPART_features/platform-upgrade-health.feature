@regression
Feature: Platform upgrade health (Next.js, Peracto API)

  # Added 2026-12-04 (gap fill, IN-45 Next 15 upgrade; same shape as JTDove's
  # and Insinkerator's). These catch what a framework or API upgrade breaks
  # without any visible broken button: a missing page served as 200 ("soft
  # 404"), a protected page no longer redirecting, and a data call quietly
  # 4xx/5xx-ing while the page renders an empty block.
  #
  # Baseline confirmed live 2026-12-04 on staging, feature-next-15 and
  # intapart.com: real 404s for unknown page/product/category URLs; /account
  # returns 200 to a bare request and the browser then sends a guest to
  # /login?to=/account (client-side), so the redirect is checked in a browser.

  Scenario Outline: A missing <kind> returns a real 404, not a soft 404
    Then requesting the path "<path>" should return status 404
    Examples:
      | kind     | path                               |
      | page     | /velstar-no-such-page              |
      | product  | /products/velstar-no-such-product  |
      | category | /category/velstar-no-such-category |


  Scenario Outline: The <page> page returns 200 to a direct request
    Then requesting the path "<path>" should return status 200
    Examples:
      | page            | path                           |
      | home            | /                              |
      | category        | /category/engine               |
      | category page 2 | /category/engine?page=2        |
      | product         | /products/r-door-mirror-103535 |
      | search          | /search?q=mirror               |
      | parts finder    | /parts-finder                  |
      | contact         | /contact                       |


  Scenario: A guest opening My Account is sent to the login page
    Given I navigate directly to the path "/account"
    Then I should eventually be redirected to the "login" page


  # Every fetch/XHR to the storefront itself (Next.js data and RSC payloads)
  # or the Peracto API (staging-api.intapart.pub / api.intapart.com) must
  # succeed while browsing the core shopping pages.
  Scenario: Browsing the core shopping pages raises no failed API calls
    Given I start monitoring failed network responses from hosts matching "intapart\.(pub|com)$"
    When I am on the "home" page
    And I wait for the page to settle
    And I am on the "category-plp" page
    And I wait for the page to settle
    And I am on the "pdp" page
    And I wait for the page to settle
    And I navigate directly to the path "/search?q=mirror"
    And I wait for the page to settle
    And I am on the "parts-finder" page
    And I wait for the page to settle
    And I am on the "basket" page
    And I wait for the page to settle
    Then there should be no failed network responses


  @requires-test-account
  Scenario: Browsing the account pages logged in raises no failed API calls
    Given I start monitoring failed network responses from hosts matching "intapart\.(pub|com)$"
    And I am navigating the page as a "logged in" user
    When I am on the "account" page
    And I wait for the page to settle
    And I am on the "account-profile" page
    And I wait for the page to settle
    And I am on the "account-address-book" page
    And I wait for the page to settle
    And I am on the "account-orders" page
    And I wait for the page to settle
    And I am on the "basket" page
    And I wait for the page to settle
    Then there should be no failed network responses
