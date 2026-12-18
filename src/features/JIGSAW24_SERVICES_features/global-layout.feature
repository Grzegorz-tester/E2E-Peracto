@regression
Feature: Global layout - header, navigation bar and footer

  # Built 2026-12-08 from a live inspection of staging.jigsaw24services.pub.
  # A Peracto Next.js content site (no basket, account or checkout): header
  # with a utility bar (Jigsaw24 / Jigsaw24 Media), brand bar (Menu, logo,
  # search, SHOP PRODUCTS, GET IN TOUCH) and a navigation bar of five hub
  # pages; footer with Pages / Useful links / Contact us columns.
  #
  # CONFIRMED 2026-12-08 (expected red until staging gets the redirect):
  # "GET IN TOUCH" links to /contact, which is a 404 on staging. Live
  # www.jigsaw24.com answers /contact with a 308 to /about/contact-us, so
  # staging is missing that redirect (same CTA in every menu drawer tier).

  @smoke
  Scenario: The header shows the logo, search, navigation and call-to-action buttons
    Given I am on the "home" page
    Then the "header logo" should be displayed
    And the "header search input" should be displayed
    And the "Shop Products button" should be displayed
    And the "Get in Touch button" should be displayed
    And the "Jigsaw24 Media link" should have attribute "href" containing "media.jigsaw24.com"
    And the "Shop Products button" should have attribute "href" containing "store.jigsaw24.com"
    And all "header links" links should resolve without an error

  Scenario Outline: The navigation bar's "<link>" opens the <page> page
    Given I am on the "home" page
    And I wait for the page to settle
    When I click on the "<link>" link
    Then I should be redirected to the "<page>" page
    And the "breadcrumb" should be displayed

    Examples:
      | link              | page         |
      | nav Insights      | insights     |
      | nav Solutions     | solutions    |
      | nav Services      | services     |
      | nav Partnerships  | partnerships |
      | nav Customers     | customers    |

  # Expected red on staging: see the header comment (/contact is a 404).
  Scenario: The header "Get in Touch" button opens the contact page
    Given I am on the "home" page
    And I wait for the page to settle
    When I click on the "Get in Touch button" link
    Then I should be redirected to the "contact-us" page
    And the "enquiry form" should be displayed

  Scenario: The header logo returns to the homepage
    Given I am on the "solutions" page
    And I wait for the page to settle
    When I click on the "header logo" link
    Then I should be redirected to the "home" page

  @smoke
  Scenario: The footer's links resolve
    Given I am on the "home" page
    Then the "footer" should be displayed
    And all "footer links" links should resolve without an error
    And the "footer social links" should be displayed
    And the "footer company details" should contain the text "Registered Company No."
    And the "footer sitemap link" should be displayed

  # The footer "Subscribe" is a link to the preference centre on the live
  # www.jigsaw24.com, not a form on this site.
  Scenario: The footer newsletter "Subscribe" goes to the preference centre
    Given I am on the "home" page
    Then the "newsletter subscribe link" should have attribute "href" containing "/about/preferences"

  # Staging logs nothing but the requests this suite itself blocks
  # (Cookiebot, via BLOCK_REQUEST_HOSTS), so anything else is new.
  Scenario Outline: The <page> template loads without unexpected console errors
    Given I start monitoring console errors, ignoring messages matching "Failed to load resource|googletagmanager|google-analytics|hotjar|linkedin|clarity|sppopups|Third-party cookie|Permissions policy"
    And I navigate directly to the path "<path>"
    And I wait for the page to settle
    Then there should be no unexpected console errors

    Examples:
      | page          | path                                              |
      | home          | /                                                 |
      | hub           | /solutions                                        |
      | content       | /solutions/cyber-security                         |
      | article list  | /resources/articles                               |
      | resource      | /resource/providing-ipads-to-care-homes-with-nhsx |
      | contact       | /about/contact-us                                 |
      | search        | /search?q=apple                                   |
      | sitemap       | /sitemap                                          |
      | 404           | /this-page-does-not-exist-velstar                 |
