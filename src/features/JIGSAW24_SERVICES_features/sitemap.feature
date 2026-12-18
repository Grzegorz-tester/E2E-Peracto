@smoke @regression
Feature: Sitemaps

  # Built 2026-12-08. robots.txt lists /sitemaps/<type>.xml files. Only the
  # populated ones are checked: categories.xml and locations.xml are empty
  # (no products or branches on this site), and products.xml /
  # product_images.xml are listed in robots.txt but answer 403 (see NOTES.md).

  Scenario Outline: The <sitemap> XML sitemap loads and its URLs resolve
    Given I am on the "home" page
    Then the first 5 URLs in the "/sitemaps/<sitemap>.xml" XML sitemap should resolve without an error

    Examples:
      | sitemap            |
      | content            |
      | articles           |
      | article_categories |

  Scenario: The HTML sitemap page's links resolve
    Given I am on the "home" page
    When I click on the "footer sitemap link" link
    Then I should be redirected to the "sitemap" page
    And the "sitemap" should be displayed
    And the first 20 "sitemap links" links should resolve without an error
