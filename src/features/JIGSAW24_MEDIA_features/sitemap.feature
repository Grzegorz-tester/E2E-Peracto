@smoke @regression
Feature: Sitemaps

  # Built 2026-12-08. robots.txt lists four /sitemaps/<type>.xml files
  # (article_images.xml repeats the articles' URLs, so it isn't checked).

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
