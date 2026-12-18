@regression
Feature: Content pages - hubs, content pages, resources and the 404 page

  # Built 2026-12-08 from a live inspection of staging. Hub pages
  # (Solutions, Services, Partnerships, Customers, Insights) and their child
  # pages are the same Peracto content template, so one hub and one child
  # page are checked. Resource listings (/resources/articles,
  # customer-stories, videos, events, market-view) share the article-list
  # template; Articles has 21 pages of 12 on staging (2026-12-08).

  Scenario Outline: The <page> page renders fully
    Given I navigate directly to the path "<path>"
    Then the "page heading" should be displayed
    And the "content page" should be displayed
    And the "breadcrumb" should be displayed
    And all "content links" links should resolve without an error

    Examples:
      | page            | path                      |
      | solutions hub   | /solutions                |
      | cyber security  | /solutions/cyber-security |

  Scenario: The articles listing shows a page of articles and its next page shows different ones
    Given I am on the "article-list" page
    Then the "page heading" should contain the text "Articles"
    And I should see "12" "article cards" displayed
    And the "pagination text" should contain the text "1 of"
    When I remember the text of "first article card title" as "page 1 first article"
    And I click on the "pagination next" button
    Then the current URL should contain "page=2"
    And the "pagination text" should contain the text "2 of"
    And the "first article card title" text should not equal the remembered "page 1 first article"

  Scenario: An article card opens its resource page
    Given I am on the "article-list" page
    And I wait for the page to settle
    When I remember the text of "first article card title" as "article title"
    And I click on the "first article card title" link
    Then I should be redirected to the "resource" page
    And the "page heading" should contain the remembered "article title"

  Scenario: A resource page renders with its image and its first-party links resolve
    Given I am on the "resource" page
    Then the "page heading" should contain the text "Providing iPad to care homes with NHSX"
    And the "article" should be displayed
    And the "first article image" image should return a 200 OK response with content-type "image/"
    And all "article links" links should resolve without an error

  Scenario Outline: The <listing> listing shows resources
    Given I navigate directly to the path "<path>"
    Then I should be redirected to the "article-list" page
    And the "page heading" should contain the text "<heading>"
    And I should see at least 1 "article cards" displayed

    Examples:
      | listing          | path                        | heading          |
      | customer stories | /resources/customer-stories | Customer Stories |
      | events           | /resources/events           | Events           |

  Scenario: An unknown URL shows the not found page with a 404 status
    Given I navigate directly to the path "/this-page-does-not-exist-velstar"
    Then the "not found heading" should be displayed
    And the "not found home link" should be displayed
    And requesting the path "/this-page-does-not-exist-velstar" should return status 404
