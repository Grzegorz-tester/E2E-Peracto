@regression
Feature: Clicking The First Item In Each Tab Redirects Correctly

  # For every admin section with a list, clicks the first item and confirms
  # it lands on a genuine detail/edit page for that specific item - not just
  # "some page", but the right kind of page with the right kind of heading.
  # Item IDs are live data and can change, so this checks the URL contains
  # the section's own path (e.g. "/products/") rather than an exact ID, and
  # that a heading element actually renders.
  #
  # CONFIRMED (live, 2026-08-19): most sections use "/{route}/{id}" with a
  # numeric ID and an <h1> heading. Four Content sub-types (Pages, Articles,
  # Templates, Elements) instead use "/content/edit/{type}/{id}" and render
  # their heading as an <h2>, not an <h1> - "content edit heading" in
  # common.json covers those. Element Areas/User Groups/Tasks use a slug
  # instead of a numeric ID but still fit the "/{route}/{slug}" + <h1>
  # pattern. Product Variants nests under its parent product instead
  # ("/products/{id}/variants/{variantId}").
  #
  # CONFIRMED (live, 2026-08-19): whether a given section actually HAS any
  # rows differs by project/tenant and changes over time (e.g. KOOL's
  # Redirects has real data, Indespension's is currently empty) - this is
  # shared across every Peracto admin project, so it can't assume every
  # section always has content everywhere. "if present" only clicks the
  # first item when one actually exists; the current-URL check then accepts
  # EITHER a real navigation OR the list's own confirmed-genuine empty-state
  # message, so a genuinely-empty section passes rather than being treated
  # as a failure, while a silently broken click (item exists but nothing
  # happened) still correctly fails.
  #
  # CONFIRMED GAP (live, 2026-08-19): Countries' single row (United Kingdom)
  # has no link at all in its row - only two checkbox toggles - so there is
  # no detail page to click through to regardless of data. Not covered here;
  # not a selector miss, there is genuinely nothing to click.
  #
  # CONFIRMED SITE BUG - Carbon Admin only (live, 2026-08-19): the Products
  # list's first-row link (data-testid="row-0-name") renders with a 0x0
  # bounding box - confirmed via boundingBox(); dispatching a raw click
  # event directly on the anchor DOES navigate correctly (its handler
  # works), but no real user click can ever land on it because it has no
  # visible area to click. This is a genuine front-end regression on Carbon
  # specifically (KOOL/Indespension's equivalent row link has a real
  # clickable area), not a selector or config issue - worth reporting to
  # Carbon's dev team rather than working around here.
  #
  # CONFIRMED (live, Keylite prod admin, 2026-12-01): some list APIs are slow
  # (/promotions took ~8.5s, rows at 11-14s), so the "if present" click's 8s
  # window gave up on a real list. Each outline now waits up to 30s for the
  # first row OR the empty-state message before the click.
  #
  # Remember: every click on this admin frontend must be "click precisely"
  # (non-forced) - force-clicking silently does nothing here.

  Background:
    Given I am navigating the page as a "admin" user

  Scenario Outline: The first item in the "<nav item>" top-level tab opens its own detail page, or the list is genuinely empty
    When I click precisely on the "<nav item>" element
    And the "first item link" should be displayed or the "no results message" should be displayed within "30" seconds
    And I click precisely on the "first item link" element if present
    Then the current URL should contain "<url fragment>" or the "no results message" should be displayed
    And the "page heading" should be displayed or the "no results message" should be displayed

    @requires-commerce
    Examples:
      | nav item   | url fragment  |
      | Promotions | /promotions/  |
      | Locations  | /locations/   |

  Scenario Outline: The first item in the "<parent>" > "<nav item>" tab opens its own detail page, or the list is genuinely empty
    When I click precisely on the "<parent>" element
    And I click precisely on the "<nav item>" element
    And the "first item link" should be displayed or the "no results message" should be displayed within "30" seconds
    And I click precisely on the "first item link" element if present
    Then the current URL should contain "<url fragment>" or the "no results message" should be displayed
    And the "<heading key>" should be displayed or the "no results message" should be displayed

    Examples:
      | parent        | nav item           | url fragment           | heading key           |
      | Content       | Pages              | /content/edit/page/    | content edit heading  |
      | Content       | Articles           | /content/edit/article/ | content edit heading  |
      | Content       | Article Categories | /article-categories/   | page heading          |
      | Content       | Templates          | /content/edit/template/| content edit heading  |
      | Content       | Elements           | /content/edit/element/ | content edit heading  |
      | Content       | Element Areas      | /element-areas/        | page heading          |
      | Users         | All Users          | /users/                | page heading          |
      | Configuration | Redirects          | /redirects/            | page heading          |
      | Configuration | Tasks              | /tasks/                | page heading          |

    # Commerce-only rows split into their own @requires-commerce block (2026-12-08):
    # content-only tenants (Jigsaw24 Services/Media) have no Products, Orders,
    # Promotions, Locations, Shipping Services or Countries sections at all.
    @requires-commerce
    Examples:
      | parent        | nav item           | url fragment           | heading key           |
      | Products      | All Products       | /products/             | page heading          |
      | Products      | Categories         | /categories/           | page heading          |
      | Configuration | Shipping Services  | /shipping-services/    | page heading          |

    # Split into its own tagged Examples block (2026-09-10) - confirmed live
    # Andy Thornton's admin genuinely has no "User Groups" tab under Users
    # (only "All Users"), per the user directly. Every other Peracto Admin
    # tenant using this shared suite already has "User Groups" mapped and
    # passing, so this stays in the shared suite rather than being removed
    # outright - see src/index.ts's EXCLUDE_TAGS mechanism and CLAUDE.md's
    # "a tenant is missing a tab the shared suite expects" guidance.
    @user-groups
    Examples:
      | parent | nav item    | url fragment  | heading key  |
      | Users  | User Groups | /user-groups/ | page heading |

    # Split into its own tagged Examples block (2026-09-16) - confirmed live
    # Lamona's admin (release branch 2-8-0) genuinely has no "Product
    # Variants" tab under Products (dumped every nav-products-* testid in
    # the DOM: only All Products/Categories/Attributes render, no
    # nav-products-product-variants at all). Every other Peracto Admin
    # tenant using this shared suite already has Product Variants mapped
    # and passing, so this stays in the shared suite rather than being
    # removed outright - see src/index.ts's EXCLUDE_TAGS mechanism and
    # CLAUDE.md's "a tenant is missing a tab the shared suite expects"
    # guidance.
    @product-variants @requires-commerce
    Examples:
      | parent   | nav item         | url fragment | heading key  |
      | Products | Product Variants | /variants/   | page heading |

  Scenario Outline: The first item in the "<grandparent>" > "<parent>" > "<nav item>" tab opens its own detail page, or the list is genuinely empty
    When I click precisely on the "<grandparent>" element
    And I click precisely on the "<parent>" element
    And I click precisely on the "<nav item>" element
    And the "first item link" should be displayed or the "no results message" should be displayed within "30" seconds
    And I click precisely on the "first item link" element if present
    Then the current URL should contain "<url fragment>" or the "no results message" should be displayed
    And the "page heading" should be displayed or the "no results message" should be displayed

    Examples:
      | grandparent | parent     | nav item         | url fragment        |
      | Content     | Forms      | All Forms        | /forms/             |
      | Content     | Forms      | Form Fields      | /form-fields/       |
      | Content     | Forms      | Form Submissions | /form-submissions/  |

    # Commerce-only rows split into their own @requires-commerce block (2026-12-08):
    # content-only tenants (Jigsaw24 Services/Media) have no Products, Orders,
    # Promotions, Locations, Shipping Services or Countries sections at all.
    @requires-commerce
    Examples:
      | grandparent | parent     | nav item         | url fragment        |
      | Products    | Attributes | All Attributes   | /attributes/        |
      | Products    | Attributes | Attribute Groups | /attribute-groups/  |
      | Products    | Attributes | Attribute Sets   | /attribute-sets/    |

  # Navigation's list holds fixed, named menus (Orphaned pages/Main menu/
  # Footer) rather than arbitrary rows, so its own specific link is used
  # instead of a generic "first item link" - always present on every
  # project, so no empty-state tolerance needed here.
  Scenario: The first item in Navigation (Orphaned pages) opens its own detail page
    When I click precisely on the "Configuration" element
    And I click precisely on the "Navigation" element
    And I click precisely on the "Orphaned pages" element
    Then the current URL should contain "/menus/orphaned_pages"
    And the "page heading" should be displayed
