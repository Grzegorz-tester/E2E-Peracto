@regression
Feature: XML sitemaps

  # Added 2026-12-04 (gap fill). The XML sitemaps live under /sitemaps/, not
  # /sitemap.xml (that one is a plain 404 and isn't advertised anywhere).
  # robots.txt lists five of them; they are written by the scheduled
  # sitemap_* / batch_products_sitemap tasks and served from the assets
  # bucket via a 307. products.xml is a sitemap index (35 files of 1,000
  # products on staging), so the URL sample reads its first child file.
  #
  # Confirmed live 2026-12-04 on staging, feature-next-15 and intapart.com.
  # Release serves the shared staging files, so its <loc>s are staging URLs.
  #
  # article_categories.xml is listed in robots.txt but never generated (307,
  # then 404). Known issue the client won't fix (2026-12-07), so not tested.

  Scenario: robots.txt points crawlers at the XML sitemaps
    When I GET the site path "/robots.txt"
    Then the response status should be 200
    And the response body should contain "/sitemaps/products.xml"
    And the response body should contain "/sitemaps/categories.xml"
    And the response body should contain "/sitemaps/content.xml"


  Scenario Outline: The <sitemap> sitemap advertised in robots.txt is served
    When I GET the site path "/sitemaps/<sitemap>.xml"
    Then the response status should be 200
    And the response body should contain "<loc>"
    Examples:
      | sitemap            |
      | products           |
      | categories         |
      | content            |

    # Live has no articles (admin list empty, 0 article categories, checked
    # 2026-12-14), so live's articles.xml is a valid but empty <urlset/>.
    # Excluded on INTAPART_PROD via @requires-articles; staging has articles.
    @requires-articles
    Examples:
      | sitemap            |
      | articles           |


  Scenario Outline: URLs in the <sitemap> sitemap resolve
    When I GET the site path "/sitemaps/<sitemap>.xml"
    Then 10 URLs sampled from the sitemap response should each return status 200
    Examples:
      | sitemap    |
      | products-1 |
      | categories |
      | content    |
