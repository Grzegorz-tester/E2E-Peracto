@regression
Feature: Payments

  # Opayo sandbox: any card number not on Opayo's test list is declined and
  # Opayo stays on its own card-selection page with "The Authorisation has
  # been declined by the bank" (same gateway as JTDove). Starts a real order
  # on staging that stays unpaid.
  #
  # Uses the "checkout-product" fixture (L Taillight, Vauxhall Astra, SKU
  # 55329, £24), not the mirror: every scenario that goes through Opayo buys
  # this part, so the basket/PDP scenarios on the mirror don't share its
  # single unit of stock (the mirror went out of stock mid-run 2026-12-07).

  @places-real-order
  Scenario: A declined card is refused and the order isn't completed
    Given I am on the "checkout-product" page
    And I wait for the page to settle
    When I fill in the "vehicle reg input" input field with "AB12CDE"
    And I click on the "Check" button
    Then the "Add to basket" should be enabled
    When I click on the "Add to basket" button
    And I click on the "popup Checkout" button
    And I click on the "Checkout Securely" button
    Then I should be redirected to the "checkout" page
    When I click on the "Guest checkout" element
    And I fill in the "guest email" input field with a unique guest email
    And I click on the "Continue as guest" button
    And I click on the "Collection" element
    And I click on the "Continue" button
    And I click on the "Intapart collection point" element
    And I click on the "Continue" button, retrying until the "Collection options" is displayed
    And I click on the "Continue" button, retrying until the "first name" is displayed
    And I fill in the "first name" input field with "Velstar"
    And I fill in the "last name" input field with "Test"
    And I fill in the "address line 1" input field with "1 Test Street"
    And I fill in the "city" input field with "Manchester"
    And I fill in the "postcode" input field with "M1 1AE"
    And I click on the "Use this Address" button
    And I click on the "Continue" button if present
    And I click on the "terms and conditions" element
    Then the "Continue to payment" should be enabled
    When I click on the "Continue to payment" button as the final real submission
    And I pay with the "declined" Opayo test card
    Then the "Opayo decline message" should be displayed within "30" seconds
    And the "Opayo card choices" should be displayed
    And the current URL should contain "opayo"


  # Confirmed on staging 2026-12-01: Opayo's Cancel link after a decline
  # returns the shopper to /basket with the part still in it. Starts a real order on staging that stays
  # unpaid. EXPECTED RED on INTAPART_RELEASE (confirmed 2026-12-07): Cancel
  # returns to staging.intapart.pub/basket, where the release basket doesn't
  # exist (same return-URL cause as the thank-you page).
  @places-real-order
  Scenario: Cancelling at Opayo after a declined card returns the shopper to checkout
    Given I require staging for this scenario
    And I am on the "checkout-product" page
    And I wait for the page to settle
    When I fill in the "vehicle reg input" input field with "AB12CDE"
    And I click on the "Check" button
    Then the "Add to basket" should be enabled
    When I click on the "Add to basket" button
    And I click on the "popup Checkout" button
    And I click on the "Checkout Securely" button
    Then I should be redirected to the "checkout" page
    When I click on the "Guest checkout" element
    And I fill in the "guest email" input field with a unique guest email
    And I click on the "Continue as guest" button
    And I click on the "Collection" element
    And I click on the "Continue" button
    And I click on the "Intapart collection point" element
    And I click on the "Continue" button, retrying until the "Collection options" is displayed
    And I click on the "Continue" button, retrying until the "first name" is displayed
    And I fill in the "first name" input field with "Velstar"
    And I fill in the "last name" input field with "Test"
    And I fill in the "address line 1" input field with "1 Test Street"
    And I fill in the "city" input field with "Manchester"
    And I fill in the "postcode" input field with "M1 1AE"
    And I click on the "Use this Address" button
    And I click on the "Continue" button if present
    And I click on the "terms and conditions" element
    Then the "Continue to payment" should be enabled
    When I click on the "Continue to payment" button as the final real submission
    And I pay with the "declined" Opayo test card
    Then the "Opayo decline message" should be displayed within "30" seconds
    When I click on the "Opayo Cancel" element
    And I wait for the page to settle
    Then I should eventually be redirected to the "basket" page
    And the "basket line title" should contain the text "L Taillight"
