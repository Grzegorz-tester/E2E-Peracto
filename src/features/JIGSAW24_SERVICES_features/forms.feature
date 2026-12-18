@regression
Feature: Forms - contact enquiry and newsletter preferences

  # Built 2026-12-08 from a live inspection of staging. The contact page
  # (/about/contact-us) and many content pages embed the same Peracto enquiry
  # form (fields named /form-fields/<id>): First name, Last name, Job title,
  # Company, Email, Telephone number and Message are all required (native
  # HTML5 validation), plus a marketing opt-in radio.
  #
  # Real submissions (2026-12-08, at the user's request): staging only,
  # tagged @submits-real-form, Velstar Test data and a qa-...@velstar-test
  # email so they're easy to spot in Peracto Admin > Form Submissions. The
  # contact form also has two required react-selects the browser doesn't
  # validate (the API 422s without them): "I'd like to get in touch with..."
  # lists real Jigsaw24 departments, so a submission may notify that team.
  # Success = POST /form-submissions 201, then /thank-you headed "Thanks!".
  # The footer newsletter "Subscribe" links to the LIVE preference centre
  # (www.jigsaw24.com/about/preferences), so the subscription scenario uses
  # staging's own copy of that page instead, never the live one.

  @smoke
  Scenario: The contact form rejects an empty and an invalid submission
    Given I am on the "contact-us" page
    And I wait for the page to settle
    Then the "enquiry form" should be displayed
    When I click on the "form Submit" button
    Then I should be redirected to the "contact-us" page
    And the "form First name" input should be rejected as empty
    And the "form Last name" input should be rejected as empty
    And the "form Job title" input should be rejected as empty
    And the "form Company" input should be rejected as empty
    And the "form Email" input should be rejected as empty
    And the "form Telephone number" input should be rejected as empty
    And the "form Message" input should be rejected as empty
    When I fill in the "form Email" input field with "not-an-email"
    And I click on the "form Submit" button
    Then the "form Email" input should be rejected as invalid

  @submits-real-form
  Scenario: The contact form submits with Velstar test data and shows the thank-you page
    Given I am on the "contact-us" page
    And I wait for the page to settle
    When I fill in the "form First name" input field with "Velstar"
    And I fill in the "form Last name" input field with "Test"
    And I fill in the "form Job title" input field with "QA"
    And I fill in the "form Company" input field with "Velstar Test"
    And I fill in the "form Email" input field with a unique email, remembering it as "test email"
    And I fill in the "form Telephone number" input field with "01234567890"
    And I select the "Marketing team" option from the "form get in touch with" plain react-select
    And I fill in the "form Message" input field with "Velstar Test - automated QA submission on staging, please ignore."
    And I select the "Other" option from the "form how did you hear" plain react-select
    And I click on the "form marketing opt-out" element
    And I click on the "form Submit" button
    Then the current URL should contain "/thank-you"
    And the "page heading" should contain the text "Thanks!"

  @submits-real-form
  Scenario: The newsletter preference centre subscribes a Velstar test email
    Given I navigate directly to the path "/about/preferences"
    And I wait for the page to settle
    When I fill in the "form First name" input field with "Velstar"
    And I fill in the "form Last name" input field with "Test"
    And I fill in the "form Job title" input field with "QA"
    And I fill in the "form Company" input field with "Velstar Test"
    And I fill in the "form Email" input field with a unique email, remembering it as "test email"
    And I click on the "form contact me via Email" element
    And I fill in the "form Message" input field with "Velstar Test - automated QA newsletter sign-up on staging, please ignore."
    And I click on the "form Submit" button
    Then the current URL should contain "/thank-you"
    And the "page heading" should contain the text "Thanks!"
