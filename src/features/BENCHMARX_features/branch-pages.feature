@regression
Feature: Branch detail pages

  # BEN-379 (Next.js 15 upgrade) BR-04, BR-05, BR-07, BK-07 (branch entry
  # point). Built 2026-11-11 from a live inspection of staging.
  #
  # R2: on next-15 every branch page (e.g. /branches/leeds)
  # renders, then a server action POST fails and the page is replaced by the
  # Peracto 500 page; the console shows "An unexpected response was
  # received from the server". The HTTP status is still 200, so the
  # scenarios assert the content and the console, not just the status.
  #
  # Pre-existing on staging (not BEN-379): with location permission denied,
  # Get directions links to origin=undefined,undefined. Not asserted.

  # BEN-358 (2026-12-03): every branch page was rebuilt to the SEO team's
  # wireframe (Option A) and released to staging with 3.5.0 (BEN-397). The
  # scenarios follow the client-approved version of 2026-11-25: hero with
  # "Your local Benchmarx branch", "Book a free consultation" first and
  # "Trade customer" second, contact card with Get directions and Send a
  # message, then At this branch, reviews, Finding us, What to expect, Trade
  # customers, nearby branches, Explore next, opening hours. The old
  # "Enlarge map" link was dropped in the rebuild. what3words stays only in
  # the "Contact this branch" sidebar (removed from the hero card and the
  # map block on request).
  #
  # Console errors on this page are checked by global-layout.feature (GL-05).
  # BR-04: every branch page is the same template fed by the same data, so
  # one branch (Leeds Elland Road, also used by BK-07) is enough. Was ten
  # branches across the regions until 2026-11-22.
  Scenario: A branch page hero shows the branch name, address, phone, email and opening status
    Given I navigate directly to the path "/branches/leeds"
    And I wait for the page to settle
    Then the "branch hero subtitle" should be displayed
    And the "branch heading" should contain the text "Kitchens & Joinery in Leeds"
    And the "branch intro" should be displayed
    And the "branch contact card" should contain the text "Leeds Elland Road"
    And the "branch open status" should be displayed
    And the "branch address" should contain the text "LS11 0EY"
    And the "branch telephone" should have attribute "href" containing "tel:"
    And the "branch email" should have attribute "href" containing "mailto:"
    And the "branch contact card" should not contain the text "what3words"

  # BR-05 and the BEN-358 CTA changes: consultation first, trade second, the
  # same "Book a free consultation" wording on every booking link, and the
  # contact card's directions and message links.
  Scenario: The branch page calls to action link to booking, trade, directions and email
    Given I navigate directly to the path "/branches/leeds"
    And I wait for the page to settle
    Then the "1st" "branch hero buttons" should contain the text "Book a free consultation"
    And the "2nd" "branch hero buttons" should contain the text "Trade customer"
    And the "branch trade customer button" should have attribute "href" with value "/trade-customers"
    And the "consultation links" should all contain the text "Book a free consultation"
    And the "branch opening hours consultation button" should be displayed
    And the "Get directions" should have attribute "href" containing "google.com/maps/dir"
    And the "Get directions" should have attribute "target" with value "_blank"
    And the "Send a message" should have attribute "href" containing "mailto:"

  # BEN-358: the branch-specific and shared sections all render from branch
  # data. Leeds is a Travis Perkins branch, so the co-location callout shows.
  Scenario: A branch page shows its services, reviews, location, consultation, trade, nearby branches and hours
    Given I navigate directly to the path "/branches/leeds"
    And I wait for the page to settle
    Then I should see at least 1 "branch service cards" displayed
    And the "branch reviews heading" should contain the text "Leeds Elland Road - What customers say about Benchmarx"
    And the "branch location heading" should contain the text "Finding us in Leeds"
    And the "branch map marker" should be displayed within "20" seconds
    And the "branch full address" should contain the text "LS11 0EY"
    And the "branch general information" should be displayed
    And the "branch location" should not contain the text "what3words"
    And the "branch co-location" should contain the text "Travis Perkins"
    And the "branch consultation section heading" should contain the text "What to Expect"
    And the "branch consultation section button" should be displayed
    And the "branch trade heading" should contain the text "Leeds"
    And the "branch trade text" should be displayed
    And I should see at least 1 "branch trade links" displayed
    And I should see at least 1 "nearby branches" displayed
    And I should see at least 1 "branch next steps links" displayed
    And the "branch Monday hours" should contain the text "Monday"
    And the "branch Sunday hours" should contain the text "Sunday"
    And the "branch opening hours disclaimer" should contain the text "bank holidays"
    And the "branch why" should be displayed

  # A nearby branch card opens that branch's own page.
  Scenario: A nearby branch card opens that branch's page
    Given I navigate directly to the path "/branches/leeds"
    And I wait for the page to settle
    When I click on the "1st" "nearby branches" element
    Then I should be redirected to the "branch" page
    And the current URL should not contain "/branches/leeds"
    And the "branch heading" should contain the text "Kitchens & Joinery in"

  # BK-07: booking from a branch page skips step 1. The button carries the
  # branch's calendar id, so the form opens on the consultation type step
  # with the branch already chosen.
  Scenario: The branch page's consultation button opens the booking form with the branch chosen
    Given I navigate directly to the path "/branches/leeds"
    And I wait for the page to settle
    When I click on the "branch consultation button" button
    Then I should be redirected to the "book-a-consultation" page
    And the current URL should contain "branchName=Leeds+Elland+Road"
    And the "step heading" should contain the text "Leeds Elland Road branch"

  # BR-07: an unknown branch must be a branded 404, not a 500.
  Scenario: An unknown branch URL shows the branded 404 page with a 404 status
    Given I navigate directly to the path "/branches/does-not-exist"
    Then the "not found page" should be displayed
    And requesting the path "/branches/does-not-exist" should return status 404
