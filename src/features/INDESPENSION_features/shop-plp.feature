@regression
Feature: Shop PLP

  # Full rewrite - the previous version navigated to "bathroom-cabinets"/
  # "bathroom-mirrors", neither of which exists in this project's
  # pages.json (confirmed live: it crashed with a TypeError reading
  # `.route` of undefined) - pure HIB leftovers. "Used Trailers" is the one
  # category confirmed live to be a real, directly filterable/sortable
  # Algolia PLP (the other nav hubs - Trailers, Trailer Parts, Towbars -
  # are landing pages with sub-category tiles, not product grids). No
  # facet/filter control was found on this category (confirmed live), so
  # this covers sorting only.

  Background:
    Given I am on the "used-trailers" page

  Scenario: Sorting by price changes the listing order
    When I remember the text of "first product name" as "used trailers first product before sort"
    # CONFIRMED LIVE: clicking "Sort By" before the PLP's own background
    # network activity (Algolia personalization/recommendation calls)
    # settles intermittently closes the dropdown moments after it opens -
    # not a stale selector, reproduced directly via the DOM (aria-expanded
    # flips back to false with 0 rendered options). Settling first made it
    # open reliably across repeated live trials.
    And I wait for the page to settle
    And I click on the "Sort By" dropdown
    And I click on the "Price low to high" element
    Then the "first product name" text should not equal the remembered "used trailers first product before sort"

  # IND-831 (Next 15.5.28 / React 19). Ported from Benchmarx BEN-400/401/402
  # (after the same upgrade, sort options went missing, the batch size changed
  # and URL-driven paging was ignored). CONFIRMED 2026-12-02, identical on
  # staging (upgraded) and production (not yet): 15 cards per batch, 3 sort
  # options (Default, Price - low to high, Price - high to low), and Load More
  # appends the next batch in place (21 of 21 on staging, 29 of 29 on prod).
  # The chosen sort is not kept in the URL on either host, so a reload going
  # back to Default is current behaviour, not a regression: not asserted.
  # Production's Used Trailers also has a facet filter that staging lacks;
  # staging had none in August either (before the upgrade), so it is an
  # environment config difference and is not tested here.
  Scenario: The listing shows 15 cards per batch, three sort options, and Load More appends the next batch
    When I wait for the page to settle
    Then I should see "15" "product card" displayed
    When I click on the "Sort By" dropdown
    Then I should see "3" "sort by option" displayed
    And the "Default sort" should be displayed
    And the "Price low to high" should be displayed
    And the "Price high to low" should be displayed
    When I click on the "Price low to high" element
    And I wait for the page to settle
    And I remember the text of "current items count" as "used trailers items shown before load more"
    And I click on the "load more button" button
    Then the "current items count" text should not equal the remembered "used trailers items shown before load more"
    And I should see at least 16 "product card" displayed
