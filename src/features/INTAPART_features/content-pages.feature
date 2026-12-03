@regression
Feature: Content pages

  # KNOWN DEFECT, expected red everywhere: /parts-by-category and
  # /parts-by-brand (both main-nav items) render only "Application error: a
  # client-side exception has occurred" on staging, feature-next-15 AND live
  # intapart.com (confirmed 2026-12-01). Their titles below are the nav link
  # names, not yet seen on a working page: re-check once the pages are fixed.
  Scenario Outline: The <page> page loads with its content
    Given I navigate directly to the path "<path>"
    And I wait for the page to settle
    Then the "application error" should not be displayed
    And the page title should contain "<title>"
    And the "page heading" should be displayed

    Examples:
      | page              | path               | title             |
      | about             | /about             | About             |
      | export sales      | /export-sales      | Export Sales      |
      | sell your vehicle | /sell-your-vehicle | Sell Your Vehicle |
      | delivery          | /delivery-details  | Delivery          |
      | contact           | /contact           | Contact           |
      | parts by category | /parts-by-category | Parts by Category |
      | parts by brand    | /parts-by-brand    | Parts by Brand    |

  Scenario: Every footer link opens a working page
    Given I am on the "home" page
    And I wait for the page to settle
    Then all "footer links" links should resolve without an error
