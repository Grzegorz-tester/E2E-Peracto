@regression
Feature: Backend API health

  # Added 2026-12-17 (coverage gap fill, ported from HIB-179's
  # api-contracts.feature). Calls the Peracto API directly (API_BASE_URL in
  # the env file) rather than through the storefront, so a broken runtime,
  # a PHP warning leaking into a response or a lost access rule fails
  # precisely instead of as a vague broken page. Relevant to KEYL-355
  # (Peracto API 79.1 / Symfony 7.4 / PHP 8.4). Everything here is a GET or
  # a login POST, so it is safe on production too.
  #
  # Baseline confirmed live 2026-12-17 on staging-api and api.keyliteroofwindows.com:
  # /menus, /locations, /forms are public; /orders, /users, /addresses,
  # /baskets, /products, /categories answer 401 without a token; an unknown
  # route is a JSON 404 (with Accept: JSON; a browser gets an HTML page).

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


  # A 200 here would mean an access-control rule was lost.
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


  # The login a shopper's session depends on, checked at the source.
  Scenario: The storefront test account can log in to the API and read its addresses
    When I authenticate against the API as the "logged in" user
    And I GET the API path "/addresses"
    Then the response status should be 200
    And the response JSON at "hydra:member" should be present


  # The scheduled jobs behind search (Algolia), the XML sitemaps and the
  # order hand-off to Keylite's systems (S3) must stay registered. Read-only.
  Scenario Outline: The "<task>" scheduled task is still registered
    When I authenticate against the API as the "admin" user
    And I GET the API path "/tasks?itemsPerPage=50"
    Then the response status should be 200
    And the response JSON at "hydra:member" should contain an entry whose "code" is "<task>"
    Examples:
      | task                       |
      | product_indexer            |
      | resend_failed_orders_to_s3 |
      | sitemap_products           |
      | sitemap_product_images     |
      | sitemap_categories         |
      | sitemap_content            |
      | sitemap_locations          |
      | sitemap_articles           |
