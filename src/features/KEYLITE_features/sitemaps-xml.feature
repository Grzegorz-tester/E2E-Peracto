@regression
Feature: XML sitemaps

  # Added 2026-12-17 (coverage gap fill, ported from InSinkErator EU).
  # sitemap.feature covers the HTML /sitemap page only. The XML files under
  # /sitemaps/ are written by the scheduled sitemap_* tasks (see
  # api-contracts.feature) and are what production's robots.txt points
  # search engines at.
  #
  # Confirmed live 2026-12-17:
  # - Production serves them from the storefront host
  #   (www.keyliteroofwindows.com/sitemaps/*.xml, listed in robots.txt).
  # - Staging's storefront does NOT proxy /sitemaps/ (CloudFront 403 for
  #   every file, even straight after running sitemap_content), but the same
  #   files are on the assets host (assets.keyliteroofwindows.pub). An
  #   environment set-up difference, not a defect, so SITEMAP_BASE_URL in
  #   each env file says where to look.
  # - On staging the <loc>s point at staging pages.

  Scenario Outline: The <sitemap> sitemap is served
    When I GET the site path "{{env.SITEMAP_BASE_URL}}/sitemaps/<sitemap>.xml"
    Then the response status should be 200
    And the response body should contain "<urlset"
    And the response body should contain "<loc>"
    Examples:
      | sitemap        |
      | products       |
      | product_images |
      | categories     |
      | content        |
      | locations      |
      | articles       |


  Scenario Outline: URLs in the <sitemap> sitemap resolve
    When I GET the site path "{{env.SITEMAP_BASE_URL}}/sitemaps/<sitemap>.xml"
    Then 10 URLs sampled from the sitemap response should each return status 200
    Examples:
      | sitemap    |
      | products   |
      | categories |
      | content    |
