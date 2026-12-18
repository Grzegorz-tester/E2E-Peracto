@regression
Feature: Homepage

  # Built 2026-12-08 from a live inspection of staging. Hero carousel, "Meet
  # us" and customer logos. Every CMS link on the homepage is a hardcoded
  # absolute link to the live media.jigsaw24.com, so there are no
  # first-party links to request; the hero image and heading are checked.

  @smoke
  Scenario: The homepage renders its hero
    Given I am on the "home" page
    Then the "page heading" should contain the text "Media Systems Integrator"
    And the "content page" should be displayed
    And the "first content image" should be displayed
    And the "first content image" image should return a 200 OK response with content-type "image/"
