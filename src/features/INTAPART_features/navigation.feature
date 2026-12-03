@regression
Feature: Navigation

  # IN-45: Benchmarx BEN-394 equivalent. A marker on window survives a
  # client-side navigation but is wiped by a full document load. Confirmed
  # 2026-11-26: every link below is client-side on staging and
  # feature-next-15.
  Scenario: Header, footer and category links navigate client-side without a full page reload
    Given I am on the "home" page
    And I wait for the page to settle
    When I mark the current document so a full page reload can be detected
    And I click on the "Parts Finder nav link" link
    Then I should be redirected to the "parts-finder" page
    And the page should not have been fully reloaded since it was marked
    When I click on the "Export Sales nav link" link
    Then I should be redirected to the "export-sales" page
    And the page should not have been fully reloaded since it was marked
    When I click on the "footer About link" link
    Then I should be redirected to the "about" page
    And the page should not have been fully reloaded since it was marked
    When I click on the "basket button" link
    Then I should be redirected to the "basket" page
    And the page should not have been fully reloaded since it was marked
    When I click on the "header logo" link
    Then I should be redirected to the "home" page
    And the page should not have been fully reloaded since it was marked
