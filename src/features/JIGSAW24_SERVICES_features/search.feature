@regression
Feature: Header search

  # Built 2026-12-08 from a live inspection of staging. The header search
  # queries the Algolia index staging_j24_services_content: typing shows
  # "Content" suggestions, Enter goes to /search?q=<term>&s=1 (the
  # "search-page" template). The staging index is sparse (e.g. "security"
  # finds nothing despite the Cyber security page, 2026-12-08), so the
  # scenarios use "apple", which finds the article "Compatibility: the key
  # to great user experience", and only check the result matches the term.

  @smoke
  Scenario: Pressing Enter in the header search lists results for the term
    Given I am on the "home" page
    And I wait for the page to settle
    When I fill in the "header search input" input field with "apple"
    Then the "first search suggestion" should contain the text "Compatibility"
    When I press Enter in the "header search input" input field
    Then I should be redirected to the "search" page
    And the current URL should contain "q=apple"
    And the "search results heading" should contain the text "Search results for"
    And the "search results heading" should contain the text "apple"
    And the "first search result title" should contain the text "Compatibility"

  Scenario: Clicking a search result opens its resource page
    Given I navigate directly to the path "/search?q=apple"
    And I wait for the page to settle
    When I click on the "first search result" link
    Then I should be redirected to the "resource" page
    And the "page heading" should contain the text "Compatibility"

  Scenario: Clicking the search icon gives the same results as Enter
    Given I am on the "home" page
    And I wait for the page to settle
    When I fill in the "header search input" input field with "apple"
    Then the "first search suggestion" should contain the text "Compatibility"
    When I click on the "header search button" button
    Then I should be redirected to the "search" page
    And the "search results heading" should contain the text "apple"

  Scenario: A search with no matches shows the no-results message
    Given I navigate directly to the path "/search?q=zzzqqqvelstar"
    Then the "search results heading" should contain the text "zzzqqqvelstar"
    And the "no results message" should be displayed

  Scenario Outline: Searching for <case> is handled safely
    Given I start monitoring console errors, ignoring messages matching "Failed to load resource|googletagmanager|google-analytics|hotjar|linkedin|clarity|sppopups"
    And I navigate directly to the path "/search?q=<query>"
    And I wait for the page to settle
    Then the "search results heading" should be displayed
    And the "search results heading" should not contain the text "Application error"
    And there should be no unexpected console errors

    Examples:
      | case          | query                               |
      | an apostrophe | o%27neill                           |
      | an ampersand  | black%20%26%20white                 |
      | a script tag  | %3Cscript%3Ealert(1)%3C%2Fscript%3E |
