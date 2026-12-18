@regression
Feature: Algolia product sync

  # Added 2026-12-17 (coverage gap fill, after JTDove/Andy Thornton). Product
  # search and the PLP are Algolia (index ALGOLIA_INDEX, objectID = Peracto
  # product id), kept in step with Peracto by the "Product Indexer" task,
  # which is exactly what an API or Peracto upgrade can quietly break.
  #
  # Uses ONE permanent fixture product rather than creating and deleting one
  # per run: "Velstar Test Algolia Fixture" (staging product id 113, SKU
  # VELSTAR-ALG-FIXTURE, its product_name attribute is product-attribute
  # 575). Do not delete it. Each run renames it to a unique "Velstar Test
  # Algolia Fixture VSTA<timestamp>", runs the indexer, and checks the new
  # name reaches Algolia and storefront search.
  #
  # Why not create and delete (as JTDove does): confirmed live 2026-12-17,
  # Keylite does NOT remove a deleted product from Algolia, not on delete and
  # not on a full re-index. Each throwaway product would stay on the staging
  # PLP for good as a dead card (the existing "Velstar Test Product
  # 1790545497881" ghost is exactly that, plus 111 and 112 from this
  # investigation). Only a developer with Algolia admin access can remove
  # them. Deactivating isn't possible either: status is draft/active/deleted.
  #
  # Confirmed live 2026-12-17: the indexer is not triggered by a save; GET
  # /tasks/product_indexer/run takes ~2 minutes for the rename to show.

  @mutates-admin-data
  Scenario: A product renamed in Peracto is re-indexed and found by storefront search
    Given I require staging for this scenario
    And I am navigating the page as a "guest" user
    And I remember a unique value starting with "VSTA" as "token"
    When I authenticate against the API as the "admin" user
    And I PUT the API path "/product-attributes/575" with the JSON body:
      """
      { "value": "Velstar Test Algolia Fixture {{token}}" }
      """
    Then the response status should be 200
    When I GET the API path "/tasks/product_indexer/run"
    Then the response status should be 200
    When I GET the Algolia path "/1/indexes/{{env.ALGOLIA_INDEX}}/113" until the response body contains "{{token}}" within 420 seconds
    Then the response JSON at "sku" should equal "VELSTAR-ALG-FIXTURE"

    Given I am on the "home" page
    And I dismiss the newsletter popup if present
    And I wait for the page to settle
    When I fill in the "header search bar" input field with the remembered "token"
    Then the "first search result" should be displayed
    And the "first search result" should contain the remembered "token"

    # The fixture's own PDP renders from Peracto.
    When I GET the site path "/products/velstar-test-algolia-fixture"
    Then the response status should be 200
    And the response body should contain "Velstar Test Algolia Fixture"
