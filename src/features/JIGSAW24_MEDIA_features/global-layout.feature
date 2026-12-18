@regression
Feature: Global layout - header, navigation bar and footer

  # Built 2026-12-08 from a live inspection of staging.jigsaw24media.pub.
  # Same Peracto Next.js front end as Jigsaw24 Services (same testids), but
  # its own content: utility bar (Jigsaw24 / Store), brand bar (Menu, logo,
  # search, Get in Touch) and a navigation bar of five pages whose staging
  # slugs carry CMS suffixes (/insights-2, /portfolio-3, /partners-2,
  # /why-jigsaw24-media-3). Unlike Services, the newsletter is a real form.
  #
  # CONFIRMED 2026-12-08 (expected red): the footer links to two staging
  # test pages, "SE4May2023" (/se4may2023, a "Test Page") and "SE test"
  # (/resources/se-test-4may, a 404). Test content to remove from the
  # footer menu, not a front-end defect.

  @smoke
  Scenario: The header shows the logo, search, navigation and Get in Touch
    Given I am on the "home" page
    Then the "header logo" should be displayed
    And the "header search input" should be displayed
    And the "Get in Touch button" should be displayed
    And the "Jigsaw24 link" should have attribute "href" containing "jigsaw24.com"
    And the "Store link" should have attribute "href" containing "store.jigsaw24.com"
    And all "header links" links should resolve without an error

  Scenario Outline: The navigation bar's "<link>" opens the <page> page
    Given I am on the "home" page
    And I wait for the page to settle
    When I click on the "<link>" link
    Then I should be redirected to the "<page>" page
    And the "breadcrumb" should be displayed

    Examples:
      | link                   | page               |
      | nav Insights           | insights           |
      | nav Portfolio          | portfolio          |
      | nav Customer Stories   | article-list       |
      | nav Partners           | partners           |
      | nav Why Jigsaw24 Media | why-jigsaw24-media |

  Scenario: The header "Get in Touch" button opens the contact page
    Given I am on the "home" page
    And I wait for the page to settle
    When I click on the "Get in Touch button" link
    Then I should be redirected to the "contact-us" page
    And the "enquiry form" should be displayed

  Scenario: The header logo returns to the homepage
    Given I am on the "portfolio" page
    And I wait for the page to settle
    When I click on the "header logo" link
    Then I should be redirected to the "home" page

  # Expected red on staging: see the header comment (SE test page 404).
  @smoke
  Scenario: The footer's links resolve
    Given I am on the "home" page
    Then the "footer" should be displayed
    And all "footer links" links should resolve without an error
    And the "footer social links" should be displayed
    And the "footer company details" should contain the text "Registered Company No."
    And the "footer sitemap link" should be displayed

  # Pardot (pi.pardot.com/analytics) answers the staging domain with "This
  # content isn't available..." instead of JavaScript, which logs "Unexpected
  # identifier 'content'" on every page. Third-party tracking refusing the
  # staging host, not a site defect: blocked via BLOCK_REQUEST_HOSTS
  # (2026-12-08).
  Scenario Outline: The <page> template loads without unexpected console errors
    Given I start monitoring console errors, ignoring messages matching "Failed to load resource|googletagmanager|google-analytics|hotjar|linkedin|clarity|sppopups|salesforce|pardot|wistia|brightcove|vimeo|Third-party cookie|Permissions policy"
    And I navigate directly to the path "<path>"
    And I wait for the page to settle
    Then there should be no unexpected console errors

    Examples:
      | page         | path                             |
      | home         | /                                |
      | hub          | /portfolio-3                     |
      | content      | /about/social-responsibilities   |
      | article list | /resources/articles              |
      | resource     | /resource/customer-story-gorilla |
      | contact      | /contact                         |
      | search       | /search?q=apple                  |
      | sitemap      | /sitemap                         |
      | 404          | /this-page-does-not-exist-velstar |
