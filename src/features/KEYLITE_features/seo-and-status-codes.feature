@regression
Feature: SEO output and HTTP status codes

  # Added 2026-12-17 (coverage gap fill, ported from Benchmarx BEN-379).
  # Next 15 (KEYL-384) changed how metadata and not-found pages are
  # generated, so every template's head is checked: a title carrying the
  # brand, a meta description, a canonical pointing at the page itself on
  # the host under test, og:title and parseable JSON-LD.
  #
  # Confirmed live 2026-12-17 (staging and production): titles follow
  # "<page> | Keylite Roof Windows"; an unknown path is a real HTTP 404
  # with <meta name="robots" content="noindex">. Content pages (About Us,
  # Contact) print the brand twice ("About Us | Keylite Roof Windows |
  # Keylite Roof Windows"): their CMS SEO title already ends in the brand
  # and the template appends it again. Asserted as the last step so the
  # other head checks still run first.

  Scenario Outline: The <page> template has a complete, self-referencing head
    Given I navigate directly to the path "<path>"
    And I dismiss the newsletter popup if present
    Then the page title should contain "Keylite Roof Windows"
    And the page title should contain "<title>"
    And the "meta description" head tag should have a non-empty "content"
    And the "canonical link" head tag's "href" should match the current URL path
    And the "og title" head tag should have a non-empty "content"
    And the "json-ld" head tag should have a non-empty "text"
    And every JSON-LD block on the page should be valid JSON
    And the page title should not contain "Keylite Roof Windows | Keylite Roof Windows"

    Examples:
      | page             | path                                   | title                 |
      | home             | /                                      | Roof Windows          |
      | PLP              | /category/all                          | Full Product Range    |
      | window PDP       | /products/ray-lux-flat-glass-with-kerb | ray.lux Flat Glass    |
      | blind PDP        | /products/blackout-blinds              | Blackout Blinds       |
      | content page     | /about-us                              | About Us              |
      | contact          | /contact                               | Contact Us            |
      | installer finder | /branches                              | Branches              |


  Scenario Outline: <case> returns HTTP <status>
    Given I am on the "home" page
    Then requesting the path "<path>" should return status <status>

    Examples:
      | case                     | path                                                 | status |
      | The homepage             | /                                                    | 200    |
      | The product listing      | /category/all                                        | 200    |
      | A window PDP             | /products/ray-lux-flat-glass-with-kerb               | 200    |
      | A blind PDP              | /products/blackout-blinds                            | 200    |
      | A search                 | /search?q=blind                                      | 200    |
      | The enquiry form         | /replacing-your-roof-window/replacement-enquiry-form | 200    |
      | An unknown page          | /velstar-page-does-not-exist                         | 404    |


  Scenario: The 404 page is marked noindex
    Given I navigate directly to the path "/velstar-page-does-not-exist"
    Then the "robots meta" should have attribute "content" containing "noindex"


  # Staging must stay out of search engines.
  @not-on-production
  Scenario: robots.txt keeps the non-production host out of search
    Given I am on the "home" page
    Then requesting the path "/robots.txt" should return status 200
    And the response body of the path "/robots.txt" should contain "Disallow: /"


  # Production must point crawlers at its XML sitemaps (see sitemaps-xml.feature).
  @production-only
  Scenario: robots.txt lists the XML sitemaps
    Given I am on the "home" page
    Then requesting the path "/robots.txt" should return status 200
    And the response body of the path "/robots.txt" should contain "Sitemap: https://www.keyliteroofwindows.com/sitemaps/products.xml"
