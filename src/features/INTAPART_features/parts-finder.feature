@regression
Feature: Parts finder

  # Find Parts stays disabled until a reg is entered. A reg looks the vehicle
  # up (staging API /car-details) and shows "Your Current Vehicle" plus the
  # part categories on the same page (confirmed 2026-11-26).

  @smoke
  Scenario: Entering a reg shows the vehicle and its part categories
    Given I am on the "parts-finder" page
    And I wait for the page to settle
    Then the "Find Parts" should not be enabled
    When I fill in the "reg input" input field with "AB12CDE"
    And I click on the "Find Parts" button
    Then the "current vehicle" should be displayed
    And the "part categories heading" should be displayed
    And a heading with the text "Car Parts" should be displayed

  # Categories link back to /parts-finder?showResults=true with the vehicle
  # kept in the session. AB12CDE (Vauxhall Astra) -> Mirrors listed 5 Astra
  # mirrors on 2026-11-26.
  Scenario: A part category shows only parts for the chosen vehicle, and the vehicle can be changed
    Given I am on the "parts-finder" page
    And I wait for the page to settle
    When I fill in the "reg input" input field with "AB12CDE"
    And I click on the "Find Parts" button
    And I click on the "Mirrors category" link
    Then the current URL should contain "showResults=true"
    And the "product card names" should all contain the text "ASTRA"
    When I click on the "Change Vehicle" link
    Then the "reg input" should be displayed

