@regression
Feature: Category PLP

  # IN-45: Benchmarx BEN-393 (pagination stuck on page 1), BEN-400 (sort
  # options), BEN-401 (products per page) and BEN-402 (filters cleared on
  # closing the mobile drawer) equivalents. Confirmed 2026-11-26 on staging
  # and feature-next-15: 20 products per page, 2 sort options (Price - Low
  # to High / High to Low), page and sort kept in the URL (?page=2,
  # sortOrder=priceAscending), Make/Model filters in a "Filters" drawer at
  # every width, and an Inc./Exc. VAT toggle that re-prices the cards
  # client-side (£1200 Inc. VAT -> £1000 Exc. VAT).

  Background:
    Given I am on the "category-plp" page
    And I wait for the page to settle

  @smoke
  Scenario: The category lists 20 products and offers both price sorts
    Then I should see "20" "product card" displayed
    When I click on the "Sort By" element
    Then I should see "2" "sort options" displayed
    And the "sort panel" should contain the text "Price - Low to High"
    And the "sort panel" should contain the text "Price - High to Low"
    When I click on the "Price - Low to High" element
    Then the current URL should contain "sortOrder=priceAscending"
    And the "product card prices" prices should be sorted in "ascending" order
    When I click on the "Sort By" element
    And I click on the "Price - High to Low" element
    Then the current URL should contain "sortOrder=priceDescending"
    And the "product card prices" prices should be sorted in "descending" order

  Scenario: Page 2 shows different products and survives a reload
    When I remember the text of "product card names" as "page 1 first product"
    And I click on the "page 2 button" button
    Then the current URL should contain "page=2"
    And the "product card names" text should not equal the remembered "page 1 first product"
    When I remember the text of "product card names" as "page 2 first product"
    And I reload the page
    Then the current URL should contain "page=2"
    And the "product card names" text should equal the remembered "page 2 first product"

  Scenario: On mobile, a Make filter stays applied after closing the Filters drawer
    When I resize the browser to a "mobile" viewport
    And I click on the "Filters" button
    Then the "filter panel" should be on screen
    When I click on the "BMW make filter" button
    Then the current URL should contain "BMW"
    When I click on the "Close panel" button
    # The drawer slides off-screen (translateX) rather than hiding.
    Then the "filter panel" should not be on screen
    And the current URL should contain "BMW"
    And the "product card names" should all contain the text "BMW"

  Scenario: The VAT toggle re-prices the listing without a reload
    When I remember the text of "first product card price" as "inc vat price"
    And I mark the current document so a full page reload can be detected
    And I click on the "VAT toggle" element
    Then the "first product card VAT label" should contain the text "EXC"
    And the "first product card price" text should not equal the remembered "inc vat price"
    And the page should not have been fully reloaded since it was marked

  # Filters are kept in the URL (refinementList[attributes.make][0]=BMW).
  Scenario: A filter survives a reload and Clear all removes it
    When I click on the "Filters" button
    And I click on the "BMW make filter" button
    Then the current URL should contain "BMW"
    When I reload the page
    Then the current URL should contain "BMW"
    And the "product card names" should all contain the text "BMW"
    When I click on the "Filters" button
    And I click on the "Clear all" button
    Then the current URL should not contain "BMW"

