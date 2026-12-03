@regression
Feature: Forms

  # Staging form emails don't go to Intapart staff (confirmed by the user
  # 2026-11-26), so forms are submitted for real with "Velstar Test" data.
  # All post to the Peracto API's /form-submissions.
  #
  # The Contact form saves (201) and then reloads onto the homepage with no
  # confirmation message on staging and feature-next-15 (2026-11-26), so the
  # submission is asserted from the API response, not the page.

  Scenario: The contact form can't be sent without the required fields
    Given I am on the "contact" page
    And I wait for the page to settle
    When I click on the "Submit" button
    Then the "Full Name" input should be rejected as empty
    And I should be redirected to the "contact" page

  @submits-real-form
  Scenario: User can send the contact form
    Given I am on the "contact" page
    And I wait for the page to settle
    When I fill in the "Full Name" input field with "Velstar Test"
    And I fill in the "Email Address" input field with a unique guest email
    And I select the "General Enquiry" option from the "Type of Enquiry" plain react-select
    And I fill in the "Message" input field with "Velstar Test - automation, please ignore"
    And I fill in the "Telephone" input field with "07912345678"
    And I click on the "Submit" button and note the response status of a request to "/form-submissions"
    Then the noted response status should equal 201

  # A search with no matches offers a "Search Enquiry" form instead.
  @submits-real-form
  Scenario: User can send an enquiry from a search with no results
    Given I navigate directly to the path "/search?q=velstartestzzz"
    And I wait for the page to settle
    When I fill in the "enquiry name" input field with "Velstar Test"
    And I fill in the "enquiry email" input field with a unique guest email
    And I fill in the "enquiry message" input field with "Velstar Test - automation, please ignore"
    And I click on the "Submit Enquiry" button
    Then the "toast message" should contain the text "Thank you for your enquiry"
