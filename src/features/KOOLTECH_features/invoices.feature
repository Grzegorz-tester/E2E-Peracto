@regression @not-on-production
Feature: My Account - Invoices page

  # KOOL-217 (release 2.18.1). Uses the "invoices" account: a Velstar Test
  # user on customer account AER005 with Credit Terms on, created 2026-12-16,
  # because AER005 has real invoices in staging's K8. Every other test account
  # is on 900091, the default cash account, where the API always answers 403
  # "Access Denied" whatever the user's group or permissions, so those can't
  # show an invoice. Staging only: the account doesn't exist on production,
  # and production still has the older page until 2.18.1 is released.
  # Invoice counts and values come from K8 and can change, so nothing here
  # asserts an exact figure. An empty list can also mean staging's K8 is down
  # (KOOL-227: the list hides a K8 error as empty, the total returns a 500).

  Background:
    Given I am navigating the page as a "invoices" user
    And I am on the "account" page
    And I click on the "Accept cookies" button if present
    When I click on the "Invoices menu item" element
    Then I should be redirected to the "account-invoices" page

  Scenario: The Invoices page lists the account's invoices with filters, searches and the outstanding total
    Then the "first invoice row" should be displayed
    And the "invoice value cells" should all contain the text "£"
    And the "invoice outstanding cells" should all contain the text "£"
    And I remember the part of the "invoices total outstanding" text matching the pattern "£([\d,]+\.\d{2})" as "outstanding total"

    And the "invoice filters" should contain the text "All"
    And the "invoice filters" should contain the text "Overdue"
    And the "invoice filters" should contain the text "Upcoming"
    And the "invoice filters" should contain the text "In query"
    And the "invoice number search" should be displayed
    And the "invoice customer reference search" should be displayed

  Scenario: The In query filter lists only invoices in query and updates the outstanding total
    Then the "first invoice row" should be displayed
    When I remember the part of the "invoices total outstanding" text matching the pattern "£([\d,]+\.\d{2})" as "total before filter"
    And I click on the "invoice In query filter" button
    Then the "invoice status cells" should all contain the text "In query"
    And the "invoices total outstanding" should contain the text "Total outstanding (filtered)"
    And the "invoices total outstanding" should not contain the remembered "total before filter"
