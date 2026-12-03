@regression
Feature: Global layout

  # IN-45: Benchmarx BEN-390 equivalent (React 19 / Next 15 client crashes).
  # One row per page template. Confirmed 2026-11-26 that staging and
  # feature-next-15 log no console errors on any of these, apart from
  # "Failed to load resource" noise.
  #
  # KNOWN DEFECT, expected red on BOTH hosts (so not caused by the upgrade):
  # /parts-by-category and /parts-by-brand crash with "Application error: a
  # client-side exception has occurred" (TypeError: Cannot read properties of
  # undefined (reading '0')), confirmed on staging and feature-next-15
  # 2026-11-26. Both are in the main nav.
  Scenario Outline: The <page> template loads without unexpected console errors
    Given I start monitoring console errors, ignoring messages matching "Failed to load resource|\[Report Only\]"
    And I navigate directly to the path "<path>"
    And I wait for the page to settle
    Then there should be no unexpected console errors

    Examples:
      | page              | path                          |
      | home              | /                             |
      | category plp      | /category/engine              |
      | pdp               | /products/r-door-mirror-103535 |
      | search            | /search?q=turbo               |
      | parts finder      | /parts-finder                 |
      | parts by category | /parts-by-category            |
      | parts by brand    | /parts-by-brand               |
      | basket            | /basket                       |
      | login             | /login                        |
      | content page      | /about                        |
      | 404               | /products/velstar-does-not-exist |

  # IN-45 REGRESSION, feature-next-15 only (confirmed 2026-11-26): opening
  # ANY react-select dropdown crashes the page with "Application error: a
  # client-side exception has occurred" - TypeError: findDOMNode is not a
  # function (removed in React 19). Breaks the Contact form, PDP Make an
  # Enquiry and Register (Customer Type), and likely checkout's country
  # field. Staging (React 18) is fine.
  Scenario: Opening a dropdown doesn't crash the page
    Given I start monitoring console errors, ignoring messages matching "Failed to load resource|\[Report Only\]"
    And I am on the "contact" page
    And I wait for the page to settle
    When I click on the "Type of Enquiry" element
    Then there should be no unexpected console errors
    And the page title should not contain "Application error"

