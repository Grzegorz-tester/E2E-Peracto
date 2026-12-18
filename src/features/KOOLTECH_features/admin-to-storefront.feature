@regression @serial @not-on-production
Feature: Admin settings that drive KOOLTECH storefront rules

  # Built 2026-12-16. Changes are made through the Peracto admin API as the
  # "admin" user (the same account as the admin suite) and checked on the
  # storefront. Staging only. Each scenario moves the "plain trade" test
  # account to another user group and puts it back to Cash Without F Gas at
  # the start AND the end, so a scenario that fails halfway is repaired by the
  # next run. @serial because other scenarios rely on that account's group.

  Background:
    Given I require staging for this scenario
    And I authenticate against the API as the "plain trade" user
    And I GET the API path "/me"
    And I remember the response JSON at "id" as "plainTradeId"
    And I authenticate against the API as the "admin" user
    And I PUT the API path "/users/{{plainTradeId}}" with the JSON body:
      """
      { "userGroup": "cash_without_f_gas", "hasCreditTerms": false }
      """
    And the response status should be 200

  # Found while building this (2026-12-16): the storefront's Invoices, Make a
  # Payment and Kooltech Guide menu items follow the user's own Credit Terms
  # flag (hasCreditTerms), not just its user group: a Credit group with
  # Credit Terms off still hid them. Turning Credit Terms on also moved the
  # account into the Credit Without F Gas group.
  Scenario: Giving a trade account credit terms in admin shows Invoices and Make a Payment on the storefront
    When I PUT the API path "/users/{{plainTradeId}}" with the JSON body:
      """
      { "hasCreditTerms": true }
      """
    Then the response status should be 200
    When I am navigating the page as a "plain trade" user
    And I am on the "account" page
    And I click on the "Accept cookies" button if present
    Then the "Invoices menu item" should be displayed
    And the "Make a Payment menu item" should be displayed

    When I PUT the API path "/users/{{plainTradeId}}" with the JSON body:
      """
      { "userGroup": "cash_without_f_gas", "hasCreditTerms": false }
      """
    Then the response status should be 200

  Scenario: Moving a trade account to an F-Gas group in admin unlocks gas products on the storefront
    When I PUT the API path "/users/{{plainTradeId}}" with the JSON body:
      """
      { "userGroup": "cash_with_f_gas" }
      """
    Then the response status should be 200
    When I am navigating the page as a "plain trade" user
    And I am on the "gas-pdp" page
    And I click on the "Accept cookies" button if present
    Then the "F-Gas registration warning" should not be displayed
    And the "PDP add to basket" should be enabled

    When I PUT the API path "/users/{{plainTradeId}}" with the JSON body:
      """
      { "userGroup": "cash_without_f_gas", "hasCreditTerms": false }
      """
    Then the response status should be 200

  # The staff account's latest order, as the storefront lists it, is the same
  # order in admin: same customer and the same total.
  Scenario: The latest storefront order appears in admin with the same customer and total
    When I authenticate against the API as the "logged in" user
    And I GET the API path "/users-orders?itemsPerPage=1&page=1"
    Then the response status should be 200
    When I remember the response JSON at "hydra:member.0.id" as "orderId"
    And I remember the response JSON at "hydra:member.0.user.id" as "customerId"
    And I remember the response JSON at "hydra:member.0.totalIncTaxAfterDiscount" as "orderTotal"
    When I authenticate against the API as the "admin" user
    And I GET the API path "/orders/{{orderId}}"
    Then the response status should be 200
    And the response JSON at "user.id" should equal the remembered "customerId"
    And the response JSON at "totalIncTaxAfterDiscount" should equal the remembered "orderTotal"
