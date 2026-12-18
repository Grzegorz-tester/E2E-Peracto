@regression
Feature: Replace My Window

  # "Replace My Window" in the header is a content page (no configurator or
  # finder of its own); its commercial job is to send the visitor to the
  # replacement enquiry form or Find Installer. The enquiry form is also
  # submitted for real (added 2026-12-17 at the user's request, below).

  Background:
    Given I am navigating the page as a "guest" user
    And I am on the "replace-my-window" page
    And I dismiss the newsletter popup if present

  Scenario: "Request a Quote" opens the replacement enquiry form
    Then the "page heading" should contain the text "Replace Your Old Roof Window"
    When I click on the "1st" "Request a Quote" element via JavaScript
    Then I should be redirected to the "replacement-enquiry-form" page
    And the "enquiry form" should be displayed

  Scenario: "Find Installer" leads to the installer finder
    When I click on the "1st" "Find Installer link" element via JavaScript
    Then I should be redirected to the "branches" page

  # A REAL submission, added 2026-12-17 at the user's request. The "Roof
  # Window Replacement Enquiry Form" (Peracto Admin > Forms id 25) emails
  # Keylite's quotes team even on staging, and sends the visitor a
  # confirmation. On staging it is a first-party Peracto form (fields named
  # /form-fields/<id>); on PRODUCTION it is a Quottrr iframe, which this
  # can't drive, so @submits-real-form keeps it off production anyway.
  # Every field says what it is ("Velstar Test", "please ignore").
  # Required: first/last name, email, phone, postcode, window size or serial,
  # and one tick in each of the four Radix checkbox groups (window type,
  # blinds included, blind type, how to proceed). The least work for
  # Keylite's team: "Manual", no blinds, "I don't want blinds", "I require
  # more information".
  @submits-real-form
  Scenario: A replacement enquiry is sent and reaches the thank-you page
    When I click on the "1st" "Request a Quote" element via JavaScript
    Then I should be redirected to the "replacement-enquiry-form" page
    When I wait for the page to settle
    And I fill in the "enquiry first name" input field with "Velstar"
    And I fill in the "enquiry last name" input field with "Test"
    And I fill in the "enquiry email" input field with a unique email, remembering it as "enquiry email"
    And I fill in the "enquiry phone" input field with "07911123456"
    And I fill in the "enquiry postcode" input field with "SW1A 2AA"
    And I fill in the "enquiry number of windows" input field with "1"
    And I fill in the "enquiry current window brand" input field with "Velstar Test - automated QA submission, please ignore"
    And I fill in the "enquiry window size or serial" input field with "1100160000014"
    And I check the "enquiry window type Manual", retrying until it is checked
    And I check the "enquiry blinds included No", retrying until it is checked
    And I check the "enquiry blind type none", retrying until it is checked
    And I check the "enquiry proceed more information", retrying until it is checked
    And I click on the "1st" "Submit Form" element via JavaScript
    Then I should eventually be redirected to the "thank-you" page
    And the "thank you message" should contain the text "Thank you"
