@regression
Feature: Header functionality


  Scenario: Verify presence of header elements for a Guest user
    Given I am navigating the page as a "guest" user
    Then the "Contact Us email" should be displayed
    And the "contact phone number" should be displayed
    And the "VAT toggle" should be displayed
    And the "Sign In button" should be displayed
    And the "user name" should not be displayed
    And the "Sign Out button" should not be displayed


  # CONFIRMED SITE BEHAVIOUR (live, 2026-08-21): the VAT toggle only renders
  # for guests - a logged-in account customer always sees Excl. VAT pricing
  # with no toggle at all (0 matches for [data-testid='switch__indicator']
  # once signed in). The previous version of this scenario expected it
  # displayed for a logged-in user too and simply timed out.
  Scenario: Verify presence of header elements for a Logged-in user
    Given I am navigating the page as a "logged in" user
    Then the "Contact Us email" should be displayed
    And the "contact phone number" should be displayed
    And the "VAT toggle" should not be displayed
    And the "user name" should be displayed
    And the "Sign Out button" should be displayed
    And the "Sign In button" should not be displayed


  # "Download Catalogue" previously asserted a redirect to
  # "technical-documents" - that's a different link entirely (in the
  # footer). The header icon's real href is /catalogues, confirmed live.
  Scenario Outline: Verify redirection from the "<icon>" header icon
    Given I am on the "<page>" page
    When I click on the "<icon>" icon
    Then I should be redirected to the "<redirection>" page

    Examples:
      | page | icon               | redirection |
      | home | Branch Finder      | branches    |
      | home | Download Catalogue | catalogues  |
      # 2026-11-22: Basket row removed, covered by basket-interactions.feature (header Basket icon -> basket page).


  Scenario Outline: Verify search box functionality for existing products - "<product name>"
    Given I am on the "home" page
    When I fill in the "Search bar" input field with "<product name>"
    And I click on the "magnifier glass" element
    # Confirmed live (2026-08-27): this redirect can just be slow, not
    # broken - "eventually" gives it up to 30s instead of the plain step's
    # 15s default.
    Then I should eventually be redirected to the "search" page
    And the "title" should contain the text "<title>"
    And the "products cards" should be displayed

    Examples:
      | product name  | title         |
      | plant trailer | plant trailer |
      | ISPJ001       | ISPJ001       |


  # IND-831 (Next 15.5.28 / React 19). Ported from Benchmarx BEN-389 (after
  # the same upgrade, /search?q=<term> ignored the term and listed every
  # product). The outline above only reaches results through the search box;
  # this loads the URL directly and reloads it, and checks every result
  # really matches. CONFIRMED 2026-12-02 on staging and production:
  # 'Results for "jockey" (32)', all 15 first-batch names contain "jockey".
  Scenario: Opening and reloading a search URL keeps the search term
    Given I navigate directly to the path "/search?q=jockey"
    And I wait for the page to settle
    Then the "title" should contain the text "Results for "jockey""
    And the "search result names" should all contain the text "jockey"
    When I reload the page
    And I wait for the page to settle
    Then the "title" should contain the text "Results for "jockey""
    And the "search result names" should all contain the text "jockey"


  Scenario Outline: Verify search box functionality for non-existing products
    Given I am on the "home" page
    When I fill in the "Search bar" input field with "<product name>"
    And I click on the "magnifier glass" element
    Then I should eventually be redirected to the "search" page
    And the "title" should contain the text "<title>"
    And the "products amount" should contain the text "can't find any results"

    Examples:
      | product name         | title                |
      | non existent product | non existent product |


  # Replaced the previous "Marine Trailer" -> coasterNanoMarineTrailer
  # example - that exact PDP no longer exists; confirmed live the same
  # search term now resolves to a different marine trailer SKU.
  Scenario Outline: Verify search box functionality using Algolia autocomplete
    Given I am on the "home" page
    When I fill in the "Search bar" input field with "<product name>"
    Then the "search results" should be displayed
    When I click on the "1st" "search result" element
    Then I should be redirected to the "<product>" page

    Examples:
      | product name   | product         |
      | Marine Trailer | marineTrailerPdp |


  # Previously only tested 3 of the drawer's 7 real items (Towbars was
  # commented out); the other 3 (Trailer Hire, Offers, Services) weren't
  # tested at all. Extended to the full, live nav - confirmed 2026-08-21.
  #
  # "Services" deliberately excluded from this outline - confirmed live it
  # isn't a direct link like its siblings: it's a submenu-expanding button
  # (data-testid 'navigation-drawer-sheet__link-5', a <button>, not an <a>).
  # Clicking it opens a sub-tier (a back-button plus 4 "current-tier-link-N"
  # items) instead of navigating anywhere, so "should be redirected to a
  # services page" doesn't apply to it. Its own visibility is still covered
  # by menu-draw.feature's "Verify menu elements for:" outline.
  # Confirmed live (2026-08-27): "I click on the ... element"'s force:true
  # is flaky here specifically - the drawer's own opening backdrop overlay
  # (a fixed, full-screen, animated div) can still be mid fade-out when the
  # click fires, and force skips Playwright's "receives events" wait that
  # would otherwise hold off until the overlay stops intercepting. A forced
  # click during that window lands on the overlay instead of the menu link
  # (confirmed via elementFromPoint at the click coordinates), so the drawer
  # stays open instead of navigating. "I click precisely" (non-forced) is
  # unaffected - it waits out the overlay like any other actionability
  # check - confirmed live, reliable across repeat runs.
  Scenario Outline: Verify redirection from the "<menu element>" menu element in the header (may fail if the staging firewall blocks the run)
    Given I am on the "home" page
    # Retry the Menu click until the drawer is really open (2026-09-29):
    # on production an early click is sometimes swallowed before the header
    # hydrates, leaving no drawer at all ("no element matched" for every
    # drawer link, confirmed in the first production runs).
    When I click on the "Menu" element, retrying until the "open menu drawer" is displayed
    And I click precisely on the "<menu element>" element
    # "eventually" (30s): on 1-5-0 (2026-11-16) Trailer Hire reached /to-hire
    # just after the plain step's 15s, a slow navigation, not a broken link.
    Then I should eventually be redirected to the "<redirection>" page

    # 2026-09-29: the drawer's items differ by environment (confirmed live):
    # staging has Offers (+ Services), production has News instead.
    # Careers is on both. The menu keys in common.json are now scoped to the
    # open drawer by text - the old navigation-drawer-sheet__link-N testids
    # belong to the desktop header bar behind the drawer's backdrop, which
    # is what "intercepts pointer events" on production, and N shifts with
    # the item list anyway.
    Examples:
      | menu element  | redirection    |
      | Trailers      | trailers       |
      # 2026-11-22: Trailer Parts row removed, same landing-hub template as Trailers (see shop-plp.feature). Used Trailers kept: it is the Algolia PLP.
      | Trailer Hire  | trailer-hire   |
      | Towbars       | towbars        |
      | Used Trailers | used-trailers  |
      | Careers       | careers        |

    @production-only
    Examples:
      | menu element  | redirection    |
      | News          | news           |


  # Staging only (confirmed live 2026-09-29): "Offers" in the drawer opens a
  # second tier ("View All", "E-Bike Carrier") instead of navigating, so it
  # needs its own two-click path. Production has no Offers item at all.
  @not-on-production
  Scenario: Verify redirection from the "Offers" menu element in the header, via its "View All" sub-menu link
    Given I am on the "home" page
    When I click on the "Menu" element, retrying until the "open menu drawer" is displayed
    And I click precisely on the "Offers" element
    And I click precisely on the "menu drawer View All" element
    Then I should be redirected to the "special-offers" page
