@regression
Feature: Navigation - menu drawer, mobile menu, breadcrumbs and client-side routing

  # Built 2026-12-08 from a live inspection of staging. "Menu" opens a
  # Headless UI dialog. Unlike Services, tier one is mostly plain links
  # (Insights, Partners, Customer Stories, Why Jigsaw24 Media, Events, Meet
  # the Team, Our social responsibilities) with one drill-down, Portfolio,
  # whose panel is testid nav-tier-three (not -two). The drawer's links use
  # different slugs from the navigation bar (/Partners vs /partners-2,
  # /why-jigsaw24-media vs -3, /events 308s to /resources/events); all
  # resolve. "Greg's Testing page" (to 9xb.com) is staging test content and
  # external, so it isn't requested.

  Scenario: The menu drawer opens, drills into Portfolio, goes back and closes
    Given I am on the "home" page
    And I wait for the page to settle
    When I click on the "menu button" link
    Then the "menu drawer" should be displayed
    And the "menu Insights" should be displayed
    And all "menu tier one links" links should resolve without an error
    When I click on the "menu Portfolio" button
    Then the "menu submenu heading" should contain the text "Portfolio"
    And all "menu submenu links" links should resolve without an error
    When I click on the "menu back button" button
    Then the "menu submenu" should not be displayed
    When I click on the "menu close button" button
    Then the "menu drawer" should not be displayed

  Scenario: A menu drawer submenu link navigates to its page
    Given I am on the "home" page
    And I wait for the page to settle
    When I click on the "menu button" link
    And I click on the "menu Portfolio" button
    And I click on the "menu Audio" link
    Then I should be redirected to the "portfolio-page" page
    And the "content page" should be displayed

  Scenario: The mobile menu opens, locks page scrolling and navigates
    Given I am on the "home" page
    And I resize the browser to a "mobile" viewport
    And I wait for the page to settle
    Then page scrolling should not be locked
    When I click on the "mobile menu button" element
    Then the "menu drawer" should be displayed
    And page scrolling should be locked
    When I click on the "menu Insights" link
    Then I should be redirected to the "insights" page

  Scenario Outline: The <page> page shows a breadcrumb whose links resolve
    Given I navigate directly to the path "<path>"
    Then the "breadcrumb" should be displayed
    And the "breadcrumb" should contain the text "Home"
    And all "breadcrumb links" links should resolve without an error

    Examples:
      | page         | path                             |
      | content      | /about/social-responsibilities   |
      | article list | /resources/articles              |
      | resource     | /resource/customer-story-gorilla |

  Scenario: Navigation bar links navigate client-side without a full page reload
    Given I am on the "home" page
    And I wait for the page to settle
    When I mark the current document so a full page reload can be detected
    And I click on the "nav Portfolio" link
    Then I should be redirected to the "portfolio" page
    And the page should not have been fully reloaded since it was marked
    When I click on the "header logo" link
    Then I should be redirected to the "home" page
    And the page should not have been fully reloaded since it was marked
