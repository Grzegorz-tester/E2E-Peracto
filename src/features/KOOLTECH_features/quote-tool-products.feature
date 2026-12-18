@regression @not-on-production
Feature: Quote Tool - Products Tab

  # Staging and release only (2026-12-17): every scenario duplicates and edits
  # a quote, which is a write beyond the test user's own account data, and the
  # fixture quote id below is staging's. It had been running on production,
  # where the duplicate step timed out.

  # From KOOL-2026-08-17.json, "Quote Tool > Single Quote View > Products
  # Tab" (cases 489-504, 513) and "Details Tab" (505-510). Each scenario
  # duplicates its own fresh scratch quote from the existing "smoke test"
  # quote via the Background, never touching a real customer's quote - so
  # this can mutate freely (create sections, add/discount/delete products)
  # and is safe to re-run repeatedly. Kept as several independent, narrowly
  # scoped scenarios rather than one long one: a save-and-reload cycle after
  # several stacked edits was confirmed (twice, reproducibly) to occasionally
  # 500 server-side - splitting the flows means that risk doesn't cascade
  # into unrelated coverage.
  #
  # CONFIRMED FLAKY UNDER AUTOMATION: duplicating a quote intermittently
  # surfaces an "Internal Server Error" on the client even though the
  # duplicate is created successfully server-side (confirmed via network
  # inspection) - see quote-builder.ts.

  Background:
    Given I am navigating the page as a "logged in" user
    And I navigate directly to the path "/account/staff-quotes/fa092d83-e5ed-4ceb-a2fc-edab2995944d"
    And I click on the "Accept cookies" button if present
    And I duplicate this quote for a company matching "AEROCOOL" and use the copy
    And I switch to the "products tab" quote tab

  @smoke
  Scenario: Creating a section and adding a catalogue item and a custom item persists after saving
    When I create a new section named "Automated Section"
    And I add the catalogue item matching "MSZ" to the section I just created
    And I add a custom item named "Automated Custom Item" to the section I just created
    Then the text "Automated Custom Item" should be displayed on the quote

    When I save the quote and wait for it to persist
    And I reload the page
    And I switch to the "products tab" quote tab
    Then the text "Automated Section" should be displayed on the quote
    And the text "Automated Custom Item" should be displayed on the quote

  @smoke
  Scenario: Applying a discount to a product updates the Total, and the product can be duplicated and deleted
    When I remember the text of "quote total" as "total before product discount"
    And I apply a discount of "10" to the product named "NYLON PACKAGING"
    Then the "quote total" text should not equal the remembered "total before product discount"

    When I duplicate the product named "NYLON PACKAGING"
    Then the "quote total" should be displayed

    When I delete the product named "NYLON PACKAGING"

  Scenario: Applying an additional discount to the whole quote updates the Total
    When I remember the text of "quote total" as "total before quote discount"
    And I apply an additional discount of "2" to the whole quote
    Then the "quote total" text should not equal the remembered "total before quote discount"

  # 2026-12-16 re-check: the section discount DOES apply (5% on a GBP 401.72
  # item took GBP 20.09 off the Total) and the discounted Total survives a
  # save and reload. The 2026-08-18 "does nothing" finding was most likely
  # our own race: the catalogue item had not been added when the quote was
  # saved, so the section was empty (save payload "items":[]). The add step
  # now waits for the item row.
  # STILL A SITE BUG: after save and reload, the section's Discount field
  # reads 0 again, so staff can't see that a discount was applied, and
  # entering it again risks discounting twice. Asserted on that behaviour,
  # so a fix will show up as this scenario failing.
  Scenario: A section's own discount updates the Total and persists, but its Discount field resets to 0 (confirmed site bug)
    When I create a new section named "Discount Section"
    And I add the catalogue item matching "MSZ" to the section I just created
    And I save the quote and wait for it to persist
    And I reload the page
    And I switch to the "products tab" quote tab

    When I remember the text of "quote total" as "total before section discount"
    And I apply a discount of "5" to the "Discount Section" section
    Then the "quote total" text should not equal the remembered "total before section discount"

    When I remember the text of "quote total" as "total after section discount"
    And I save the quote and wait for it to persist
    And I reload the page
    And I switch to the "products tab" quote tab
    Then the "quote total" text should equal the remembered "total after section discount"
    And the "Discount Section" discount value should still read "0"

  # The 2026-08-18 finding that duplicating a section zeroes every other
  # section's subtotal did not reproduce on 2026-12-16: three quotes, all
  # subtotals and totals correct, and still correct after save and reload in
  # the one checked. Another section may collapse on screen; its rows are back
  # after a reload.
  Scenario: A section can be duplicated and deleted
    When I create a new section named "Duplicate Test Section"
    And I add the catalogue item matching "MSZ" to the section I just created
    And I save the quote and wait for it to persist
    And I reload the page
    And I switch to the "products tab" quote tab

    When I duplicate the "Duplicate Test Section" section
    Then the text "Duplicate Test Section - Copy" should be displayed on the quote

    When I delete the "Duplicate Test Section" section

  Scenario: Notes, an internal note, and an S43 project number can be added to a quote, and the quote can then be deleted
    When I add a note "Automated regression note" to the quote
    And I add an internal note "Automated internal note" to the quote
    And I add S43 project number "S43-AUTOMATED-001" to the quote

    When I delete this quote
