@regression
Feature: PDP content and navigation

  # Add to basket stays disabled until a vehicle reg is checked (by design,
  # also on intapart.com, confirmed 2026-11-26). The reg lookup calls the
  # staging API's /car-details: AB12CDE resolves to a 2017 Vauxhall Astra,
  # which is NOT compatible with this BMW mirror, but the button still
  # enables ("Check part details to confirm they match your vehicle").
  # Each check is one real reg lookup, so keep checks to one per scenario.

  @smoke
  Scenario: A product page shows its details and enables Add to basket after a reg check
    Given I am on the "pdp" page
    And I wait for the page to settle
    Then the "product heading" should contain the text "Door Mirror"
    And the "product sku" should contain the text "103535"
    And the "product price" should be displayed
    And the "Add to basket" should not be enabled
    When I fill in the "vehicle reg input" input field with "AB12CDE"
    And I click on the "Check" button
    Then the "vehicle checker" should contain the text "VAUXHALL ASTRA"
    And the "Add to basket" should be enabled

  Scenario: Clicking a category result opens that product's page
    Given I am on the "category-plp" page
    And I wait for the page to settle
    When I click the first PLP result and remember its name as "plp product"
    Then I should be redirected to the "pdp" page
    And the "product heading" text should equal the remembered "plp product"

  # The vehicle check shows a green tick (circle-check) when the part fits
  # the reg and a warning triangle when it doesn't; the text is the same
  # either way (confirmed 2026-11-26, API hasCompatibleVrm true/false).
  Scenario Outline: A reg check on a part that <fit> shows a <icon> icon
    Given I am on the "<page>" page
    And I wait for the page to settle
    When I fill in the "vehicle reg input" input field with "AB12CDE"
    And I click on the "Check" button
    Then the "vehicle check icon" should have attribute "data-icon" with value "<icon>"

    Examples:
      | fit         | page           | icon                 |
      | fits        | compatible-pdp | circle-check         |
      | doesn't fit | pdp            | triangle-exclamation |

  # The enquiry posts to the API's "Enquiry Form" and shows a toast.
  @submits-real-form
  Scenario: User can send a product enquiry
    Given I am on the "pdp" page
    And I wait for the page to settle
    When I click on the "Make an Enquiry" button
    And I fill in the "enquiry name" input field with "Velstar Test"
    And I fill in the "enquiry email" input field with a unique guest email
    And I select the "General Enquiry" option from the "enquiry type" plain react-select
    And I fill in the "enquiry message" input field with "Velstar Test - automation, please ignore"
    And I click on the "Submit Enquiry" button
    Then the "toast message" should contain the text "Thank you for your enquiry"

