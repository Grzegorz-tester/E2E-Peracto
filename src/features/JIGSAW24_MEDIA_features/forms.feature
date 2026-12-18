@regression
Feature: Forms - contact enquiry and newsletter validation

  # Built 2026-12-08 from a live inspection of staging. The contact page
  # (/contact) embeds the Peracto enquiry form: First name, Last name,
  # Company, Phone number, Message and Email are required (native HTML5
  # validation). The footer newsletter is a real form (/form-fields/11).
  #
  # Seen 2026-12-08: the staging contact form also shows leftover test
  # fields ("Checkbox", "Option 1" to "option 4"), and the form embedded on
  # customer stories (e.g. Gorilla) has no Email field and no required
  # fields at all (see NOTES.md).
  #
  # Real submissions (2026-12-08, at the user's request): staging only,
  # tagged @submits-real-form, Velstar Test data and a qa-...@velstar-test
  # email so they're easy to spot in Peracto Admin > Form Submissions.
  # Contact success = POST /form-submissions 201, then /thank-you headed
  # "Thanks!"; the newsletter stays on the page and says "Thank you, your
  # email address has been submitted." (form 10, "Newsletter Signup").

  @smoke
  Scenario: The contact form rejects an empty and an invalid submission
    Given I am on the "contact-us" page
    And I wait for the page to settle
    Then the "enquiry form" should be displayed
    When I click on the "form Submit" button
    Then I should be redirected to the "contact-us" page
    And the "form First name" input should be rejected as empty
    And the "form Last name" input should be rejected as empty
    And the "form Company" input should be rejected as empty
    And the "form Phone number" input should be rejected as empty
    And the "form Message" input should be rejected as empty
    And the "form Email" input should be rejected as empty
    When I fill in the "form Email" input field with "not-an-email"
    And I click on the "form Submit" button
    Then the "form Email" input should be rejected as invalid

  Scenario: The newsletter sign-up rejects an empty email
    Given I am on the "home" page
    And I wait for the page to settle
    Then the "newsletter form" should be displayed
    When I click on the "newsletter submit button" button
    Then the "newsletter email input" input should be rejected as empty

  @submits-real-form
  Scenario: The contact form submits with Velstar test data and shows the thank-you page
    Given I am on the "contact-us" page
    And I wait for the page to settle
    When I fill in the "form First name" input field with "Velstar"
    And I fill in the "form Last name" input field with "Test"
    And I fill in the "form Company" input field with "Velstar Test"
    And I fill in the "form Phone number" input field with "01234567890"
    And I fill in the "form Email" input field with a unique email, remembering it as "test email"
    And I fill in the "form Message" input field with "Velstar Test - automated QA submission on staging, please ignore."
    And I click on the "form marketing opt-out" element
    And I click on the "form Submit" button
    Then the current URL should contain "/thank-you"
    And the "page heading" should contain the text "Thanks!"

  @submits-real-form
  Scenario: The newsletter sign-up accepts a Velstar test email and confirms
    Given I am on the "home" page
    And I wait for the page to settle
    When I fill in the "newsletter email input" input field with a unique email, remembering it as "test email"
    And I click on the "newsletter submit button" button
    Then the "newsletter form" should contain the text "Thank you, your email address has been submitted."
