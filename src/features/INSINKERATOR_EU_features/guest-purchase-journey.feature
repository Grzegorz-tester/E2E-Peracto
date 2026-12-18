@regression
Feature: Guest purchase journey

  # Ported from P3Playwright's insinkerator_eu/tests/basket-checkout/
  # guest-purchase-journey.test.ts.
  #
  # WARNING: this scenario completes a REAL CyberSource test-mode payment
  # and creates a REAL, permanent order on staging every time it runs. The
  # source suite deliberately limits this to once per execution, not
  # repeated across retries/configs - do the same here.

  @smoke
  @places-real-order
  Scenario: User can complete a guest purchase through to the thank-you page
    Given I am on the "home" page
    And I click on the "Accept cookies" button if present
    And I click on the "Select Portugal" button if present
    And I am on the "sink-flange-pdp" page
    And I click precisely on the "Add to basket" button, dismissing the "Accept cookies" if it interferes
    And the "added to basket confirmation" should be displayed
    And I click precisely on the "Continue shopping" button, dismissing the "Accept cookies" if it interferes
    And the "basket count" should contain the text "1"

    When I am on the "basket" page
    And I click precisely on the "Secure Checkout" button, dismissing the "Accept cookies" if it interferes
    Then I should be redirected to the "checkout-sign-in" page

    When I click precisely on the "Guest checkout" element, dismissing the "Accept cookies" if it interferes
    And I fill in the "Guest email" input field with a unique guest email
    And I click precisely on the "Guest continue" button, dismissing the "Accept cookies" if it interferes
    Then I should be redirected to the "checkout-delivery" page
    And the "address first name" should be displayed

    When I fill in the "address first name" input field with "Velstar"
    And I fill in the "address last name" input field with "Test"
    # Loqate drops lookups while one is in flight, so the fast-typed "Rua
    # Augusta" search only ever got the "R" lookup answered: unrelated Oledo
    # street groups that expand instead of filling city/postcode, leaving
    # "Use this address" disabled (2 of 3 runs red, confirmed live
    # 2026-12-07). The slow-typed postcode lookup (as JTDove) fills
    # Rua Augusta 1, Lisboa, 1100-048 every time.
    And I pick the first Loqate address for the postcode "1100-048" in the "address line 1" field
    And I click precisely on the "Use this address" button, dismissing the "Accept cookies" if it interferes
    And I fill in the "Phone number" input field with "07911123456"
    And I click on the "1st" "delivery method option" element
    And I click precisely on the "Delivery method continue" button, dismissing the "Accept cookies" if it interferes
    Then I should be redirected to the "checkout-billing" page

    When I check the "same as delivery checkbox", dismissing the "Accept cookies" if it interferes, retrying until it is checked
    And I click precisely on the "Billing continue" button, dismissing the "Accept cookies" if it interferes
    Then I should be redirected to the "checkout-review" page
    And the "review content" should be displayed

    When I pay with the "default" CyberSource test card
    Then I should be redirected to the "checkout-thank-you" page
    And the "thank you header" should equal text "Thank you for your order"
    And the "order reference" should contain the text "Order No."
    And the "order confirmation email" should contain the stored guest email
