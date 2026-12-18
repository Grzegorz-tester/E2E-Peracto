@regression
Feature: Content pages - hubs, content pages, resources and the 404 page

  # Built 2026-12-08 from a live inspection of staging. Hub and child pages
  # are the same Peracto content template, so one of each is checked.
  # Resource listings (/resources/articles, customer-stories, videos,
  # events, whitepapers) share the article-list template; only Articles
  # paginates on staging (2026-12-08).
  #
  # Seen 2026-12-08: /about/social-responsibilities has two relative links
  # without a leading slash ("article/cloud-workflows-..."), which resolve to
  # /about/article/... and 404, and no first-party "/" links at all, so the
  # content page checked is Insights instead (see NOTES.md).

  Scenario Outline: The <page> page renders fully
    Given I navigate directly to the path "<path>"
    Then the "page heading" should be displayed
    And the "content page" should be displayed
    And the "breadcrumb" should be displayed
    And all "content links" links should resolve without an error

    Examples:
      | page                    | path                           |
      | portfolio hub           | /portfolio-3                   |
      | insights                | /insights-2                    |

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
    And the "article" should be displayed

  Scenario: A customer story renders with its image
    Given I am on the "resource" page
    Then the "page heading" should contain the text "Gorilla"
    And the "article" should be displayed
    And the "first article image" image should return a 200 OK response with content-type "image/"

  Scenario Outline: The <listing> listing shows resources
    Given I navigate directly to the path "<path>"
    Then I should be redirected to the "article-list" page
    And the "page heading" should contain the text "<heading>"
    And I should see at least 1 "article cards" displayed

    Examples:
      | listing          | path                        | heading          |
      | customer stories | /resources/customer-stories | Customer Stories |
      | whitepapers      | /resources/whitepapers      | Whitepapers      |

  # The 404 page is a CMS-designed video and "glitch" image with no text
  # (no heading or message, see NOTES.md).
  Scenario: An unknown URL shows the not found page with a 404 status
    Given I navigate directly to the path "/this-page-does-not-exist-velstar"
    Then the "not found image" should be displayed
    And requesting the path "/this-page-does-not-exist-velstar" should return status 404
