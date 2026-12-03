@regression
Feature: Basket interactions

  Scenario: User can add a part to the basket and remove it again
    Given I am on the "pdp" page
    And I wait for the page to settle
    When I fill in the "vehicle reg input" input field with "AB12CDE"
    And I click on the "Check" button
    Then the "Add to basket" should be enabled
    When I click on the "Add to basket" button
    Then the "added to basket popup" should be displayed
    When I navigate directly to the path "/basket"
    Then the "basket line title" should contain the text "Door Mirror"
    When I click on the "remove line" button
    Then the "basket line" should not be displayed

  # Used parts are single items: the basket quantity input is disabled at 1
  # (confirmed 2026-11-26), so there's no quantity scenario.
  @requires-test-account
  Scenario: A part added as a guest is still in the basket after logging in
    Given I am on the "pdp" page
    And I wait for the page to settle
    When I fill in the "vehicle reg input" input field with "AB12CDE"
    And I click on the "Check" button
    Then the "Add to basket" should be enabled
    When I click on the "Add to basket" button
    Then the "added to basket popup" should be displayed
    When I am navigating the page as a "logged in" user
    And I navigate directly to the path "/basket"
    Then the "basket line title" should contain the text "Door Mirror"
    When I click on the "remove line" button
    Then the "basket line" should not be displayed

  Scenario: An invalid promo code is rejected
    Given I am on the "pdp" page
    And I wait for the page to settle
    When I fill in the "vehicle reg input" input field with "AB12CDE"
    And I click on the "Check" button
    Then the "Add to basket" should be enabled
    When I click on the "Add to basket" button
    Then the "added to basket popup" should be displayed
    When I navigate directly to the path "/basket"
    Then the "basket line" should be displayed
    When I click on the "Add a promo code" link
    And I fill in the "promo code input" input field with "VELSTARTESTINVALID"
    And I click on the "Apply promo code" button
    Then the "basket promo area" should contain the text "This is not a valid promo code."


  # Staging fixture, do not delete: promotion 2 "Velstar Test 1% Off" on
  # staging-peracto (code VELSTARTEST1, 1% off, 999999 uses, created
  # 2026-12-01). Shared with feature-next-15 through the staging API. Not on
  # production, so the scenario is staging/release only.
  @not-on-production
  Scenario: A valid promo code is applied and discounts the basket
    Given I am on the "pdp" page
    And I wait for the page to settle
    When I fill in the "vehicle reg input" input field with "AB12CDE"
    And I click on the "Check" button
    Then the "Add to basket" should be enabled
    When I click on the "Add to basket" button
    Then the "added to basket popup" should be displayed
    When I navigate directly to the path "/basket"
    Then the "basket line" should be displayed
    When I click on the "Add a promo code" link
    And I fill in the "promo code input" input field with "VELSTARTEST1"
    And I click on the "Apply promo code" button
    Then the "basket promo area" should contain the text "VELSTARTEST1"
    # 1% off the £360.00 (inc. VAT) part.
    And the "basket promo area" should contain the text "356.40"
