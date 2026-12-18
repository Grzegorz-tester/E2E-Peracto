@regression
Feature: Shopping - PDP details, PLP price sorting, search and basket

  # Built 2026-12-16 from a live walk-through of staging. Nothing here places
  # an order; the basket scenario empties the basket it used.

  Scenario: The PDP quantity follows the product's minimum and pack size
    Given I am navigating the page as a "logged in" user
    And I am on the "cable-pdp" page
    And I click on the "Accept cookies" button if present
    # The cable is sold in 100 m drums: minimum 100, steps of 100. A value
    # typed outside that is corrected when the field loses focus.
    Then the "PDP quantity input" should equal the value "100"
    When I fill in the "PDP quantity input" input field with "50"
    And I click on the "page title" element
    Then the "PDP quantity input" should equal the value "100"
    When I fill in the "PDP quantity input" input field with "150"
    And I click on the "page title" element
    Then the "PDP quantity input" should equal the value "200"

  Scenario: The PDP's Payments and Delivery and Returns tabs show their information
    Given I am navigating the page as a "logged in" user
    And I am on the "cable-pdp" page
    And I click on the "Accept cookies" button if present
    Then the "PDP tabs" should contain the text "Payment Terms"
    When I click on the "DELIVERY AND RETURNS tab" element
    Then the "PDP tabs" should contain the text "Deliveries"

  Scenario: Choosing a branch on the PDP lists branch stock for collection
    Given I am navigating the page as a "logged in" user
    And I am on the "cable-pdp" page
    And I click on the "Accept cookies" button if present
    # A click before hydration does nothing (no modal) on a cold first load.
    And I wait for the page to settle
    When I click on the "Choose branch" element
    Then the "modal" should contain the text "Check Stock In Our Branches"
    And the "modal" should contain the text "Stock"

  # FOUND 2026-12-16 (staging): Price - Low to High puts "From GBP 463.74"
  # (HP2000R-DX air curtain, the only early card with a GBP 50 deposit note)
  # before "From GBP 291.60", so ascending is expected red until that card
  # sorts by its displayed price. High to Low was correct. Both pass on
  # production, so it looks like staging data for that one product.
  Scenario Outline: Sorting a PLP by <sort> orders the products by <direction> price
    Given I am on the "air-conditioning-plp" page
    And I click on the "Accept cookies" button if present
    # The Sort by control is a custom dropdown (no combobox role), so it is
    # opened and picked with plain clicks. Clicked before hydration it doesn't
    # open (seen on prod 2026-12-17, 1 in 3 cold loads), so settle first.
    And I wait for the page to settle
    When I click on the "Sort by dropdown" element
    And I click on the "<sort> option" element
    And I wait for the page to settle
    Then the "product card prices" prices should be sorted in "<direction>" order
    Examples:
      | sort                | direction  |
      | Price - Low to High | ascending  |
      | Price - High to Low | descending |

  Scenario: Search suggests products while typing, and an unknown term shows no results
    Given I am on the "home" page
    And I click on the "Accept cookies" button if present
    When I fill in the "Search products" input field with "MSZ"
    And I wait for the search results to update
    Then the "search results" should contain the text "MSZ"
    When I navigate directly to the path "/search?q=velstarnosuchproduct"
    Then the "search results container" should contain the text "Sorry, no results could be found for this search query."

  # Uses the plain trade account so the shared staff basket isn't touched.
  @not-on-production
  Scenario: A guest's basket is kept after signing in
    Given I am on the "chemicals-plp" page
    And I click on the "Accept cookies" button if present
    When I remember the text of "product name" as "guest basket item"
    And I slowly click on the "Add to basket" button
    And I wait for the basket update to complete
    And I am navigating the page as a "plain trade" user
    And I am on the "basket" page
    Then the "basket page content" should contain the remembered "guest basket item"
    When I click on the "remove item button" button
    Then the "no items message" should be displayed
