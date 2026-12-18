@regression
Feature: SEO and status codes

  # Canonicals are relative paths ("/category/engine"), which resolve to the
  # current page, so they pass. Meta descriptions are not checked: some pages
  # have none, a known issue the client won't fix (2026-12-07, see NOTES.md).
  # The XML sitemaps are under /sitemaps/ (see sitemaps-xml.feature); the
  # bare /sitemap.xml is a 404 but isn't advertised anywhere, so not a defect.
  Scenario Outline: The <page> page has a title and canonical
    Given I navigate directly to the path "<path>"
    And I wait for the page to settle
    Then the page title should contain "<title>"
    And the "canonical link" head tag's "href" should match the current URL path

    Examples:
      | page     | path                           | title         |
      | home     | /                              | Homepage      |
      | category | /category/engine               | Engine        |
      | product  | /products/r-door-mirror-103535 | R Door Mirror |
