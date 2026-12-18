@regression
Feature: My Account - dashboard, orders, payments, profile and guide

  # Built 2026-12-16 from a live walk-through of the staff ("logged in")
  # account on staging. Everything here only reads data, except the profile
  # scenario, which changes the test account's own contact number and puts it
  # back (allowed on production too). Make a Payment is never submitted.

  Background:
    Given I am navigating the page as a "logged in" user
    And I am on the "account" page
    And I click on the "Accept cookies" button if present

  @smoke
  # The section headings are upper-cased by CSS; the text itself is mixed case.
  Scenario: The dashboard shows the account balance, credit, last payment, both default addresses and recent orders
    Then the "account summary" should contain the text "Account Balance"
    And the "account summary" should contain the text "Available credit"
    And the "account summary" should contain the text "Your Last Payment"
    And the "account summary" should contain the text "Delivery Address"
    And the "account summary" should contain the text "Billing Address"
    And the "recent orders" should contain the text "Order Number"
    And the "first recent order number" should be displayed

  Scenario: The dashboard's shortcuts lead to Make a Payment, the Address Book and Orders
    When I click on the "dashboard Make a payment link" link
    Then I should be redirected to the "make-a-payment" page

    When I am on the "account" page
    And I click on the "delivery address View All" link
    Then I should be redirected to the "account-address-book" page

    When I am on the "account" page
    And I click on the "recent orders View All" link
    Then I should be redirected to the "account-orders" page

  # Earlier on 2026-12-16 this failed on staging AND production: the order
  # page opened, then bounced back to the Orders list. Re-checked on staging
  # later that day: it stays open and shows the order (3 of 3). Production not
  # re-checked. Uses Recent Orders, which isn't limited to the last month like
  # the Orders list.
  Scenario: Opening an order from Recent Orders shows that order's detail page
    When I click on the "first recent order number" link
    And I wait for the page to settle
    Then the current URL should contain "/account/orders/"

  # Never clicks MAKE A PAYMENT: Pay Online opens a real card payment and Pay
  # by Link sends a real payment link.
  Scenario: Make a Payment needs a phone number and an amount, and offers Pay by Link and BACS
    When I click on the "Make a Payment menu item" element
    Then I should be redirected to the "make-a-payment" page
    And the "MAKE A PAYMENT button" should not be enabled
    And the "BACS payment details" should contain the text "BACS"

    When I fill in the "payment phone number input" input field with "07911123456"
    Then the "MAKE A PAYMENT button" should not be enabled

    When I fill in the "payment amount input" input field with "1"
    Then the "MAKE A PAYMENT button" should be enabled

    When I click on the "Pay by Link option" button
    Then the "MAKE A PAYMENT button" should be enabled

  Scenario: Changing the contact number on the profile is saved, and can be put back
    When I click on the "Profile menu item" element
    Then I should be redirected to the "account-profile" page
    When I remember the value of the "Contact number" input field as "original contact number"
    And I fill in the "Contact number" input field with "07911123456"
    And I click on the "Save Changes button" button
    Then the "profile saved message" should be displayed
    When I reload the page
    Then the "Contact number" should equal the value "07911123456"

    When I fill in the "Contact number" input field with the remembered "original contact number"
    And I click on the "Save Changes button" button
    Then the "profile saved message" should be displayed
    When I reload the page
    Then the "Contact number" input field should have the remembered "original contact number"

  Scenario: The Kooltech Guide page shows the guide flip-book
    When I click on the "Kooltech Guide menu item" element
    Then I should be redirected to the "kooltech-guide" page
    And the "Kooltech Guide heading" should be displayed
    And the "Kooltech Guide flip-book" should be displayed
