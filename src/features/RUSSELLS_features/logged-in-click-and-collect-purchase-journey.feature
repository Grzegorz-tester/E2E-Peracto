@regression
Feature: Purchase journey (Logged-in, Click and Collect)

  # This deliberately completes a real order every run against Russells
  # staging - keep it to one run per suite execution.

  @places-real-order
  Scenario: Logged-in user can complete a real Click and Collect order end-to-end
    Given I require staging for this scenario
    And I am navigating the page as a "logged in" user
    And I click on the "Accept cookies" button if present
    And I am on the "basket" page
    And I clear the basket

    When I navigate directly to the path "/products/roller-for-cnh-nh-92087109"
    And I click on the "Local depot button" button
    Then the "Collection dialog" should be displayed
    When I fill in the "Depot search input" input field with "York"
    And I click on the "Depot search button" button
    And I remember the text of "Depot result card name" as "depot name"
    And I click on the "Depot result card" button
    Then the "Local depot button" should contain the text "Change"

    When I remember the text of "product name" as "product name"
    And I remember the text of "product SKU" as "product sku"
    And I click on the "Add to Basket" button
    And the "Added to basket modal" should be displayed

    When I navigate directly to the path "/basket"
    Then the "basket item" should be displayed
    And I remember the text of "basket item price" as "product price"
    When I click on the "Checkout" button

    Then I should be redirected to the "checkout-sign-in" page
    # Wait for hydration: a Continue clicked before it is submitted as a native
    # form POST, which the site answers with a 303 that swaps the user's basket
    # for a guest basket and shows the guest sign-in form (site defect, confirmed
    # 2026-12-13 by blocking JS: 2/2). A retry can't recover from that.
    And I wait for the page to settle
    When I click on the "Continue" button, retrying until redirected to the "checkout-delivery-method" page
    When I click on the "Click and Collect option" button
    And I click on the "Delivery method continue" button

    Then I should be redirected to the "checkout-click-and-collect" page
    And I wait for the page to settle
    When I click on the "1st" "collection depot option" element
    And I click on the "collection depot continue" button, retrying until the "collection phone" is displayed

    Then the "collection phone" should be displayed
    When I fill in the "collection phone" input field with "07700900000"
    And I click on the "collection service continue" button

    Then I should be redirected to the "checkout-payment-method" page
    When I click on the "Pay with Card" button

    Then I should be redirected to the "checkout-billing" page
    # Same pre-hydration lost click as sign-in (2026-12-13: billing address
    # selected, Continue did nothing, page stayed on /checkout/billing).
    And I wait for the page to settle
    When I click on the "1st" "saved address option" element
    And I click on the "delivery continue" button, retrying until redirected to the "checkout-review" page

    Then I should be redirected to the "checkout-review" page
    And the "review content" should contain the text "Collection from"
    Then the "review terms and conditions" should contain the text "Terms & Conditions"
    And I wait for the page to settle
    When I click on the "Continue to Payment" button
    And I pay with the "default" GlobalPayments test card

    Then I should eventually be redirected to the "thank-you" page
    And the "Order reference" should contain the text "Order No."
    And the "Order confirmation email" should contain the "logged in" user's email
    And the "Order line" should be displayed
    And the "Order line name" text should equal the remembered "product name"
    And the "Order line SKU" should contain the remembered "product sku"
    And the "Order line quantity" should equal text "1"
    And the "Order line price" text should equal the remembered "product price"
    And the "Order line total price" text should equal the remembered "product price"
    And the "Order delivery method" should contain the text "Click & Collect"
    And the "Order delivery address" should contain the remembered "depot name"
    And the "Order delivery address" should contain the text "07700900000"
    And the "Order summary subtotal" text should equal the remembered "product price"
    And the "Order summary shipping total" should not be displayed
    And the "Order summary total" text should equal the remembered "product price"
    And the "Order payment details" should contain the text "Payment Method"
