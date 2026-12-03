@regression
Feature: Find a Retailer
  - Search by postcode, city or address for nearby retailers. Each result
    shows the retailer's name, distance, address (with postcode) and phone
    number, and links directly to that retailer's own page.
  - HIB-120 (live on staging and production since 2026-11-25/26): a
    retailer-type select ("hib retailers" / "hib.inspire retailers")
    filters the list and the map. It defaults to "hib retailers", or to the
    type in ?type=, which product pages set from the product they link from.
    Locations with neither type (Stockist-only or untagged) are never listed.

  # Test data (staging and production hold the same 2,177 locations and tags,
  # checked via /locations on both APIs, 2026-11-29):
  # - SK9 1BJ: Wilmslow Plumbing Supplies is hib.inspire retailer only, 0.0
  #   miles away, so it heads the inspire list and is absent from the hib list.
  # - BL5 3PD: Select Bathroom UK Ltd is Stockist-only, 0.0 miles away, so it
  #   would head either list if the filter let it through.
  # If HIB re-tag these locations, these rows change with them (see NOTES.md).


  Scenario: Search for a retailer by postcode and confirm results are returned with essential details
    Given I am on the "find-a-retailer" page
    And I dismiss the newsletter popup if present
    # 2026-10-15, www.hib.co.uk: searching before Google Maps has finished
    # loading crashes the page ("Application error", console:
    # "window.google.maps.Geocoder is not a constructor") - 6/6 framework
    # attempts searching straight after load crashed, 0/8 crashed when the
    # search waited ~8s. A minor real site race (a fast user could hit it);
    # settle first so the test checks the search itself.
    # 2026-11-29 (HIB-120): the finder now waits for the full location list
    # (~3MB, 10-15s on staging) before it can search, so wait for it first.
    And the "retailer type select" should be displayed within "45" seconds
    And I wait for the page to settle
    When I fill in the "postcode search input" input field with "SW1A 1AA"
    And I click on the "retailer search button" button
    Then the "retailer results" should be displayed
    And the "first retailer result" should be displayed
    And the "first retailer result" should contain the text "miles"


  Scenario: Clicking a retailer redirects to that retailer's own page
    Given I am on the "find-a-retailer" page
    And I dismiss the newsletter popup if present
    # 2026-10-15, www.hib.co.uk: searching before Google Maps has finished
    # loading crashes the page ("Application error", console:
    # "window.google.maps.Geocoder is not a constructor") - 6/6 framework
    # attempts searching straight after load crashed, 0/8 crashed when the
    # search waited ~8s. A minor real site race (a fast user could hit it);
    # settle first so the test checks the search itself.
    # 2026-11-29 (HIB-120): the finder now waits for the full location list
    # (~3MB, 10-15s on staging) before it can search, so wait for it first.
    And the "retailer type select" should be displayed within "45" seconds
    And I wait for the page to settle
    When I fill in the "postcode search input" input field with "SW1A 1AA"
    And I click on the "retailer search button" button
    And I click on the "first retailer result" element
    Then I should be redirected to the "retailer-page" page


  # HIB-120 QA 2 + 3. The finder only renders once the full location list
  # (~3MB) has loaded, which took 10-15s on staging (2026-11-29).
  Scenario: The retailer type select offers exactly the two retailer types and defaults to hib retailers
    Given I am on the "find-a-retailer" page
    And I dismiss the newsletter popup if present
    Then the "retailer type select" should be displayed within "45" seconds
    And the "retailer type selected value" should equal text "hib retailers"
    When I click on the "retailer type select" element
    Then I should see "2" "retailer type option" displayed
    And the "1st" "retailer type option" should contain the text "hib retailers"
    And the "2nd" "retailer type option" should contain the text "hib.inspire retailers"


  # HIB-120 QA 14. ?type=hib is covered by the product entry points below.
  Scenario Outline: The ?type= address parameter sets the starting retailer type (<query>)
    Given I navigate directly to the path "/find-a-retailer<query>"
    And I dismiss the newsletter popup if present
    Then the "retailer type select" should be displayed within "45" seconds
    And the "retailer type selected value" should equal text "<retailer type>"

    Examples:
      | query           | retailer type         |
      | ?type=inspire   | hib.inspire retailers |
      | ?type=something | hib retailers         |


  # HIB-120 QA 5, 6, 7 and 15 in one journey: the search stays inside the
  # selected type, switching type re-filters the same search without a second
  # Google lookup (the ticket's repeat-geocode fix), and the visitor's choice
  # is not overwritten by the ?type= it opened with.
  Scenario: Changing the retailer type re-filters the same search without a new postcode lookup
    Given I navigate directly to the path "/find-a-retailer?type=inspire"
    And I dismiss the newsletter popup if present
    And I start counting requests to URLs matching "GeocodeService\.Search"
    Then the "retailer type select" should be displayed within "45" seconds
    # Google Maps load race, see the first scenario.
    And I wait for the page to settle
    When I fill in the "postcode search input" input field with "SK9 1BJ"
    And I click on the "retailer search button" button
    Then the "first retailer result" should contain the text "Wilmslow Plumbing Supplies"
    When I select the "hib retailers" option from the "retailer type select" plain react-select
    Then the "retailer results list" should not contain the text "Wilmslow Plumbing Supplies"
    And the "first retailer result" should contain the text "miles"
    And exactly 1 request to URLs matching "GeocodeService\.Search" should have been made
    And the "retailer type selected value" should equal text "hib retailers"


  # HIB-120 QA 9.
  Scenario Outline: A Stockist-only location is not listed under <retailer type>
    Given I navigate directly to the path "/find-a-retailer?type=<type>"
    And I dismiss the newsletter popup if present
    Then the "retailer type select" should be displayed within "45" seconds
    And I wait for the page to settle
    When I fill in the "postcode search input" input field with "BL5 3PD"
    And I click on the "retailer search button" button
    Then the "first retailer result" should contain the text "miles"
    And the "retailer results list" should not contain the text "Select Bathroom UK Ltd"

    Examples:
      | type    | retailer type         |
      | hib     | hib retailers         |
      | inspire | hib.inspire retailers |


  # HIB-120 QA 10 + 11: the header link and the PDP's own Find a Retailer
  # button both carry the product's type.
  Scenario Outline: Find a Retailer from a <product type> product opens on <retailer type> (<entry point>)
    Given I navigate directly to the path "<product>"
    And I dismiss the newsletter popup if present
    And I wait for the page to settle
    When I click on the "<entry point>" element
    Then I should eventually be redirected to the "find-a-retailer" page
    And the current URL should contain "?type=<type>"
    And the "retailer type select" should be displayed within "45" seconds
    And the "retailer type selected value" should equal text "<retailer type>"

    Examples:
      | product type | product                       | entry point                    | type | retailer type |
      | standard     | /products/genesis-carbon-grey | Find a Retailer                | hib  | hib retailers |
      | standard     | /products/genesis-carbon-grey | product find a retailer button | hib  | hib retailers |

    # Production's catalogue has not been typed yet: on 2026-11-29 this
    # product is "type":"standard" on www.hib.co.uk (so both links go to
    # ?type=hib) but "type":"inspire" on staging. Product data, not code.
    # Remove the tag once HIB have typed their inspire products on production.
    @not-on-production
    Examples:
      | product type | product                                                 | entry point                    | type    | retailer type         |
      | inspire      | /products/solas-round-illuminated-bathroom-mirror-black | Find a Retailer                | inspire | hib.inspire retailers |
      | inspire      | /products/solas-round-illuminated-bathroom-mirror-black | product find a retailer button | inspire | hib.inspire retailers |


  # HIB-120 QA 12 + 13: links that are not product-aware go to the plain
  # finder, which opens on hib retailers.
  Scenario Outline: The <entry point> on <page> opens the finder without a retailer type
    Given I navigate directly to the path "<path>"
    And I dismiss the newsletter popup if present
    And I wait for the page to settle
    # 2026-11-29, staging: a click on the home page's header link was
    # occasionally swallowed (URL stayed "/", 2 of 4 framework attempts; a
    # standalone script navigated 4/4). Treated as an early-click race on a
    # slow page, not a site defect: the assertion is where the link lands.
    When I click on the "<entry point>" element, retrying until redirected to the "find-a-retailer" page
    Then the current URL should not contain "type="
    And the "retailer type select" should be displayed within "45" seconds
    And the "retailer type selected value" should equal text "hib retailers"

    Examples:
      | page                  | path                                                    | entry point                 |
      | the home page         | /                                                       | Find a Retailer             |
      | an inspire product    | /products/solas-round-illuminated-bathroom-mirror-black | footer find a retailer link |


  # HIB-120 QA 4.
  Scenario: The retailer type select and postcode search fit a phone-width screen
    Given I resize the browser to a "mobile" viewport
    And I am on the "find-a-retailer" page
    And I dismiss the newsletter popup if present
    Then the "retailer type select" should be displayed within "45" seconds
    And the "postcode search input" should be displayed
    And the "retailer search button" should be displayed
    And the page should not scroll horizontally
