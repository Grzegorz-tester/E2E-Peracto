@regression
Feature: Product Listing Page (PLP)

  Scenario: PLP loads with products displayed correctly
    Given I am on the "products" page
    And I dismiss the newsletter popup if present
    Then the "PLP hit count" should be displayed
    And the "PLP product cards" should be displayed
    And the "PLP product card" should be displayed

  Scenario: Clicking a product on the PLP navigates to its own PDP
    Given I am on the "products" page
    And I dismiss the newsletter popup if present
    When I click on the "1st" "PLP view product" element
    Then the current URL should contain "/products/"

  # KEYL-384 (Next 15 / React 19). Ported from Benchmarx BEN-400/401/402
  # (after the same upgrade, sort options went missing, the page size changed
  # and paging was ignored). CONFIRMED 2026-12-02, identical on staging and
  # production: 16 cards per page, 3 sort options (Default, Price - low to
  # high, Price - high to low), and Next swaps in a different page of cards.
  # Paging is client-side with no ?page= in the URL, and a direct ?page=2
  # shows page 1 on both hosts: current behaviour, not asserted.
  # (Replaces the older pagination scenario, which only checked that cards
  # were still displayed after Next, so it passed even if nothing changed.)
  Scenario: The listing shows 16 cards per page, three sort options, and Next shows a different page
    Given I am on the "products" page
    And I dismiss the newsletter popup if present
    And I wait for the page to settle
    Then I should see "16" "PLP product card" displayed
    When I click on the "PLP sort by" element
    Then I should see "3" "sort by option" displayed
    And the "Default sort" should be displayed
    And the "Price low to high" should be displayed
    And the "Price high to low" should be displayed
    When I press the Escape key
    And I remember the text of "PLP product name" as "keylite plp first product on page 1"
    And I click on the "PLP pagination next" element
    Then the "PLP product name" text should not equal the remembered "keylite plp first product on page 1"
    And I should see at least 1 "PLP product card" displayed
