@regression
Feature: Navigation

  # KEYL-384 (Next 15 / React 19 / Node 24, live on staging and production
  # since the 2-0-0 release). Ported from Benchmarx BEN-394 (after the same
  # upgrade, header links did a full page reload instead of a client-side
  # navigation). A marker set on window survives a client-side navigation but
  # is wiped by a full document load. Both hosts were already upgraded when
  # this was added (2026-12-02), so there is no pre-upgrade baseline: this
  # guards against regressions from here on.
  # The desktop header has no top-level page links (the sections sit behind
  # the "Menu" button; CONFIRMED 2026-12-02 the only /category/all link on the
  # home page is in the footer), so this uses the brand bar and footer. The
  # menu drawer is left out: its first staging item is a "QA Smoke Test Page".

  Background:
    Given I am navigating the page as a "guest" user
    And I am on the "home" page
    And I dismiss the newsletter popup if present
    And I wait for the page to settle

  Scenario: Header, footer and account links navigate client-side without a full page reload
    Given I mark the current document so a full page reload can be detected
    When I click precisely on the "footer All Keylite Products link" element
    Then I should eventually be redirected to the "products" page
    And the page should not have been fully reloaded since it was marked
    When I click precisely on the "header logo" element
    Then I should eventually be redirected to the "home" page
    And the page should not have been fully reloaded since it was marked
    When I click precisely on the "footer About Us link" element
    Then I should eventually be redirected to the "about-us" page
    And the page should not have been fully reloaded since it was marked
    When I click precisely on the "footer Contact Us link" element
    Then I should eventually be redirected to the "contact" page
    And the page should not have been fully reloaded since it was marked
    When I click precisely on the "footer Find a Stockist link" element
    Then I should eventually be redirected to the "branches" page
    And the page should not have been fully reloaded since it was marked
    When I click precisely on the "Basket" element
    Then I should eventually be redirected to the "basket" page
    And the page should not have been fully reloaded since it was marked
    # Guest: /account redirects to /login (CONFIRMED 2026-12-02, client-side).
    When I click precisely on the "Account" element
    Then I should eventually be redirected to the "login" page
    And the page should not have been fully reloaded since it was marked
