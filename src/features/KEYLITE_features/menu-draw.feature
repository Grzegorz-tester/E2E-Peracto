@regression
Feature: Mobile navigation drawer

  # Confirmed live 2026-09-06: the mobile hamburger ("Mobile menu",
  # brand-bar__menu-button) only renders at a mobile viewport width - the
  # desktop nav uses a separate always-visible bar, not this drawer. The
  # drawer's own outer container (navigation-drawer) is a zero-size Radix
  # portal wrapper that never reports Playwright-"visible" even once open -
  # its links inside genuinely are, so those are asserted on instead.
  # Links found: QA Smoke Test Page, Products, Replace My Window,
  # Homeowners, Professionals, Support, Find Installer - same content as
  # the desktop nav (see home.feature).

  Scenario: Opening the mobile menu shows the main navigation links
    Given I resize the browser to a "mobile" viewport
    And I am on the "home" page
    And I dismiss the newsletter popup if present
    When I click on the "Mobile menu" button
    Then the "navigation drawer links" should be displayed

  # Added 2026-12-17. The old note here said drawer links had href="" and
  # never navigated; re-checked live 2026-12-17: they now carry real hrefs
  # (/replacing-your-roof-window, /homeowners, /professionals, /support,
  # /branches). Only "Products" has none, because it opens a second tier.
  Scenario: A drawer link takes the visitor to its page
    Given I resize the browser to a "mobile" viewport
    And I am on the "home" page
    And I dismiss the newsletter popup if present
    When I click on the "Mobile menu" button
    And I click on the "1st" "navigation drawer Replace My Window link" element via JavaScript
    Then I should eventually be redirected to the "replace-my-window" page
