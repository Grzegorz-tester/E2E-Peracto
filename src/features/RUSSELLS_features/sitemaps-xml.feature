@regression
Feature: XML sitemaps

  # Added 2026-12-10 for RUS-523 (Peracto API 74.0.1 -> 82.0.0). Its
  # acceptance criteria include RUS-502: sitemap XML files must be served
  # with an XML Content-Type. Peracto 79.3.0 (PER3-265) fixed the content
  # type objects are written to S3 with.
  #
  # Confirmed live 2026-12-10: staging (upgraded) serves every sitemap as
  # application/xml; production (not upgraded yet) still serves them as
  # application/x-www-form-urlencoded, so the content-type rows below are the
  # RUS-502 check and are expected to fail on production until it is deployed.
  #
  # robots.txt advertises eight sitemaps under /sitemaps/ (/sitemap.xml is a
  # plain 404). products.xml is a sitemap index (products-1.xml, ...).
  # article_categories.xml is served but is an empty <urlset/> on staging
  # (the storefront's /sitemap/article_categories page is the RUS-474 one),
  # so it is checked for its content type only.

  Scenario: robots.txt points crawlers at the XML sitemaps
    When I GET the site path "/robots.txt"
    Then the response status should be 200
    And the response body should contain "/sitemaps/products.xml"
    And the response body should contain "/sitemaps/categories.xml"
    And the response body should contain "/sitemaps/content.xml"
    And the response body should contain "/sitemaps/locations.xml"


  Scenario Outline: The <sitemap> sitemap is served as XML (RUS-502)
    When I GET the site path "/sitemaps/<sitemap>.xml"
    Then the response status should be 200
    And the response content-type should contain "xml"
    And the response body should contain "<?xml"
    Examples:
      | sitemap            |
      | products           |
      | products-1         |
      | categories         |
      | content            |
      | locations          |
      | articles           |
      | article_images     |
      | product_images     |
      | article_categories |

  # No "URLs in the sitemap resolve" sampling here (removed 2026-12-11):
  # sitemap-redirects.feature already opens a real URL from every sitemap
  # category, and the extra 20 page requests straight after it coincided with
  # the site firewall blocking the runner for the rest of the 2026-12-11 run.
