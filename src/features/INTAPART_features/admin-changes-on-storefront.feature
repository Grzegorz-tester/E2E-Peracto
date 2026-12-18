@regression
Feature: Admin changes reach the storefront

  # Added 2026-12-04 (gap fill, same pattern as JTDove's
  # admin-content-on-storefront.feature). The admin suite alone never sees
  # the admin -> Peracto API -> Next.js page path, which is what a Next.js or
  # API upgrade can break. Uses the staging admin API directly (users.json
  # "admin" borrows INTAPART_ADMIN_ADMIN_*), with throwaway "Velstar Test"
  # records that an After hook deletes even if a step fails. Release
  # (feature-next-15) shares the staging API, so it runs there too.
  #
  # Confirmed live 2026-12-04: the Default attribute set is /attribute-sets/1
  # and the product name attribute is /attributes/14 (product_name); a new
  # product's PDP is served straight away. Menus: main_menu, footer,
  # orphaned_pages.
  #
  # Deliberately NOT covered: Algolia search sync. A new product only reaches
  # Algolia when the product_indexer task re-indexes the whole catalogue
  # (~35,000 products on staging, confirmed 2026-12-04), which would cost the
  # client Algolia operations on every run. Search itself is in search.feature.

  @mutates-admin-data
  Scenario: A content page created and edited in admin is served by the storefront
    Given I require staging for this scenario
    And I am navigating the page as a "guest" user
    And I remember a unique value starting with "velstar-test-page-" as "slug"
    When I authenticate against the API as the "admin" user
    And I POST the API path "/contents" with the JSON body:
      """
      {
        "slug": "{{slug}}",
        "type": "page",
        "name": "Velstar Test Page {{slug}}",
        "title": "Velstar Test Page {{slug}}",
        "heading": "Velstar Test Page {{slug}}",
        "searchable": false,
        "publishedAt": "2026-01-01T00:00:00+00:00",
        "locale": "en_GB",
        "body": ["[{\"id\":\"r1\",\"cells\":[{\"id\":\"c1\",\"inline\":null,\"size\":12,\"content\":{\"plugin\":{\"name\":\"peracto/content/text\",\"version\":\"1.0.0\"},\"state\":{\"text\":\"<p>Velstar Test original {{slug}}</p>\"}}}]}]"]
      }
      """
    Then the response status should be 201
    When I remember the response JSON at "id" as "contentId"
    And I will DELETE the API path "/contents/{{contentId}}" after the scenario

    # Publishing it (Orphaned pages menu) serves it at /<slug>.
    When I POST the API path "/menu-items" with the JSON body:
      """
      {
        "itemType": "content",
        "linkType": "external",
        "identifier": {{contentId}},
        "linkText": "Velstar Test Page {{slug}}",
        "menuCode": "orphaned_pages",
        "path": "{{slug}}",
        "image": "",
        "displayFrom": null,
        "displayTo": null
      }
      """
    Then the response status should be 201
    When I remember the response JSON at "id" as "menuItemId"
    And I will DELETE the API path "/menu-items/{{menuItemId}}" after the scenario
    When I GET the site path "/{{slug}}" until the response body contains "Velstar Test original {{slug}}" within 120 seconds
    Then the response status should be 200

    # An edit in admin replaces the cached page.
    When I PUT the API path "/contents/{{contentId}}" with the JSON body:
      """
      {
        "slug": "{{slug}}",
        "type": "page",
        "name": "Velstar Test Page {{slug}}",
        "title": "Velstar Test Page {{slug}}",
        "heading": "Velstar Test Page {{slug}}",
        "searchable": false,
        "publishedAt": "2026-01-01T00:00:00+00:00",
        "locale": "en_GB",
        "body": ["[{\"id\":\"r1\",\"cells\":[{\"id\":\"c1\",\"inline\":null,\"size\":12,\"content\":{\"plugin\":{\"name\":\"peracto/content/text\",\"version\":\"1.0.0\"},\"state\":{\"text\":\"<p>Velstar Test edited {{slug}}</p>\"}}}]}]"]
      }
      """
    Then the response status should be 200
    When I GET the site path "/{{slug}}" until the response body contains "Velstar Test edited {{slug}}" within 300 seconds
    Then the response body should not contain "Velstar Test original {{slug}}"

    # And a browser renders it as a normal page.
    Given I navigate directly to the path "/{{slug}}"
    And I wait for the page to settle
    Then the page title should not contain "404"
    And the "content page body" should contain the text "Velstar Test edited"


  @mutates-admin-data
  Scenario: A product created in admin gets a live product page, which 404s once deleted
    Given I require staging for this scenario
    And I am navigating the page as a "guest" user
    And I remember a unique value starting with "velstar-prd-" as "sku"
    When I authenticate against the API as the "admin" user
    And I POST the API path "/products" with the JSON body:
      """
      {
        "sku": "{{sku}}",
        "slug": "velstar-test-product-{{sku}}",
        "status": "active",
        "type": "standard",
        "availability": "purchasable",
        "taxRate": "standard",
        "price": 999,
        "attributeSet": "/attribute-sets/1",
        "attributes": [
          { "attribute": "/attributes/14", "value": "Velstar Test Product {{sku}}", "locale": "en_GB", "dataType": "string" }
        ]
      }
      """
    Then the response status should be 201
    When I remember the response JSON at "id" as "productId"
    And I will DELETE the API path "/products/{{productId}}" after the scenario

    When I GET the site path "/products/velstar-test-product-{{sku}}" until the response status is 200 within 120 seconds
    Then the response body should contain "Velstar Test Product {{sku}}"
    Given I navigate directly to the path "/products/velstar-test-product-{{sku}}"
    And I wait for the page to settle
    Then the "page heading" should contain the text "Velstar Test Product"

    When I DELETE the API path "/products/{{productId}}"
    Then the response status should be 204
    And I GET the site path "/products/velstar-test-product-{{sku}}" until the response status is 404 within 300 seconds
