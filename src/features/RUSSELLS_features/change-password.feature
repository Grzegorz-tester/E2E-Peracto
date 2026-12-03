@regression
Feature: Change account password

  # Changes the "logged in" test account's REAL password twice (to a fixed,
  # documented temporary value, then back) to verify the change takes
  # effect immediately. Unlike the source Playwright suite this was
  # migrated from, Gherkin has no try/finally - if this scenario fails
  # between changing the password and reverting it, the shared account is
  # left on "Temp1234Velstar!" and every other logged-in scenario will
  # start failing until someone signs in with that password and reverts it
  # by hand via Account > Profile > Reset Password. Keep this scenario
  # short and don't add steps between the change and the revert.

  # Production: a failure between the change and the revert would strand the only production test account on the temporary password.
  @not-on-production
  Scenario: User can change their account password
    Given I am on the "login" page
    And I click on the "Accept cookies" button if present
    When I fill in the "Email address" input field with the "logged in" user's email
    And I fill in the "Password" input field with the "logged in" user's password
    And I click on the "Sign In" button
    Then I should be redirected to the "account" page

    When I navigate directly to the path "/account/profile"
    # The first Change Password form mounted on the page is often dead: Save
    # Changes sends nothing at all (its reCAPTCHA wrapper's executeRecaptcha
    # never becomes ready). Going back and reopening it fixed it 4/4 times
    # (traced 2026-12-02), so open, close and reopen before filling it in.
    And I click on the "Reset Password" button, retrying until the "Existing password" is displayed
    And I click on the "Back to User Form" button
    And I click on the "Reset Password" button, retrying until the "Existing password" is displayed
    And I fill in the "Existing password" input field with the "logged in" user's password
    And I fill in the "New password" input field with "Temp1234Velstar!"
    And I fill in the "Repeat new password" input field with "Temp1234Velstar!"
    # Deliberately NOT a retrying click - a second save after a slow success
    # would strand the account.
    And I wait for the page to settle
    And I click on the "Save Changes" button
    Then the "Change password alert" should equal text "Password successfully updated"

    When I click on the "Sign Out" button
    # Sign Out redirects to the home page itself; going to /login before that
    # lands aborts the navigation (ERR_ABORTED, seen 2026-11-30) and strands
    # the account on the temporary password.
    Then I should be redirected to the "home" page
    And I am on the "login" page
    And I click on the "Accept cookies" button if present
    And I fill in the "Email address" input field with the "logged in" user's email
    And I fill in the "Password" input field with "Temp1234Velstar!"
    And I click on the "Sign In" button
    Then I should be redirected to the "account" page

    When I navigate directly to the path "/account/profile"
    # The first Change Password form mounted on the page is often dead: Save
    # Changes sends nothing at all (its reCAPTCHA wrapper's executeRecaptcha
    # never becomes ready). Going back and reopening it fixed it 4/4 times
    # (traced 2026-12-02), so open, close and reopen before filling it in.
    And I click on the "Reset Password" button, retrying until the "Existing password" is displayed
    And I click on the "Back to User Form" button
    And I click on the "Reset Password" button, retrying until the "Existing password" is displayed
    And I fill in the "Existing password" input field with "Temp1234Velstar!"
    And I fill in the "New password" input field with the "logged in" user's password
    And I fill in the "Repeat new password" input field with the "logged in" user's password
    # Deliberately NOT a retrying click - a second save after a slow success
    # would strand the account.
    And I wait for the page to settle
    And I click on the "Save Changes" button
    Then the "Change password alert" should equal text "Password successfully updated"

    When I click on the "Sign Out" button
    Then I should be redirected to the "home" page
    And I am on the "login" page
    And I click on the "Accept cookies" button if present
    And I fill in the "Email address" input field with the "logged in" user's email
    And I fill in the "Password" input field with the "logged in" user's password
    And I click on the "Sign In" button
    Then I should be redirected to the "account" page
