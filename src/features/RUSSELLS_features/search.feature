@regression
Feature: Header search

  # Unlike Insinkerator's search DRAWER (opened by an icon), Russells'
  # desktop search is a plain, always-visible Algolia autocomplete input in
  # the header.

  @smoke
  Scenario: User can search live from the header and reach the results page
    Given I am on the "home" page
    And I click on the "Accept cookies" button if present
    When I fill in the "Search bar" input field with "bearing"
    And I wait for the search results to update
    Then the "search hit product name" should all contain the text "bearing"

    When I press Enter in the "Search bar" input field
    Then I should be redirected to the "search" page
    And the "hits heading" should be displayed
    And the "product card" should be displayed


  # Added 2026-12-10 for RUS-523: Peracto 79.3.0 (PER3-155) changed how the
  # Algolia objectID is mapped. A search hit must still lead to the same
  # product's own page. Agripak German Shaft Bearings is product 111319 on
  # staging. A full create/delete Algolia sync scenario (as on JTDove) isn't
  # possible here: Russells doesn't index a product on save, and the Product
  # Indexer task is inactive and returns 500 when run (see admin NOTES.md).
  Scenario: Searching by SKU leads to that product's own page
    Given I am on the "home" page
    And I click on the "Accept cookies" button if present
    When I fill in the "Search bar" input field with "SX-S.10812"
    And I wait for the search results to update
    Then the "search hit product name" should contain the text "German Shaft Bearings"
    When I click on the "1st" "search result" element
    Then I should be redirected to the "products" page
    And the "product SKU" should contain the text "SX-S.10812"
    And the "product name" should contain the text "German Shaft Bearings"
