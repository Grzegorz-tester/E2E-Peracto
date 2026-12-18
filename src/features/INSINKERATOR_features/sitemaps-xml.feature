@regression @INSE-843
Feature: XML sitemaps

  # Added 2026-12-03 for INSE-843 (PHP upgrade), ported from EU. The XML sitemaps under
  # /sitemaps/ are written by the scheduled sitemap_* tasks, which run on the
  # upgraded PHP runtime. sitemap-redirects.feature covers the HTML /sitemap
  # page only.
  #
  # Confirmed live 2026-12-03:
  # - robots.txt does not list the sitemaps (staging and release disallow
  #   everything), so the files are requested directly.
  # - Release 2-1-0 serves STAGING's sitemap files (<loc>s point at
  #   staging.insinkerator.work) and its own sitemap tasks are inactive,
  #   so the release's sitemap generation can't be observed from its
  #   storefront. This checks the serving path, not the release's tasks,
  #   and on the release the sampled URLs are staging pages.
  # - UK also has articles and article_images (non-empty on prod).
  # - locations.xml lists only the Velstar Test Location on staging and is
  #   empty on production, so it isn't in the list.

  Scenario Outline: The <sitemap> sitemap is served
    When I GET the site path "/sitemaps/<sitemap>.xml"
    Then the response status should be 200
    And the response body should contain "<urlset"
    And the response body should contain "<loc>"
    Examples:
      | sitemap        |
      | products       |
      | product_images |
      | content        |
      | categories     |
      | articles       |
      | article_images |


  Scenario Outline: URLs in the <sitemap> sitemap resolve
    When I GET the site path "/sitemaps/<sitemap>.xml"
    Then 10 URLs sampled from the sitemap response should each return status 200
    Examples:
      | sitemap    |
      | content    |
      | categories |
      | products   |
