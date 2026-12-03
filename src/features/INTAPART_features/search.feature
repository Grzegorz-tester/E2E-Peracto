@regression
Feature: Search

  # IN-45: Benchmarx BEN-389 equivalent (Next 15 ignored the ?q= term).
  # Search is Algolia; the term is shown upper-cased as the page heading.
  # "turbo" matches Porsche 911 Turbo parts by model, so result names don't
  # contain the word itself. A search with no matches shows an enquiry form
  # instead of products (confirmed 2026-11-26).

  @smoke
  Scenario: Searching from the header opens the results for that term
    Given I am on the "home" page
    And I wait for the page to settle
    When I click on the "header search button" button if present
    And I fill in the "header search input" input field with "gearbox"
    And I press Enter in the "header search input" input field
    Then I should be redirected to the "search-results" page
    And the current URL should contain "q=gearbox"
    And the "search heading" should contain the text "GEARBOX"
    And the "product card" should be displayed

  Scenario: Opening and reloading a search URL keeps the search term
    Given I navigate directly to the path "/search?q=turbo"
    Then the "search heading" should contain the text "TURBO"
    And I should see "20" "product card" displayed
    When I reload the page
    Then the "search heading" should contain the text "TURBO"
    And I should see "20" "product card" displayed

  Scenario: A search with no matches shows the enquiry form instead of products
    Given I navigate directly to the path "/search?q=zzzqqq"
    Then the "search heading" should contain the text "ZZZQQQ"
    And the "no results enquiry" should be displayed
    And the "product card" should not be displayed
