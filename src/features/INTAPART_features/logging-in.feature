@regression
Feature: Login

  # Sign In stays disabled until both fields are filled. A successful login
  # lands on the homepage with "Hi <name>. You're signed in." in the utility
  # bar (confirmed 2026-11-26).

  Scenario: Sign In is disabled until the form is filled
    Given I am on the "login" page
    And I wait for the page to settle
    Then the "Sign In" should not be enabled

  Scenario: User cannot log in with an unknown email
    Given I am on the "login" page
    And I wait for the page to settle
    When I fill in the "Email address" input field with "velstar.not.registered@velstar.co.uk"
    And I fill in the "Password" input field with "WrongPass123!"
    And I click on the "Sign In" button
    Then the "login error" should contain the text "Username could not be found"
    And I should be redirected to the "login" page

  @smoke @requires-test-account
  Scenario: User can log in and see their account
    Given I am navigating the page as a "logged in" user
    Then the "logged in message" should contain the text "You're signed in"
    When I navigate directly to the path "/account"
    Then the "account menu" should be displayed
    And the "recent orders" should be displayed
    When I click on the "Orders link" link
    Then I should be redirected to the "account-orders" page

  # Sends a real reset email to a throwaway Velstar address that has no
  # account, so nobody receives a link.
  @submits-real-form
  Scenario: User can request a password reset
    Given I am on the "login" page
    And I wait for the page to settle
    When I click on the "Forgotten password link" link
    Then I should be redirected to the "reset-password" page
    When I fill in the "Email Address" input field with a unique guest email
    And I click on the "Submit" button
    Then the "reset form" should not contain the text "Please enter your email address"

