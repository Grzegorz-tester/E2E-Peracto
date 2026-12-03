@regression
Feature: Mobile shopping

  Background:
    Given I am on the "home" page
    And I resize the browser to a "mobile" viewport
    And I wait for the page to settle

  Scenario: The mobile menu opens and leads to the Parts Finder
    When I click on the "mobile menu button" button
    Then the "mobile menu Parts Finder link" should be displayed
    When I click on the "mobile menu Parts Finder link" link
    Then I should be redirected to the "parts-finder" page
    And the "reg input" should be displayed

  Scenario Outline: The <page> page fits a phone screen without sideways scrolling
    When I navigate directly to the path "<path>"
    And I wait for the page to settle
    Then the page should not scroll horizontally

    Examples:
      | page     | path                           |
      | home     | /                              |
      | category | /category/engine               |
      | product  | /products/r-door-mirror-103535 |
      | basket   | /basket                        |
