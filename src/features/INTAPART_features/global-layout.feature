@regression
Feature: Global layout

  # IN-45: Benchmarx BEN-390 equivalent (React 19 / Next 15 client crashes).
  # One row per page template. A Next.js client crash replaces the page with
  # "Application error: a client-side exception has occurred" and sets it as
  # the page title (confirmed 2026-12-04 on staging /parts-by-category), so
  # these assert on that rather than on console errors (console checks were
  # removed 2026-12-04 at the user's request).
  #
  # /parts-by-category and /parts-by-brand are left out on purpose: both crash
  # everywhere (a known issue the client won't fix, 2026-12-07, see NOTES.md).
  Scenario Outline: The <page> template loads without crashing
    Given I navigate directly to the path "<path>"
    And I wait for the page to settle
    Then the page title should not contain "Application error"
    And the "application error" should not be displayed

    Examples:
      | page              | path                             |
      | home              | /                                |
      | category plp      | /category/engine                 |
      | pdp               | /products/r-door-mirror-103535   |
      | search            | /search?q=turbo                  |
      | parts finder      | /parts-finder                    |
      | basket            | /basket                          |
      | login             | /login                           |
      | content page      | /about                           |
      | 404               | /products/velstar-does-not-exist |

  # IN-45 REGRESSION, feature-next-15 only (confirmed 2026-11-26): opening
  # ANY react-select dropdown crashes the page with "Application error: a
  # client-side exception has occurred" - TypeError: findDOMNode is not a
  # function (removed in React 19). Breaks the Contact form, PDP Make an
  # Enquiry and Register (Customer Type), and likely checkout's country
  # field. Staging (React 18) is fine. FIXED on feature-next-15 by
  # 2026-12-04 (dropdown opens with its options, no page errors); kept as a
  # regression guard.
  Scenario: Opening a dropdown doesn't crash the page
    Given I am on the "contact" page
    And I wait for the page to settle
    When I click on the "Type of Enquiry" element
    And I wait for the page to settle
    Then the page title should not contain "Application error"
    And the "application error" should not be displayed
