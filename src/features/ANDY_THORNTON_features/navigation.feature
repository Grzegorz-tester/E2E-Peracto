@regression @AT-201
Feature: Navigation

  # AT-201 (Next.js 16.4.3 / Node 24, on staging since 2026-11-06, production
  # with release 2.9.0 / AT-204). Ported from Keylite KEYL-384 and Indespension
  # IND-831, which came from Benchmarx BEN-394: after its Next.js upgrade,
  # links did a full page reload instead of a client-side navigation, and
  # browser history lost the listing state. A marker set on window survives a
  # client-side navigation but is wiped by a full document load.
  # Production has not had the upgrade yet, so it is the pre-upgrade baseline.
  # The header's section links sit in the navigation drawer, so this uses the
  # always-visible utility/brand bar links and the footer.

  Background:
    Given I am on the "home" page
    And I click on the "Allow all cookies" button if present
    And I wait for the page to settle


  Scenario: Header, footer and account links navigate client-side without a full page reload
    Given I mark the current document so a full page reload can be detected
    When I click precisely on the "footer Contract Furniture link" element
    Then I should eventually be redirected to the "contract-furniture" page
    And the page should not have been fully reloaded since it was marked
    When I click precisely on the "header logo" element
    Then I should eventually be redirected to the "home" page
    And the page should not have been fully reloaded since it was marked
    When I click precisely on the "footer Delivery & Returns link" element
    Then I should eventually be redirected to the "delivery-and-returns" page
    And the page should not have been fully reloaded since it was marked
    When I click precisely on the "Contact Us email" element
    Then I should eventually be redirected to the "contact-us" page
    And the page should not have been fully reloaded since it was marked
    When I click precisely on the "Basket icon" element
    Then I should eventually be redirected to the "basket" page
    And the page should not have been fully reloaded since it was marked
    # Guest: /account redirects to /login.
    When I click precisely on the "Account icon" element
    Then I should eventually be redirected to the "login" page
    And the page should not have been fully reloaded since it was marked


  # Opening a product from page 2 of a PLP and pressing Back must land on the
  # same page 2, client-side, not on page 1 or a fresh document.
  Scenario: Back from a product opened on PLP page 2 returns to the same page of the listing
    Given I navigate directly to the path "/category/contract-furniture/dining-chairs?page=2"
    And I wait for the page to settle
    And I remember the text of "first product name" as "first product on page 2"
    And I mark the current document so a full page reload can be detected
    When I click precisely on the "first product card" element
    Then I should eventually be redirected to the "product" page
    And the page should not have been fully reloaded since it was marked
    When I go back in the browser history
    And I wait for the page to settle
    Then I should eventually be redirected to the "dining-chairs" page
    And the current URL should contain "page=2"
    And the "first product name" text should equal the remembered "first product on page 2"
    And the page should not have been fully reloaded since it was marked
