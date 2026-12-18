@regression
Feature: Homepage

  # Built 2026-12-08 from a live inspection of staging. The homepage is a
  # Peracto content page: hero carousel, solution tiles, resources and
  # customer logos. Many CMS links are hardcoded absolute links to the live
  # www.jigsaw24.com, so only first-party relative links are requested.
  #
  # CONFIRMED 2026-12-08 (expected red): the hero's /solutions/apple-in-enterprise
  # link is a 404 on staging. Live answers it with a 308 to
  # /solutions/apple-for-business, so staging is missing that redirect.

  @smoke
  Scenario: The homepage renders its hero and its first-party links resolve
    Given I am on the "home" page
    Then the "page heading" should contain the text "What makes Jigsaw24 different"
    And the "content page" should be displayed
    And the "first content image" should be displayed
    And the "first content image" image should return a 200 OK response with content-type "image/"
    And all "content links" links should resolve without an error
