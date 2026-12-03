@regression @IE-463
Feature: Backend API health (PHP upgrade)

  # Added 2026-12-03 for IE-463 (PHP upgrade, release 1-2-0), ported from
  # HIB-179's api-contracts.feature. These call the API directly
  # (API_BASE_URL in the env file) rather than through the storefront, so a
  # broken runtime, a PHP deprecation/warning leaking into a response, or a
  # missing migration fails precisely instead of as a vague broken page.
  # Everything here is a GET or a login POST: safe on production too.
  #
  # Baseline confirmed live on staging and release 1-2-0, 2026-12-03: the
  # entrypoint and /menus, /locations, /forms are public; /orders, /users,
  # /addresses, /baskets, /products, /categories answer 401 "JWT Token not
  # found" without a token; an unknown route is a 404 with
  # type/title/status/detail.
  #
  # The release has its OWN API (1-2-0-api) and database, an older staging
  # snapshot (no 2026-11-30 admin fixtures), so its data differs from staging.

  # A PHP warning or deprecation printed before the JSON makes the body
  # invalid JSON, which "should equal" catches as "not JSON".
  Scenario: The API entrypoint answers with clean JSON-LD
    When I GET the API path "/"
    Then the response status should be 200
    And the response content-type should contain "application/ld+json"
    And the response JSON at "@type" should equal "Entrypoint"
    And the response body should not contain "Deprecated:"
    And the response body should not contain "Warning:"


  Scenario Outline: The public <endpoint> collection loads without a token
    When I GET the API path "<endpoint>"
    Then the response status should be 200
    And the response JSON at "hydra:totalItems" should be present
    And the response body should not contain "Deprecated:"
    Examples:
      | endpoint                  |
      | /menus                    |
      | /locations?itemsPerPage=1 |
      | /forms?itemsPerPage=1     |


  # A 200 here after the upgrade would mean an access-control rule was lost.
  Scenario Outline: The <endpoint> endpoint refuses a request without a token
    When I GET the API path "<endpoint>"
    Then the response status should be 401
    Examples:
      | endpoint                   |
      | /orders                    |
      | /users                     |
      | /addresses                 |
      | /baskets                   |
      | /products?itemsPerPage=1   |
      | /categories?itemsPerPage=1 |


  Scenario: An unknown API route returns a 404 in the agreed error format
    When I GET the API path "/velstar-does-not-exist"
    Then the response status should be 404
    And the response JSON at "status" should equal "404"
    And the response JSON at "title" should be present
    And the response JSON at "detail" should be present


  # The login a shopper's session depends on, checked at the source. On this
  # tenant a shopper token gets 403 on the /addresses, /orders and /baskets
  # collections (admin-only, same on staging and release, 2026-12-03), so
  # this reads the shopper's own user record instead.
  Scenario: The storefront test account can log in to the API and read its own user record
    When I authenticate against the API as the "logged in" user
    And I GET the API path "/me"
    Then the response status should be 200
    When I remember the response JSON at "id" as "userId"
    And I GET the API path "/users/{{userId}}"
    Then the response status should be 200
    And the response JSON at "@type" should equal "User"
    And the response JSON at "email" should be present
    And the response body should not contain "Deprecated:"


  # The scheduled tasks run on the upgraded PHP runtime and must all still be
  # registered. Read-only. On release 1-2-0 every task is registered but
  # inactive with no schedule (2026-12-03); staging has them all active.
  Scenario Outline: The "<task>" scheduled task is still registered
    When I authenticate against the API as the "admin" user
    And I GET the API path "/tasks?itemsPerPage=50"
    Then the response status should be 200
    And the response JSON at "hydra:member" should contain an entry whose "code" is "<task>"
    Examples:
      | task                       |
      | product_indexer            |
      | feed_google_product        |
      | sitemap_products           |
      | sitemap_product_images     |
      | sitemap_content            |
      | sitemap_categories         |
      | sitemap_articles           |
      | sitemap_article_images     |
      | sitemap_article_categories |
      | sitemap_locations          |
      | cleanup                    |


  # Each Settings section is its own PHP configuration class with its own
  # validator constraints, which is what a PHP upgrade tends to break. The
  # shared admin suite never opens Settings, so nothing else reads them.
  # Read-only GETs (the admin token, same account as the admin suite).
  # All 17 returned 200 with clean JSON on staging and release, 2026-12-03.
  Scenario Outline: The "<section>" settings section loads
    When I authenticate against the API as the "admin" user
    And I GET the API path "/configurations/<section>"
    Then the response status should be 200
    And the response body should not contain "Deprecated:"
    And the response body should not contain "Warning:"
    Examples:
      | section               |
      | uploads               |
      | categories            |
      | products              |
      | warranty_registration |
      | content_elements      |
      | sitemaps              |
      | utilities             |
      | notification          |
      | invoice               |
      | locations             |
      | orders                |
      | shipping              |
      | customer_groups       |
      | user_groups           |
      | users                 |
      | user_registration     |
      | recaptcha             |
