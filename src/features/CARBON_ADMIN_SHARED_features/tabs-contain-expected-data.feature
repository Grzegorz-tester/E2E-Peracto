@regression
Feature: Admin Tabs Contain Expected Data

  # Sweeps every nav tab in the Peracto admin and confirms it lands on
  # the right page (correct heading) and shows real content or the site's
  # own genuine empty-state message - never just a heading on its own.
  # Reused across the whole nav via generic "page heading" (//h1), "table
  # row" (//tbody/tr) and "no results message" keys in common.json - every
  # one of these list pages renders a plain HTML table with the same
  # "No results found for the filters applied" empty state, so the same
  # three selectors work unmodified for all of them.
  #
  # CONFIRMED (live, 2026-08-19): checking only "the 'table row' should be
  # displayed" would wrongly fail a page that's genuinely, legitimately
  # empty (e.g. Orders with no orders yet). Checking only the heading would
  # wrongly pass a page whose content silently failed to load (e.g. a 500
  # fetching the list) while its heading/shell still rendered. Requiring
  # EITHER real rows OR the confirmed-genuine empty message catches both:
  # a broken page satisfies neither and correctly fails. Row/order counts
  # for some sections (Product Variants, Orders) also genuinely differ
  # between staging and production, and change over time even within one
  # environment - this check is agnostic to that rather than asserting a
  # specific state per environment.
  #
  # CONFIRMED SITE QUIRK (live, 2026-08-19): a nested nav item (anything
  # under the Products/Content/Users/Configuration groups) renders with a
  # stale bounding box that overlaps unrelated content further down the
  # sidebar until its parent group has been clicked at least once - clicking
  # a nested item directly resolves the click onto whatever happens to sit
  # at that leftover position instead (confirmed via elementFromPoint: a
  # click aimed at "All Users" silently landed on "Configuration"). Clicking
  # the parent group first repositions everything correctly. Every nested
  # item below clicks its parent group(s) first for exactly this reason -
  # don't drop those steps thinking they're redundant.
  #
  # Top-level items (e.g. Orders) have no parent group and
  # don't need this. Dashboard and Settings are excluded from the
  # data-outlines below and covered by their own scenarios instead - neither
  # is a list page at all (no table, so the row-or-empty-message check
  # doesn't apply).
  #
  # Remember: every click on this admin frontend must be "click precisely"
  # (non-forced) - force-clicking silently does nothing here (see
  # logging-in.feature).

  Background:
    Given I am navigating the page as a "admin" user

  # Rows removed 2026-11-22 (Promotions, Locations, every Products/Content/Users/Configuration list except Navigation and Countries, User Groups, Product Variants, Attributes and Forms lists): first-item-redirects.feature opens the same lists with the same tags and fails when a list shows neither rows nor its empty state.
  Scenario Outline: The "<nav item>" top-level tab loads with its expected heading and real content or a genuine empty state
    When I click precisely on the "<nav item>" element
    Then I should be redirected to the "<page id>" page
    And the "page heading" should contain the text "<heading>"
    And the "table row" should be displayed or the "no results message" should be displayed

    @requires-commerce
    Examples:
      | nav item   | page id    | heading    |
      | Orders     | orders     | Orders     |

  Scenario Outline: The "<parent>" > "<nav item>" tab loads with its expected heading and real content or a genuine empty state
    When I click precisely on the "<parent>" element
    And I click precisely on the "<nav item>" element
    Then I should be redirected to the "<page id>" page
    And the "page heading" should contain the text "<heading>"
    And the "table row" should be displayed or the "no results message" should be displayed

    Examples:
      | parent        | nav item           | page id            | heading            |
      | Configuration | Navigation         | navigation         | Navigation         |

    # Commerce-only rows split into their own @requires-commerce block (2026-12-08):
    # content-only tenants (Jigsaw24 Services/Media) have no Products, Orders,
    # Promotions, Locations, Shipping Services or Countries sections at all.
    @requires-commerce
    Examples:
      | parent        | nav item           | page id            | heading            |
      | Configuration | Countries          | countries          | Countries          |

  Scenario: The Dashboard tab loads with its own recent-orders widget rather than a list table
    Then the "page heading" should contain the text "Dashboard"

  Scenario: The Settings tab loads as a configuration form rather than a list table
    When I click precisely on the "Configuration" element
    And I click precisely on the "Settings" element
    Then I should be redirected to the "settings" page
    And the "page heading" should contain the text "Settings"
