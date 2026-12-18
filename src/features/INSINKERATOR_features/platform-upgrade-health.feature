@regression @INSE-843
Feature: Platform upgrade health

  # Added 2026-12-03 for INSE-843 (API PHP 8.2 upgrade, release 2-1-0),
  # ported from the EU suite's IE-463 version. A backend runtime upgrade
  # usually breaks nothing visible: a data call quietly 4xx/5xx-ing while the
  # page renders an empty block. These browse the core journeys and fail on
  # any failed fetch/XHR to the site's own hosts (storefront, API).
  #
  # collect.insinkerator.co.uk (server-side Google Analytics tagging) is
  # ignored: it 403s every hit from the non-production origins (seen on
  # release 2-1-0, 2026-12-03). Analytics, not the API.

  Scenario Outline: The <page> page returns 200 to a direct request
    Then requesting the path "<path>" should return status 200
    Examples:
      | page            | path                            |
      | home            | /                               |
      | shop PLP        | /category/shop                  |
      | accessories PLP | /category/accessories           |
      | product         | /products/evolution-plus-750-ec |
      | search          | /search?q=nickel                |
      | contact         | /contact-us                     |


  # Adding to basket creates a basket through the API (POST /baskets), the
  # first write a shopper makes.
  Scenario: Browsing and adding to basket as a guest raises no failed API calls
    Given I start monitoring failed network responses from hosts matching "insinkerator\.(work|co\.uk)$", ignoring URLs matching "^https://collect\."
    When I am on the "home" page
    And I click on the "Accept cookies" button if present
    And I wait for the page to settle
    And I navigate directly to the path "/category/shop"
    And I wait for the page to settle
    And I navigate directly to the path "/products/evolution-plus-750-ec"
    And I wait for the page to settle
    And I navigate directly to the path "/search?q=nickel"
    And I wait for the page to settle
    And I am on the "sink-flange-pdp" page
    And I click on the "Accept cookies" button if present
    And I click on the "Add to basket" button
    And the "added to basket confirmation" should be displayed
    And I click on the "Continue shopping" button
    And I am on the "basket" page
    And I wait for the page to settle
    Then there should be no failed network responses


  Scenario: Browsing the account pages logged in raises no failed API calls
    Given I start monitoring failed network responses from hosts matching "insinkerator\.(work|co\.uk)$", ignoring URLs matching "^https://collect\."
    And I am on the "home" page
    And I click on the "Accept cookies" button if present
    And I am on the "login" page
    And I click on the "Accept cookies" button if present
    When I fill in the "Email address" input field with the "logged in" user's email
    And I fill in the "Password" input field with the "logged in" user's password
    And I click on the "Sign In" button
    Then I should be redirected to the "account" page
    When I wait for the page to settle
    And I am on the "account-profile" page
    And I wait for the page to settle
    And I am on the "account-address-book" page
    And I wait for the page to settle
    And I am on the "account-orders" page
    And I wait for the page to settle
    And I am on the "basket" page
    And I wait for the page to settle
    Then there should be no failed network responses
