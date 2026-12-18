@regression
Feature: Logged-in purchase journey

  # Places a REAL order on the staging API, paid through the Opayo sandbox,
  # then checks it reaches the customer's account. The shared test account's
  # default delivery address ("Fred Smith", W4 4QN) is pre-filled at
  # checkout; billing uses "Same as delivery address". Expected red on
  # INTAPART_RELEASE for the Opayo return-URL reason in
  # guest-purchase-journey.feature.
  #
  # Uses the "checkout-product" fixture (L Taillight, Vauxhall Astra, SKU
  # 55329, £24), not the mirror: every scenario that goes through Opayo buys
  # this part, so the basket/PDP scenarios on the mirror don't share its
  # single unit of stock (the mirror went out of stock mid-run 2026-12-07).

  @places-real-order @requires-test-account
  Scenario: A logged-in customer can buy a part and then find the order in their account
    Given I am navigating the page as a "logged in" user
    And I am on the "checkout-product" page
    And I wait for the page to settle
    When I fill in the "vehicle reg input" input field with "AB12CDE"
    And I click on the "Check" button
    Then the "Add to basket" should be enabled
    When I click on the "Add to basket" button
    And I click on the "popup Checkout" button
    Then I should be redirected to the "basket" page
    When I click on the "Checkout Securely" button
    Then I should be redirected to the "checkout" page
    When I click on the "Delivery" element
    And I click on the "Continue" button
    Then the "saved delivery address" should contain the text "Fred Smith"
    When I click on the "Continue" button, retrying until the "Test Delivery Service" is displayed
    And I fill in the "Phone" input field with "07912345678" if present
    And I click on the "Test Delivery Service" element
    And I fill in the "Delivery Note" input field with "Velstar Test - automation, please ignore"
    And I click on the "Continue" button
    # Billing pre-selects either "Same as delivery address" (Fred Smith) or
    # the saved default billing address (Bob Johnson), depending on the last
    # order (seen both on 2026-11-26), sometimes with nothing selected and
    # Continue disabled, so tick "Same as delivery" only if it isn't already.
    When I ensure the "same as delivery checkbox" checkbox is checked
    Then the "billing section" should contain the text "Fred Smith"
    When I click on the "Continue" button
    And I click on the "terms and conditions" element
    Then the "Continue to payment" should be enabled
    When I click on the "Continue to payment" button as the final real submission
    And I pay with the "default" Opayo test card
    Then I should eventually be redirected to the "checkout-thank-you" page
    And the "thank you heading" should be displayed
    And I remember the part of the "order number" text matching the pattern "\d{6}" as "order number"
    When I navigate directly to the path "/account/orders"
    Then the "orders list" should contain the remembered "order number"
    # Order detail (/account/orders/<id>), confirmed on staging 2026-12-01:
    # order number, delivery address, note and method, the part, and totals.
    When I click on the "order number cell" in the "order rows" row containing the remembered "order number"
    Then I should eventually be redirected to the "account-order-detail" page
    And the "order detail heading" should contain the remembered "order number"
    And the "order detail content" should contain the text "Fred Smith"
    And the "order detail content" should contain the text "Velstar Test - automation, please ignore"
    And the "order detail content" should contain the text "Test Delivery Service"
    And the "order line title" should contain the text "L Taillight"
    And the "order line sku" should contain the text "55329"
    And the "order shipping total" should contain the text "9.99"
    And the "order total" should be displayed
