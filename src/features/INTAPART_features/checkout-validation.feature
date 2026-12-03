@regression
Feature: Checkout validation

  Background:
    Given I am on the "pdp" page
    And I wait for the page to settle
    When I fill in the "vehicle reg input" input field with "AB12CDE"
    And I click on the "Check" button
    Then the "Add to basket" should be enabled
    When I click on the "Add to basket" button
    And I click on the "popup Checkout" button
    And I click on the "Checkout Securely" button
    Then I should be redirected to the "checkout" page
    When I click on the "Guest checkout" element
    And I fill in the "guest email" input field with a unique guest email
    And I click on the "Continue as guest" button
    And I click on the "Delivery" element
    And I click on the "Continue" button

  # Confirmed 2026-11-26: Ofcom's fictional 07700 900xxx numbers are rejected.
  # Delivery options differ per host: staging has "Small: £1.00" and "Test
  # Delivery Service" with neither selected; live has only "Small - Express",
  # already selected (confirmed 2026-12-01).
  Scenario: Delivery can't continue without a valid phone number and a delivery option
    When I fill in the "first name" input field with "Velstar"
    And I fill in the "last name" input field with "Test"
    And I fill in the "address line 1" input field with "1 Test Street"
    And I fill in the "city" input field with "Manchester"
    And I fill in the "postcode" input field with "M1 1AE"
    And I click on the "Use this Address" button, retrying until the "Phone" is displayed
    Then the "Continue" should not be enabled
    When I fill in the "Phone" input field with "07700900000"
    And I click precisely on the "Test Delivery Service" element if present
    Then the "phone error" should be displayed
    And the "Continue" should not be enabled
    When I fill in the "Phone" input field with "07912345678"
    Then the "phone error" should not be displayed
    And the "Continue" should be enabled
