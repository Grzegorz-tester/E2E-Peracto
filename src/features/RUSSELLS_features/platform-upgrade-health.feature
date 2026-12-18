@regression
Feature: Platform upgrade health (Peracto API)

  # Added 2026-12-10 for RUS-523 (Peracto API 74.0.1 -> 82.0.0, which also
  # moves the API to PHP 8.5, Bref v3 and the provided.al2023 Lambda
  # runtime). Same shape as Intapart's, JTDove's and Insinkerator's. These
  # catch what a runtime or API upgrade breaks without a visibly broken
  # button: a missing page served as 200 ("soft 404"), a protected page no
  # longer redirecting, and a data call quietly 4xx/5xx-ing while the page
  # renders an empty block.
  #
  # Confirmed live 2026-12-10 on staging: unknown page and category URLs
  # return a real 404, but an unknown PRODUCT URL returns 200 with the "Not
  # Found" page (noindex set, HTTP status still 200). That row is expected red
  # until the storefront returns a 404 status; production could not be
  # compared (Cloudflare challenge). /account answers a bare request with a
  # 307, and a guest in the browser lands on /login.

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
      | page            | path                                                           |
      | home            | /                                                              |
      | category        | /category/agriculture-tractor-steering-brakes                  |
      | category page 2 | /category/agriculture-tractor-steering-brakes?page=2           |
      | product         | /products/walterscheid-universal-joint-32-x-76mm-standard-duty |
      | search          | /search?q=bearing                                              |
      | parts finder    | /parts-finder                                                  |
      | depot finder    | /depot-finder                                                  |
      | contact         | /contact-us                                                    |


  Scenario: A guest opening My Account is sent to the login page
    Given I navigate directly to the path "/account"
    Then I should eventually be redirected to the "login" page


  # Every fetch/XHR to the storefront itself (Next.js data and server
  # actions) or the Peracto API (staging-api.russells-parts.work) must
  # succeed while browsing the core shopping pages.
  Scenario: Browsing the core shopping pages raises no failed API calls
    Given I start monitoring failed network responses from hosts matching "russells-?parts\.(work|com)$"
    When I am on the "home" page
    And I wait for the page to settle
    And I navigate directly to the path "/category/agriculture-tractor-steering-brakes"
    And I wait for the page to settle
    And I navigate directly to the path "/products/walterscheid-universal-joint-32-x-76mm-standard-duty"
    And I wait for the page to settle
    And I navigate directly to the path "/search?q=bearing"
    And I wait for the page to settle
    And I am on the "parts-finder" page
    And I wait for the page to settle
    And I am on the "depot-finder" page
    And I wait for the page to settle
    And I am on the "basket" page
    And I wait for the page to settle
    Then there should be no failed network responses


  Scenario: Browsing the account pages logged in raises no failed API calls
    Given I start monitoring failed network responses from hosts matching "russells-?parts\.(work|com)$"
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
