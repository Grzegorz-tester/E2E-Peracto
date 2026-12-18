@regression
Feature: Admin content changes reach the storefront

  # Added 2026-12-17 (coverage gap fill, ported from JTDove). The whole
  # admin -> API -> Next.js cache path, which neither suite sees on its own.
  # Uses the staging admin API directly (the same requests the admin UI
  # sends), with a throwaway "Velstar Test Page <timestamp>" page that the
  # After hook deletes even if a step fails. Content pages are not in
  # Algolia, so nothing is left behind.
  #
  # Confirmed live 2026-12-17 (staging):
  # - A content page has no storefront URL until it is in a menu ("Orphaned
  #   pages" here, menuCode orphaned_pages); before that it 404s.
  # - Once in the menu it is served at /<slug> within ~5s.
  # - How fast an EDIT shows varies a lot. 2026-12-17, three tries the same
  #   afternoon: under 2 minutes once; still the old text after 7 minutes
  #   once; and NOT AT ALL within the 14-minute window once (the run went
  #   red). The deleted page also went on being served for ~11 minutes. The
  #   storefront's data cache isn't refreshed on save. A red here means an
  #   admin edit took over 14 minutes to reach shoppers: raise it with
  #   Keylite (via the account manager) rather than raising the timeout.
  # Takes 2-15 minutes depending on that cache.
  # pages.json "velstar-test-content-page" lets the browser checks resolve
  # mappings on the throwaway page's URL.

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

    # Not in any menu yet, so it has no storefront URL.
    When I GET the site path "/{{slug}}"
    Then the response status should be 404

    # Publishing it (Orphaned pages) serves it at /<slug>.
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
    When I GET the site path "/{{slug}}" until the response body contains "Velstar Test edited {{slug}}" within 840 seconds
    Then the response body should not contain "Velstar Test original {{slug}}"

    # And a browser renders it as a normal page.
    Given I navigate directly to the path "/{{slug}}"
    And I dismiss the newsletter popup if present
    And I wait for the page to settle
    Then the "main content" should contain the text "Velstar Test edited"
    And the "main content" should contain the remembered "slug"
