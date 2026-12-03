@regression
Feature: My account

  # The shared test account. Its default delivery ("Fred Smith") and billing
  # ("Bob Johnson") addresses are fixtures for checkout: never delete them.
  # Profile names are set to "Velstar Test" (it was "Fred" before 2026-11-26).

  Background:
    Given I am navigating the page as a "logged in" user

  @requires-test-account
  Scenario: User can update their profile details
    Given I am on the "account-profile" page
    And I wait for the page to settle
    When I fill in the "First name" input field with "Velstar"
    And I fill in the "Last name" input field with "Test"
    And I fill in the "Contact number" input field with "07912345678"
    And I click on the "Save Changes" button
    And I wait for the save to complete
    And I reload the page
    Then the "First name" should equal the value "Velstar"
    And the "Last name" should equal the value "Test"

  @requires-test-account
  Scenario: User can add a delivery address and delete it again
    Given I am on the "account-address-book" page
    And I wait for the page to settle
    When I click on the "Add delivery address" button
    And I fill in the "first name" input field with "Velstar"
    And I fill in the "last name" input field with a unique value starting with "Test", remembering it as "address surname"
    And I fill in the "address line 1" input field with "3 Velstar Test Lane"
    And I fill in the "city" input field with "Bristol"
    And I fill in the "postcode" input field with "BS1 4DJ"
    And I click on the "Add Address" button
    Then the "delivery addresses" should contain the remembered "address surname"
    When I click on the "Delete" inside the "address delete link" containing the remembered "address surname"
    And I click on the "Confirm delete" button if present
    Then the "delivery addresses" should not contain the remembered "address surname"

  @requires-test-account
  Scenario: User can sign out
    Given I am on the "account" page
    And I wait for the page to settle
    When I click on the "Sign Out" link
    Then the "logged in message" should not be displayed
    When I navigate directly to the path "/account"
    Then the current URL should contain "/login"
