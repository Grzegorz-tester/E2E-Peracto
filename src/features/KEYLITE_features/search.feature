@regression
Feature: Search results page

  # CONFIRMED live 2026-09-23: submitting the header search goes to
  # /search?q=<term> (not ?query=, which silently shows All Products),
  # rendering the same product-card grid as the PLP under an
  # "algolia-hits-heading" of 'Showing results for "<term>"'. The header
  # autocomplete dropdown is covered separately in header.feature; this
  # covers the full results page it leads to.

  Background:
    Given I am navigating the page as a "guest" user

  Scenario: Submitting a header search shows a results page of matching products
    Given I am on the "home" page
    And I dismiss the newsletter popup if present
    And I wait for the page to settle
    When I fill in the "header search bar" input field with "blind"
    And I press Enter in the "header search bar" input field
    Then I should be redirected to the "search" page
    And the current URL should contain "q=blind"
    And the "search results heading" should contain the text "blind"
    And the "search result card" should be displayed
    And the "search result name" should contain the text "Blind"
    When I click on the "1st" "search result link" element via JavaScript
    Then I should be redirected to the "pdp" page

  # Reached via the header search. (An older note here said "I navigate
  # directly to the path" URL-encodes the "?"; that was fixed in
  # direct-navigation.ts, see the scenario below.)
  Scenario: A search with no matches shows the no-results guidance
    Given I am on the "home" page
    And I dismiss the newsletter popup if present
    And I wait for the page to settle
    When I fill in the "header search bar" input field with "zzqqxxnotaproduct"
    And I press Enter in the "header search bar" input field
    Then I should be redirected to the "search" page
    Then the "no results message" should contain the text "Sorry, we can't find any results for"
    And the "search result card" should not be displayed

  # KEYL-384 (Next 15 / React 19). Ported from Benchmarx BEN-389 (after the
  # same upgrade, /search?q=<term> ignored the term and listed every product).
  # The scenarios above reach results through the header box; this loads the
  # URL directly and reloads it, and checks every result matches.
  # CONFIRMED 2026-12-02 on staging and production: 'Showing results for
  # "blind"' before and after a reload.
  Scenario: Opening and reloading a search URL keeps the search term
    Given I navigate directly to the path "/search?q=blind"
    And I dismiss the newsletter popup if present
    And I wait for the page to settle
    Then the "search results heading" should contain the text "Showing results for "blind""
    And the "search result names" should all contain the text "blind"
    When I reload the page
    And I wait for the page to settle
    Then the "search results heading" should contain the text "Showing results for "blind""
    And the "search result names" should all contain the text "blind"

