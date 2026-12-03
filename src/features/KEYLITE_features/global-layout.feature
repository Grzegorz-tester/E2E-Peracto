@regression
Feature: Global layout

  # KEYL-384 (Next 15 / React 19 / Node 24). Ported from Benchmarx BEN-390
  # (after the same upgrade, a React 19 crash took down branch pages). One row
  # per page template. Fails on any 4xx/5xx fetch/XHR from a Keylite host.
  # Both hosts were already upgraded when this was added, so there is no
  # pre-upgrade baseline.
  #
  # Console-error checks were REMOVED 2026-12-02 at the user's request: they
  # flagged errors unrelated to the journey under test and cluttered the
  # reports. Known console errors at the time of removal, present on staging
  # AND production: React #418 hydration mismatch on every PDP, "Google script
  # not loaded" on /branches (Maps loaded with libraries=core, no type-ahead
  # suggestions), and "Invalid Sentry Dsn" on the production replacement
  # enquiry form. See config/KEYLITE_config/NOTES.md.
  # The two PDP rows (window and blind configurators) are separate on
  # purpose: the blind PDP crashed on its own on 2026-11-30.

  Background:
    Given I start monitoring failed network responses from hosts matching "keyliteroofwindows\.(pub|com)$"

  Scenario Outline: The <template> template loads without failed data calls
    Given I navigate directly to the path "<path>"
    And I dismiss the newsletter popup if present
    And I wait for the page to settle
    Then there should be no failed network responses

    Examples:
      | template                 | path                                                 |
      | home                     | /                                                    |
      | PLP                      | /category/all                                        |
      | window PDP               | /products/ray-lux-flat-glass-with-kerb               |
      | blind PDP                | /products/blackout-blinds                            |
      | search                   | /search?q=blind                                      |
      | content page             | /about-us                                            |
      | contact form             | /contact                                             |
      | replacement enquiry form | /replacing-your-roof-window/replacement-enquiry-form |
      | installer finder         | /branches                                            |
      | login                    | /login                                               |
      | register                 | /register                                            |
      | basket                   | /basket                                              |
      | sitemap                  | /sitemap                                             |
