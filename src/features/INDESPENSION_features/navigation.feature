@regression
Feature: Navigation

  # IND-831 (Next 15.5.28 / React 19 / Node 24). Ported from Benchmarx BEN-394
  # (after the same upgrade, header links did a full page reload instead of a
  # client-side navigation). A marker set on window survives a client-side
  # navigation but is wiped by a full document load.
  #
  # CONFIRMED 2026-12-02: every link below navigates client-side on staging
  # (Next 15.5.28, upgraded) and on production (Next 15.5.9, not yet
  # upgraded). On staging, one early Branch Finder click did a slow full
  # reload once, then went client-side 3 of 3 times, so if this goes red look
  # for a "Failed to fetch RSC payload" fallback before calling it a defect.
  # The header Basket link is left out: its added-to-basket overlay quirk is
  # covered in header.feature.

  Scenario: Header, footer and menu links navigate client-side without a full page reload
    Given I am on the "home" page
    And I wait for the page to settle
    And I mark the current document so a full page reload can be detected
    When I click precisely on the "Branch Finder" element
    Then I should eventually be redirected to the "branches" page
    And the page should not have been fully reloaded since it was marked
    When I click precisely on the "header logo" element
    Then I should eventually be redirected to the "home" page
    And the page should not have been fully reloaded since it was marked
    When I click precisely on the "Download Catalogue" element
    Then I should eventually be redirected to the "catalogues" page
    And the page should not have been fully reloaded since it was marked
    When I click precisely on the "About Us footer link" element
    Then I should eventually be redirected to the "about" page
    And the page should not have been fully reloaded since it was marked
    When I click precisely on the "Privacy Policy footer link" element
    Then I should eventually be redirected to the "privacy-policy" page
    And the page should not have been fully reloaded since it was marked
    When I click on the "Menu" element, retrying until the "open menu drawer" is displayed
    And I click precisely on the "Used Trailers" element
    Then I should eventually be redirected to the "used-trailers" page
    And the page should not have been fully reloaded since it was marked
    When I click precisely on the "Sign In button" element
    Then I should eventually be redirected to the "login" page
    And the page should not have been fully reloaded since it was marked
