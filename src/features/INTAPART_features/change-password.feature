@regression @requires-test-account
Feature: Change account password

  # Added 2026-12-04 (gap fill: Russells covers a real change, KOOLTECH and
  # MIPA the validation). Changes the "logged in" test account's REAL
  # password to a fixed temporary value and straight back, so each half is
  # proven by signing in with it. Gherkin has no try/finally: if this fails
  # between the change and the revert, the shared account is left on
  # "Temp1234Velstar!" and every other logged-in scenario fails until someone
  # signs in with it and changes it back via Account > Profile > Change
  # Password. Keep the change and the revert next to each other.
  #
  # Success is a Peracto alert (data-testid alert__description, "Details
  # Successfully Updated") that appears 1-3s after Save, not a toast
  # (confirmed 2026-12-04, after a toast assertion stranded the account).
  #
  # The form is a Peracto My Details sub-form: Change Password swaps the
  # profile fields for Existing/New/Repeat New Password (confirmed on staging
  # 2026-12-03). Production has no test account, so it never runs there.

  @not-on-production
  Scenario: Mismatched new passwords are rejected and a real change takes effect
    Given I am navigating the page as a "logged in" user
    And I am on the "account-profile" page
    And I wait for the page to settle

    # Validation: the new and repeat passwords must match.
    When I click on the "Change Password" link, retrying until the "Existing password" is displayed
    And I fill in the "Existing password" input field with the "logged in" user's password
    And I fill in the "New password" input field with "Temp1234Velstar!"
    And I fill in the "Repeat new password" input field with "Different1234Velstar!"
    And I click on the "Save Changes" button
    Then the "password mismatch error" should be displayed

    # Real change to the temporary password. Deliberately NOT a retrying
    # click: a second save after a slow success would strand the account.
    When I fill in the "Repeat new password" input field with "Temp1234Velstar!"
    And I wait for the page to settle
    And I click on the "Save Changes" button
    Then the "Change password alert" should contain the text "Details Successfully Updated"

    When I am on the "account" page
    And I wait for the page to settle
    And I click on the "Sign Out" link
    And the "logged in message" should not be displayed
    And I am on the "login" page
    And I fill in the "Email address" input field with the "logged in" user's email
    And I fill in the "Password" input field with "Temp1234Velstar!"
    And I click on the "Sign In" button
    Then the "logged in message" should be displayed

    # And straight back.
    When I am on the "account-profile" page
    And I wait for the page to settle
    And I click on the "Change Password" link, retrying until the "Existing password" is displayed
    And I fill in the "Existing password" input field with "Temp1234Velstar!"
    And I fill in the "New password" input field with the "logged in" user's password
    And I fill in the "Repeat new password" input field with the "logged in" user's password
    And I wait for the page to settle
    And I click on the "Save Changes" button
    Then the "Change password alert" should contain the text "Details Successfully Updated"

    When I am on the "account" page
    And I wait for the page to settle
    And I click on the "Sign Out" link
    And the "logged in message" should not be displayed
    And I am on the "login" page
    And I fill in the "Email address" input field with the "logged in" user's email
    And I fill in the "Password" input field with the "logged in" user's password
    And I click on the "Sign In" button
    Then the "logged in message" should be displayed
