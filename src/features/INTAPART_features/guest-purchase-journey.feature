@regression
Feature: Guest purchase journey

  # Places a REAL order on whichever staging-API host this runs against
  # (staging or feature-next-15), paid through the Opayo SANDBOX with its
  # frictionless test Visa. Order 000458 was placed this way on 2026-11-26.
  # Uses the "checkout-product" fixture (L Taillight, Vauxhall Astra, SKU
  # 55329, £24), not the mirror: every scenario that goes through Opayo buys
  # this part, so the basket/PDP scenarios on the mirror don't share its
  # single unit of stock (the mirror went out of stock mid-run 2026-12-07).
  # The phone validator rejects Ofcom's fictional 07700 900xxx range.
  #
  # EXPECTED RED on INTAPART_RELEASE (environment, not a Next 15 regression,
  # confirmed 2026-11-26): feature-next-15 shares the staging API, and the API
  # (not the storefront: POST /payment-transactions only sends the order) sets
  # Opayo's return URL to staging.intapart.pub/checkout/thank-you. Staging
  # has no session for the feature-branch order, so it redirects to the
  # homepage and "Thank you for your order" never shows. The payment itself
  # is authorised. Same root cause as the menu's HOME link pointing at
  # staging. Needs the return URL configured for the feature host.

  @smoke @places-real-order
  Scenario: User can complete a guest purchase through to the thank-you page
    Given I am on the "checkout-product" page
    And I wait for the page to settle
    When I fill in the "vehicle reg input" input field with "AB12CDE"
    And I click on the "Check" button
    Then the "Add to basket" should be enabled
    When I click on the "Add to basket" button
    And I click on the "popup Checkout" button
    Then I should be redirected to the "basket" page
    When I click on the "Checkout Securely" button
    Then I should be redirected to the "checkout" page
    When I click on the "Guest checkout" element
    And I fill in the "guest email" input field with a unique guest email
    And I click on the "Continue as guest" button
    And I click on the "Delivery" element
    And I click on the "Continue" button
    And I fill in the "first name" input field with "Velstar"
    And I fill in the "last name" input field with "Test"
    And I fill in the "address line 1" input field with "1 Test Street"
    And I fill in the "city" input field with "Manchester"
    And I fill in the "postcode" input field with "M1 1AE"
    And I click on the "Use this Address" button, retrying until the "Phone" is displayed
    And I fill in the "Phone" input field with "07912345678"
    And I click on the "Test Delivery Service" element
    And I fill in the "Delivery Note" input field with "Velstar Test - automation, please ignore"
    And I click on the "Continue" button
    And I click on the "Same as delivery address" element
    And I click on the "Continue" button
    And I click on the "terms and conditions" element
    Then the "Continue to payment" should be enabled
    When I click on the "Continue to payment" button as the final real submission
    And I pay with the "default" Opayo test card
    Then I should eventually be redirected to the "checkout-thank-you" page
    And the "thank you heading" should be displayed
    And the "order confirmation" should contain the stored guest email
    And the "order details" should contain the text "Velstar Test - automation, please ignore"

  # Click and Collect from the single collection point (Intapart, Daventry),
  # billed to a different address than the account/delivery one.
  @places-real-order
  Scenario: A guest can place a Click and Collect order billed to a separate address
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
    And I fill in the "address line 1" input field with "2 Velstar Test Road"
    And I fill in the "city" input field with "Leeds"
    And I fill in the "postcode" input field with "LS1 4AP"
    And I click on the "Use this Address" button
    And I click on the "Continue" button if present
    And I click on the "terms and conditions" element
    Then the "Continue to payment" should be enabled
    When I click on the "Continue to payment" button as the final real submission
    And I pay with the "default" Opayo test card
    Then I should eventually be redirected to the "checkout-thank-you" page
    And the "thank you heading" should be displayed
    And the "order details" should contain the text "LS1 4AP"
    And the "order details" should contain the text "Intapart"
