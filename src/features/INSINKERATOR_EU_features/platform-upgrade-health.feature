@regression @IE-463
Feature: Platform upgrade health

  # Added 2026-12-03 for IE-463 (PHP upgrade, release 1-2-0), ported from
  # HIB-179. A backend runtime upgrade usually breaks nothing visible: a data
  # call quietly 4xx/5xx-ing while the page renders an empty block. These
  # browse the core journeys and fail on any failed fetch/XHR to the site's
  # own hosts (storefront, API). Console errors per template are already
  # covered by global-layout.feature, so they're not repeated here.
  #
  # France, not Portugal: France is the ecommerce market on staging, release
  # and production (see basket-interactions.feature).

  Scenario Outline: The <page> page returns 200 to a direct request
    Then requesting the path "<path>" should return status 200
    Examples:
      | page            | path                            |
      | home            | /                               |
      | shop PLP        | /category/shop                  |
      | accessories PLP | /category/accessories           |
      | product         | /products/evolution-plus-750-ec |
      | search          | /search?q=nickel                |
      | warranty finder | /warranty-finder                |
      | contact         | /contact-us                     |


  # Adding to basket creates a basket through the API (POST /baskets), the
  # first write a shopper makes.
  Scenario: Browsing and adding to basket as a guest raises no failed API calls
    Given I start monitoring failed network responses from hosts matching "insinkerator(-eu\.work|\.eu)$"
    When I am on the "home" page
    And I click on the "Accept cookies" button if present
    And I click on the "Select France" button if present
    And I wait for the page to settle
    And I navigate directly to the path "/category/shop"
    And I wait for the page to settle
    And I navigate directly to the path "/products/evolution-plus-750-ec"
    And I wait for the page to settle
    And I navigate directly to the path "/search?q=nickel"
    And I wait for the page to settle
    And I am on the "sink-flange-pdp" page
    And I click precisely on the "Add to basket" button, dismissing the "Accept cookies" if it interferes
    And the "added to basket confirmation" should be displayed
    And I click precisely on the "Continue shopping" button, dismissing the "Accept cookies" if it interferes
    And I am on the "basket" page
    And I wait for the page to settle
    Then there should be no failed network responses


  Scenario: Browsing the account pages logged in raises no failed API calls
    Given I start monitoring failed network responses from hosts matching "insinkerator(-eu\.work|\.eu)$"
    And I am on the "home" page
    And I click on the "Accept cookies" button if present
    And I click on the "Select France" button if present
    And I am on the "login" page
    When I fill in the "Email address" input field with the "logged in" user's email
    And I fill in the "Password" input field with the "logged in" user's password
    And I click precisely on the "Sign In" button, dismissing the "Accept cookies" if it interferes
    Then I should be redirected to the login success page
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
