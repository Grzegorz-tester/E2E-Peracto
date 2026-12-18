@regression
Feature: Search results page

  # Built 2026-09-30 from a live inspection of staging. header.feature checks
  # the header search redirects to /search; this checks what the results
  # page actually shows (the query goes in as ?q=).

  Background:
    Given I am on the "home" page
    And I click on the "Allow all cookies" button if present


  Scenario: Searching for a known term lists matching products
    When I fill in the "Search products" input field with "chair"
    And I click on the "magnifier glass" element
    Then I should eventually be redirected to the "search" page
    And the current URL should contain "q=chair"
    And the "product card" should be displayed
    And the "no search results" should not be displayed


  Scenario: A search result opens its PDP
    When I fill in the "Search products" input field with "Vienna Stackable Side Chair"
    And I click on the "magnifier glass" element
    Then I should eventually be redirected to the "search" page
    When I click on the "first product card" element
    Then I should eventually be redirected to the "product" page
    And the "product name" should contain the text "Vienna"


  Scenario: Searching for a nonsense term shows the no-results state
    When I fill in the "Search products" input field with "zzzxxqqnotathing"
    And I click on the "magnifier glass" element
    Then I should eventually be redirected to the "search" page
    And the "no search results" should be displayed
    And the "product card" should not be displayed


  # Smoke case 24 (AN-2026-11-19.json): searching by SKU finds that product
  # first (confirmed live 2026-11-19: ATFUOF1104 is the top hit of 162).
  # AT-202 (release 2.9.0, staging 2026-12-14) made "Newest" the default sort
  # on search results too, which orders by date, not relevance (Remind 3730
  # came first). Relevance is "Favourites", so the scenario picks it before
  # checking the top hit. Prod still defaults to Favourites until 2.9.0 ships
  # there; picking it explicitly works on both. Unlike the category PLPs, the
  # search page never puts the sort in the URL (prod too, checked 2026-12-15).
  Scenario: Searching by SKU lists that product first, and it opens its PDP
    When I fill in the "Search products" input field with "ATFUOF1104"
    And I click on the "magnifier glass" element
    Then I should eventually be redirected to the "search" page
    When I select the "Sort By: Favourites" option from the "Sort By" listbox
    Then the "first product name" should contain the text "Vienna Stackable Side Chair"
    When I click on the "first product card" element
    Then I should eventually be redirected to the "product" page
    And the "product name" should contain the text "Vienna Stackable Side Chair"


  # AT-201 (Next.js 16.4.3): the scenarios above always search by typing.
  # After the same kind of upgrade Benchmarx's /search ignored ?q= on a direct
  # load, so this opens the URL directly, reloads it, and checks every result
  # still matches. CONFIRMED 2026-12-03 on staging: 'Showing results for
  # "chair"', all 20 first-page names contain "chair".
  # AT-202 (2026-12-14): the default sort is now "Newest", which lists every
  # match by date (a "Dublin Dual pendant" came first), so relevance
  # ("Favourites") is picked from the dropdown after each load. The search
  # page ignores ?sortBy= and doesn't keep the sort across a reload (prod too,
  # checked 2026-12-15), so it is picked again after the reload.
  @AT-201
  Scenario: Opening and reloading a search URL keeps the search term
    Given I navigate directly to the path "/search?q=chair"
    And I wait for the page to settle
    Then the "page title" should contain the text "Showing results for "chair""
    When I select the "Sort By: Favourites" option from the "Sort By" listbox
    Then the "product card names" should all contain the text "chair"
    When I reload the page
    And I wait for the page to settle
    Then the "page title" should contain the text "Showing results for "chair""
    When I select the "Sort By: Favourites" option from the "Sort By" listbox
    Then the "product card names" should all contain the text "chair"
