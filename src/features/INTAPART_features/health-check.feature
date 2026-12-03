@regression
Feature: Health check

  # IN-45 (Next.js 14.2.35 -> 15/16, React 18 -> 19). Run against both
  # INTAPART_STAGING (Next 14 baseline) and INTAPART_RELEASE (the
  # feature-next-15 branch, Next 15.5.29 on 2026-11-26); a scenario that only
  # fails on RELEASE is an upgrade regression.

  @smoke
  Scenario: The homepage loads and unknown pages return a real 404
    Given I am on the "home" page
    Then a heading with the text "Find Used Vehicle Parts" should be displayed
    And requesting the path "/" should return status 200
    And requesting the path "/products/velstar-does-not-exist" should return status 404
