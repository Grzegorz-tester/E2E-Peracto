@regression
Feature: Platform upgrade health

  # Added 2026-12-17 (coverage gap fill, ported from InSinkErator EU IE-463 /
  # HIB-179). A backend or runtime upgrade (KEYL-355: Peracto API 79.1 /
  # Symfony 7.4 / PHP 8.4) usually breaks nothing visible: a data call
  # quietly 4xx/5xx-ing while the page renders an empty block. These walk
  # the core journeys, including the first writes a shopper makes, and fail
  # on any failed fetch/XHR to Keylite's own hosts (storefront and API).
  # Page-by-page loads are already covered by global-layout.feature; these
  # add the write (add to basket) and the logged-in account pages.

  Scenario: Browsing and adding a window to the basket as a guest raises no failed API calls
    Given I start monitoring failed network responses from hosts matching "keyliteroofwindows\.(pub|com)$"
    And I am navigating the page as a "guest" user
    When I am on the "home" page
    And I dismiss the newsletter popup if present
    And I wait for the page to settle
    And I navigate directly to the path "/category/all"
    And I wait for the page to settle
    And I navigate directly to the path "/search?q=blind"
    And I wait for the page to settle
    And I navigate directly to the path "/products/ray-lux-flat-glass-with-kerb"
    And I dismiss the newsletter popup if present
    And I click on the "1st" "variant lozenge options" element
    And the "Add to basket" should be enabled
    And I click on the "Add to basket" button
    And I wait for the basket update to complete
    And I am on the "basket" page
    And I wait for the page to settle
    Then the "basket item" should be displayed
    And there should be no failed network responses


  Scenario: Browsing the account pages logged in raises no failed API calls
    Given I start monitoring failed network responses from hosts matching "keyliteroofwindows\.(pub|com)$"
    And I am navigating the page as a "logged in" user
    When I am on the "account" page
    And I dismiss the newsletter popup if present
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
