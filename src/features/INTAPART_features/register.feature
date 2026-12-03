@regression
Feature: Register

  # Creates a real staging account each run (throwaway guest.qa.<timestamp>
  # @velstar.co.uk address, named "Velstar Test"). Customer Type is Personal
  # or Trade.

  Scenario: Register is rejected when the passwords don't match
    Given I am on the "register" page
    And I wait for the page to settle
    When I fill in the "First Name" input field with "Velstar"
    And I fill in the "Last Name" input field with "Test"
    And I fill in the "Email" input field with a unique guest email
    And I select the "Personal" option from the "Customer Type" plain react-select
    And I fill in the "Password" input field with "VelstarTest123!"
    And I fill in the "Confirm Password" input field with "VelstarTest999!"
    And I click on the "Submit" button
    Then I should be redirected to the "register" page
    And the "register form" should contain the text "match"

  @completes-registration
  Scenario: A new personal customer can register
    Given I am on the "register" page
    And I wait for the page to settle
    When I fill in the "First Name" input field with "Velstar"
    And I fill in the "Last Name" input field with "Test"
    And I fill in the "Email" input field with a unique guest email
    And I fill in the "Telephone" input field with "07912345678"
    And I select the "Personal" option from the "Customer Type" plain react-select
    And I fill in the "Password" input field with "VelstarTest123!"
    And I fill in the "Confirm Password" input field with "VelstarTest123!"
    And I click on the "Submit" button
    Then the current URL should not contain "/register"
