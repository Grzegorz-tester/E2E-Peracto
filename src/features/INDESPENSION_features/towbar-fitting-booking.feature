@regression
Feature: Towbar fitting booking

  # Covers the manual test plan's remaining "Towbar Fitting - booking form"
  # and "Towbar & Wiring Kit Finder" cases, picking up where
  # towbar-vehicle-search.feature intentionally stopped (that file is
  # scoped to the search filter fields only). The exact real flow below
  # was provided directly after live verification, not guessed at - a
  # previous pass got stuck on "Search towbars" appearing to do nothing
  # because it never looked for the confirmation modal it actually opens.
  #
  # CONFIRMED LIVE (2026-08-21): submitting the vehicle search opens an
  # "Is this your vehicle?" modal, not an inline results list. Confirming
  # it lands on /towbars/comparison, which shows the resolved fitting
  # Centre (derived from the postcode entered - there is no separate
  # centre-picker dropdown/listbox, "Change Centre" just re-opens the same
  # postcode field) alongside recommended towbars for that vehicle.
  # Selecting one goes to that towbar's own PDP, which carries a date/time
  # fitting-booking widget (product-fitting-datepicker) entirely separate
  # from the storefront's ordinary basket/checkout flow - this booking is
  # submitted through its own dedicated widget and popups, never touching
  # the basket.
  #
  # CONFIRMED LIVE: the PDP's two tabs (one per towbar variant) both render
  # their own copy of this whole widget simultaneously in the DOM rather
  # than unmounting the inactive one - every mapping selector below that
  # could otherwise match both needs ":visible" to resolve to the active
  # tab's copy only (confirmed live: without it, several steps throw a
  # Playwright strict-mode violation instead of a real failure).
  #
  # CONFIRMED LIVE: the nearest/current week's slots can be entirely
  # disabled (every time greyed out) while a later week's are genuinely
  # bookable - consistent with the manual test plan's "post-Wednesday
  # midnight" cutoff case, though the exact cutoff rule itself wasn't
  # independently reverse-engineered here, just its visible effect.
  # Selecting the LAST available week deliberately avoids landing on a
  # cutoff-blocked one, using the "last" option added to the shared
  # "... listbox" step (form.ts) for exactly this reason - hardcoding a
  # numeric position instead would silently start picking the wrong week
  # as the number of weeks offered shifts over time.
  #
  # NOT COVERED: no wiring-kit selection step exists anywhere in this flow
  # - confirmed live, "Fitting included" is the only related messaging on
  # both the comparison table and the PDP, and the page's own FAQ copy says
  # wiring kits are supplied and fitted "on the day" rather than chosen
  # during booking. The manual plan's wiring-kit case has no live
  # equivalent to automate here. A confirmation EMAIL is also not checked -
  # no test-inbox pattern exists elsewhere in this repo to build one on,
  # and inventing that infrastructure is out of scope for this pass; the
  # on-page "Booking Confirmation" popup and the final redirect to
  # /towbar-booking-complete are covered instead, as the observable proof
  # the booking succeeded.
  #
  # CORRECTION to this file's own previous revision: the booking scenario
  # used to navigate directly to "towbar-fixed-flange-pdp" by URL, and
  # "zero enabled Fitting slot candidates across every week" was wrongly
  # attributed to genuine slot exhaustion or a selector problem. Neither
  # was true - confirmed live: direct URL navigation to a towbar PDP shows
  # a "may not be compatible with your vehicle" warning and the fitting
  # date/time widget never properly renders (0 comboboxes, no "Select your
  # preferred date" text) because the widget depends on vehicle context
  # set during the real search flow, which a direct navigation skips
  # entirely. Reached via the real flow (this Background, then selecting
  # a recommended towbar), the exact same "Fitting slot" selector and
  # week-selection step both work correctly - confirmed live, the week
  # trigger's own visible text changes from one real date range to
  # another after selecting an option, and the last week option
  # genuinely has real, mostly-enabled slots (this vehicle/centre
  # combination's first recommended towbar happens to be
  # "towbar-fixed-flange-pdp" itself, confirmed live).
  #
  # 2026-12-02: the real booking submission is commented out on request, so
  # no environment books a real fitting appointment any more. The last
  # scenario fills the whole form and stops at "Confirm Your Booking",
  # asserting it is displayed and enabled. To book for real again, restore
  # the commented-out steps at the end of that scenario.

  Background:
    Given I am on the "towbars" page
    When I select the "AUDI" option from the "Make dropdown" listbox
    And I select the "A4" option from the "Model dropdown" listbox
    And I select the "2003" option from the "Year dropdown" listbox
    And I select the "Avant Estate" option from the "Body type dropdown" listbox
    And I fill in the "Postcode input" input field with "PO7 6QX"
    And I click on the "Search towbars button" button
    And I click on the "Yes, this is my vehicle" button
    Then I should be redirected to the "towbar-comparison" page

  Scenario: Vehicle search resolves a fitting centre and recommended towbars
    Then the "Centre" should be displayed
    And the "Select towbar button" should be displayed

  Scenario: Selecting a recommended towbar leads to its own PDP with a fitting date/time picker
    When I click on the "1st" "Select towbar button" button
    Then the current URL should contain "/products/"
    And the "Fitting week dropdown" should be displayed

  Scenario: Completing the fitting-booking form enables Confirm Your Booking
    # CORRECTION (2026-08-27): earlier revisions of this scenario (and the
    # postcode-retry step it now uses) were built on a "genuine inventory
    # exhaustion" theory - confirmed live, more than once, that every week
    # of a centre's calendar showed 0/10 enabled slots. That theory was
    # wrong. The real cause, found by instrumenting
    # selectOptionWithEnabledCandidate in form.ts directly: each slot
    # button renders as visible immediately but starts out disabled - the
    # real availability data loads asynchronously ~1-1.5s later. The old
    # code checked isEnabled() exactly once, right after the visibility
    # wait, so it always caught every candidate mid-load and reported zero
    # availability even with 85%+ real availability confirmed live on the
    # very first postcode tried. Fixed in form.ts by polling isEnabled()
    # for a few seconds instead of checking once - re-tested live, now
    # succeeds on the first postcode, no fallback needed.
    #
    # The postcode-retry step below is kept as-is (harmless, genuine
    # defence-in-depth against real exhaustion if it ever does happen) but
    # is no longer required to make this scenario pass reliably.
    When I search for a vehicle with the details below, retrying with each postcode in "PO7 6QX, LS10 1TD, BL3 2RY, DE24 8ST, B62 9JE" until the "Fitting week dropdown" listbox has an option with an enabled "Fitting slot" candidate:
      | Make dropdown      | AUDI         |
      | Model dropdown     | A4           |
      | Year dropdown      | 2003         |
      | Body type dropdown | Avant Estate |
    # Production requires a wiring kit before "Continue to Booking" enables
    # ("You must select a wiring kit to proceed", confirmed live 2026-09-29).
    # Select only marks the kit as chosen, it does not add anything to the
    # basket (checked live, still 0 items). Staging has no picker, so this is
    # "if present".
    And I click precisely on the "Wiring kit select button" button if present
    And I click on the first enabled "Fitting slot" button
    # CONFIRMED LIVE: the plain "I click on the ... button" step's
    # force:true can fire before this button's own re-render (from
    # disabled to enabled, triggered by the slot click above) has actually
    # settled, silently no-opping the click with no error. "I click
    # precisely" (non-forced) keeps Playwright's own actionability wait
    # intact, including the enabled check, which is what's needed here.
    And I click precisely on the "Continue to Booking" button
    And I fill in the "Full Name" input field with "Velstar Test"
    And I fill in the "Booking email" input field with a unique guest email
    And I fill in the "Booking phone" input field with "07377777777"
    And I fill in the "Booking note" input field with "Velstar Test - automated QA, please ignore."
    And I check the "Booking terms checkbox"
    # Stop before the real booking is sent (commented out 2026-12-02).
    Then the "Confirm Your Booking" should be displayed
    And the "Confirm Your Booking" should be enabled
    # And I click on the "Confirm Your Booking" button as the final real submission
    # Then the "Confirm Your Booking" should not be displayed
    # When I click on the "Finish" button
    # Then I should be redirected to the "towbar-booking-complete" page
