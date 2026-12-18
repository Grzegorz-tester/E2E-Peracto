@regression
Feature: KOOLTECH admin - F-Gas certification on the storefront test accounts

  # Read-only. Built 2026-12-16. The user ids are the staging storefront test
  # accounts (6892 = "quotes user 2", Credit With F Gas; 6925 = "plain trade",
  # Cash Without F Gas), so this runs off production only. The storefront's
  # F-Gas gating (business-rules.feature) depends on exactly these settings.
  @not-on-production
  Scenario Outline: The <account> account's F-Gas certificate approval shows correctly in admin
    Given I am navigating the page as a "admin" user
    When I navigate directly to the path "/users/<user id>"
    Then I should be redirected to the "user-detail" page
    And the "F Gas Certificate Approved" radio button should <state>
    Examples:
      | account       | user id | state          |
      | quotes user 2 | 6892    | be checked     |
      | plain trade   | 6925    | not be checked |
