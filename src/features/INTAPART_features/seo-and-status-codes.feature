@regression
Feature: SEO and status codes

  # Canonicals are relative paths ("/category/engine"), which resolve to the
  # current page, so they pass. KNOWN DEFECT (staging, feature-next-15 AND
  # live intapart.com, 2026-11-26): <meta name="description"> is rendered with
  # no content on every page checked, so that step is expected red.
  # /sitemap.xml is 404 on all three hosts too (not asserted, raise first).
  Scenario Outline: The <page> page has a title, canonical and meta description
    Given I navigate directly to the path "<path>"
    And I wait for the page to settle
    Then the page title should contain "<title>"
    And the "canonical link" head tag's "href" should match the current URL path
    And the "meta description" head tag should have a non-empty "content"

    Examples:
      | page     | path                           | title         |
      | home     | /                              | Homepage      |
      | category | /category/engine               | Engine        |
      | product  | /products/r-door-mirror-103535 | R Door Mirror |
