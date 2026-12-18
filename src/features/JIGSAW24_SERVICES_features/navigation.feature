@regression
Feature: Navigation - menu drawer, mobile menu, breadcrumbs and client-side routing

  # Built 2026-12-08 from a live inspection of staging. "Menu" (navigation
  # bar on desktop, brand bar on mobile) opens a Headless UI dialog: tier one
  # is Insights (a link) plus Solutions, Services, Partnerships, Customers and
  # About us, each drilling into a tier-two panel with a back button. Every
  # tier repeats the SHOP PRODUCTS / GET IN TOUCH buttons; GET IN TOUCH is
  # covered (and known red) in global-layout.feature, so it's left out of
  # the tier link checks here.

  Scenario: The menu drawer opens, drills into a submenu, goes back and closes
    Given I am on the "home" page
    And I wait for the page to settle
    When I click on the "menu button" link
    Then the "menu drawer" should be displayed
    And the "menu Insights" should be displayed
    When I click on the "menu Solutions" button
    Then the "menu submenu heading" should contain the text "Solutions"
    And the "menu Cyber security" should be displayed
    When I click on the "menu back button" button
    Then the "menu submenu" should not be displayed
    When I click on the "menu close button" button
    Then the "menu drawer" should not be displayed

  Scenario Outline: The menu drawer's <tier> submenu links open real pages
    Given I am on the "home" page
    And I wait for the page to settle
    When I click on the "menu button" link
    And I click on the "menu <tier>" button
    Then the "menu submenu heading" should contain the text "<tier>"
    And all "menu submenu links" links should resolve without an error

    Examples:
      | tier         |
      | Solutions    |
      | Services     |
      | Partnerships |
      | Customers    |
      | About us     |

  Scenario: A menu drawer submenu link navigates to its page
    Given I am on the "home" page
    And I wait for the page to settle
    When I click on the "menu button" link
    And I click on the "menu Solutions" button
    And I click on the "menu Cyber security" link
    Then I should be redirected to the "solution" page
    And the current URL should contain "/solutions/cyber-security"

  # On a phone the navigation bar is hidden and the brand bar's Menu opens
  # the same drawer, locking page scroll behind it.
  Scenario: The mobile menu opens, locks page scrolling and navigates
    Given I am on the "home" page
    And I resize the browser to a "mobile" viewport
    And I wait for the page to settle
    Then page scrolling should not be locked
    When I click on the "mobile menu button" element
    Then the "menu drawer" should be displayed
    And page scrolling should be locked
    When I click on the "menu Services" button
    Then the "menu submenu heading" should contain the text "Services"
    When I click on the "menu back button" button
    And I click on the "menu Insights" link
    Then I should be redirected to the "insights" page

  Scenario Outline: The <page> page shows a breadcrumb whose links resolve
    Given I navigate directly to the path "<path>"
    Then the "breadcrumb" should be displayed
    And the "breadcrumb" should contain the text "Home"
    And all "breadcrumb links" links should resolve without an error

    Examples:
      | page         | path                                              |
      | content      | /solutions/cyber-security                         |
      | article list | /resources/articles                               |
      | resource     | /resource/providing-ipads-to-care-homes-with-nhsx |

  Scenario: Navigation bar links navigate client-side without a full page reload
    Given I am on the "home" page
    And I wait for the page to settle
    When I mark the current document so a full page reload can be detected
    And I click on the "nav Services" link
    Then I should be redirected to the "services" page
    And the page should not have been fully reloaded since it was marked
    When I click on the "header logo" link
    Then I should be redirected to the "home" page
    And the page should not have been fully reloaded since it was marked
