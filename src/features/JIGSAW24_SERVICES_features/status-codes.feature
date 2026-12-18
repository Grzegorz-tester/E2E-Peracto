@regression
Feature: HTTP status codes

  # Real pages answer 200 and unknown ones a genuine 404 (not a soft 404).
  # SEO checks (head tags, JSON-LD, noindex, robots.txt) were removed
  # 2026-12-08 at the user's request.

  Scenario Outline: <case> returns HTTP <status>
    Given I am on the "home" page
    Then requesting the path "<path>" should return status <status>

    Examples:
      | case                  | path                                     | status |
      | The homepage          | /                                        | 200    |
      | A content page        | /solutions/cyber-security                | 200    |
      | An article list page 2 | /resources/articles?page=2              | 200    |
      | A search              | /search?q=apple                          | 200    |
      | An unknown page       | /this-page-does-not-exist-velstar        | 404    |
      | An unknown resource   | /resource/does-not-exist-velstar         | 404    |
