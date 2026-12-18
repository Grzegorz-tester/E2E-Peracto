@regression
Feature: Content pages

  # /parts-by-category and /parts-by-brand are deliberately not tested: both
  # crash ("Application error") everywhere and the client has chosen not to
  # fix them (2026-12-07). See config/INTAPART_config/NOTES.md.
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

  Scenario: Every footer link opens a working page
    Given I am on the "home" page
    And I wait for the page to settle
    Then all "footer links" links should resolve without an error
