@regression
Feature: Footer newsletter sign-up

  # IN-45: Benchmarx BEN-395 equivalent. The footer form posts to the
  # Peracto API's /form-submissions ("Newsletter Sign Up", form 9) and shows
  # a Toastify toast "You've successfully subscribed to our newsletter." on
  # both staging and feature-next-15 (confirmed 2026-11-26). Subscribe stays
  # disabled until an email is typed. Match .Toastify__toast, not
  # .Toastify__toast-body: the feature branch's newer react-toastify dropped
  # the -body wrapper (confirmed 2026-11-26).

  @submits-real-form
  Scenario: User can subscribe to the newsletter and sees a success message
    Given I am on the "about" page
    And I wait for the page to settle
    Then the "newsletter submit button" should not be enabled
    When I fill in the "newsletter email input" input field with a unique guest email
    And I click on the "newsletter submit button" button
    Then the "toast message" should contain the text "successfully subscribed to our newsletter"
