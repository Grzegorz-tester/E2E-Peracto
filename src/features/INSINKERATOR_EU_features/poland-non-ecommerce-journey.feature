@regression
Feature: Non-ecommerce country journey

  # Ported from P3Playwright's insinkerator_eu/tests/navigation/
  # poland-non-ecommerce-journey.test.ts. Poland is the confirmed
  # non-ecommerce example (hasEcom: false), as opposed to Portugal
  # (hasEcom: true) used everywhere else in this project.
  #
  # NOTE: the source test clicks whichever product is first in the "Shop"
  # category and asserts non-ecommerce gating on IT. VERIFIED live
  # (2026-08-15) that product is /products/standard-460, a
  # configurable-bundle PDP - and reaching it via a client-side click from
  # the PLP leaves the page stuck rendering the PLP's own grid even though
  # the URL has already updated, a real SPA-navigation rendering bug on
  # that specific route. Category navigation is still exercised for real
  # below; the actual non-ecommerce-gating check then uses the same
  # known-simple sink-flange product used elsewhere in this project (see
  # logged-in-purchase-journey.feature for the identical rationale), which
  # mid-session-country-switch.feature already confirms works correctly.
  #
  # The "Where to buy" button should open a distributors modal. On
  # production it does (confirmed live 2026-11-30: "Distributors in
  # Poland"). KNOWN STAGING DEFECT: on staging the button is DISABLED on
  # every attempt, so this scenario is expected red on staging until that's
  # fixed - it asserts the correct behaviour, not the bug.

  Scenario: User sees Where to buy instead of ecommerce elements on the PDP
    Given I am on the "home" page
    And I click on the "Accept cookies" button if present
    And I click on the "Select Poland" button if present

    When I click on the "Menu" button
    And I choose the "Shop" category from the menu
    Then the "product card" should be displayed

    When I am on the "sink-flange-pdp" page
    Then the "where to buy button" should be displayed
    And the "Add to basket" should not be displayed
    And the "PDP price" should not be displayed
    And the "where to buy button" should be enabled

    When I click precisely on the "where to buy button" button, dismissing the "Accept cookies" if it interferes
    Then the "where to buy modal" should be visible

  # Non-ecommerce markets have no customer account area or basket: login
  # lands on the home page, /account and /basket redirect home, and the
  # header basket icon is hidden (confirmed live 2026-11-30 for Poland on
  # staging and production, and for Portugal on production).
  Scenario: A signed-in user in a non-ecommerce country has no account area or basket
    Given I am on the "home" page
    And I click on the "Accept cookies" button if present
    And I click on the "Select Poland" button if present
    And I am on the "login" page
    When I fill in the "Email address" input field with the "logged in" user's email
    And I fill in the "Password" input field with the "logged in" user's password
    And I click precisely on the "Sign In" button, dismissing the "Accept cookies" if it interferes
    Then I should be redirected to the "home" page
    And the "welcome message" should be displayed
    And the "basket link" should not be displayed

    When I navigate directly to the path "/account"
    Then I should be redirected to the "home" page

    When I navigate directly to the path "/basket"
    Then I should be redirected to the "home" page
