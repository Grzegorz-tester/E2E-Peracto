@regression @WAT-389
Feature: Site-wide front-end form validation (WAT-389, WAT-400)

  # Automation of the WAT-389 regression blueprint (WAT-395 to WAT-399) plus
  # the WAT-400 translations, shared by all 8 Watco markets (built
  # 2026-12-22 against the wat-389.<market>.watco.pub feature sites). Runs
  # from each market's WATCO_<MARKET>_RELEASE.env (WATCO_RELEASE.env for
  # UK); every staging/prod env excludes @WAT-389 until it is released.
  #
  # No locale text in this file. Messages come from {msg:<key>}, which reads
  # the market's config/<PROJECT>_config/form-validation-messages.json,
  # copied verbatim from the WAT-400 attachments, so a wrong or English
  # message on a market fails the scenario. Pages are page IDs (translated
  # routes in each pages.json), market address data comes from {data:<key>}
  # (test-data.json), and fields are found through the form's own required
  # attributes where markets' forms differ.
  #
  # Market-dependent tags, excluded per market through EXCLUDE_TAGS:
  #   @uk-only              real submissions/orders (the user approved them
  #                         on UK only, 2026-12-22) and Lifting the Lid
  #   @catalogue-form       request-a-catalogue page (UK, DE, FR, IE)
  #   @sample-form          request-a-sample page (UK, DE, FR, NL, PL, IE)
  #   @sample-request-page  second sample page (UK, FR)
  #   @product-question     product question form (UK)
  #   @change-email         change email page (UK, FR, IE, BE-FR)
  #   @coverage-calculator  PDP calculator (all but FR's product)
  #
  # Expected reds (@known-issue-N, labelled in each market's
  # known-issues.json): 1 focused field under the sticky header, 2 server
  # errors in the old banner, 3 quantity error breaks the stepper, 4 mobile
  # bar quantity not validated, 5 quick add summary/no icon, 6 checkout
  # sign-in errors carry over to guest, 7 Lifting the Lid summary link
  # without field name, 8 login message squeezed, 9 dropdowns without icon /
  # low contrast. Not automated: REG-037, REG-048, REG-080 (blueprint
  # @manual).
  #
  # Accounts: each feature site has its own database, so every market uses
  # its own feature-site account (WATCO_<MARKET>_RELEASE_ACCOUNT_TEST_USER_1_*
  # in .env) with its profile filled and a saved address.

  Background:
    # Blocking OneTrust leaves optional cookies rejected (no consent given)
    # and keeps its preference-centre overlay from swallowing clicks.
    Given requests to URLs matching "cookielaw\.org|onetrust" are blocked

  # ===========================================================================
  # WAT-395 Shared validation module and error display
  # ===========================================================================

  @WAT-395 @smoke
  Scenario: REG-001 Required field left empty shows an inline error
    Given I am on the "contact-us" page
    When I focus the "first required field" field and leave it
    Then the "first required field" field should show the validation error "{msg:required}"
    And the "first required field" field should have an error outline and icon
    And no field in the "main form" should show a validation error other than the "first required field"

  @WAT-395 @smoke
  Scenario Outline: REG-002 Invalid email "<value>" shows a format error
    Given I am on the "contact-us" page
    When I fill in the "Email address" input field with "<value>"
    And I leave the "Email address" field
    Then the "Email address" field should show the validation error "{msg:email}"

    Examples:
      | value      |
      | notanemail |
      | bad@       |

  @WAT-395 @smoke
  Scenario: REG-003 Error clears as soon as the field is corrected
    Given I am on the "contact-us" page
    And I focus the "first required field" field and leave it
    And the "first required field" field should show the validation error "{msg:required}"
    And I start counting form submissions
    When I type "Velstar Test" into the "first required field" field
    Then the "first required field" field should show no validation error
    And exactly 0 form submissions should have been made

  @WAT-395
  Scenario: REG-004 Failed submit shows the summary and button message
    Given I am on the "contact-us" page
    When I click on the "main form submit" button
    Then the "main form error summary" should contain the text "{msg:summary_heading}"
    And the "main form error summary" should list every invalid field in the "main form" with its label and error
    And every required field in the "main form" should show a validation error
    And the "main form submit message" should equal text "{msg:submit_message}"
    And the "main form submit" should be enabled

  @WAT-395
  Scenario: REG-005 Corrected fields are removed from the summary
    Given I am on the "contact-us" page
    And I click on the "main form submit" button
    And the "main form error summary" should link to the "first required field" field
    When I type "Velstar Test" into the "first required field" field
    Then the "main form error summary" should not link to the "first required field" field
    And the "main form error summary" should link to the "Email address" field

  @WAT-395 @known-issue-1
  Scenario Outline: REG-006 First invalid field is focused and visible on <page>
    Given I am on the "<page>" page
    And I scroll the "main form submit" into view
    When I click on the "main form submit" button
    Then the first invalid field in the "main form" should have focus
    And the focused element should be on screen and not covered by the "sticky header"

    Examples:
      | page             |
      | contact-us       |
      | request-a-quote  |
      | register         |

    @catalogue-form
    Examples:
      | page                |
      | request-a-catalogue |

    @sample-form
    Examples:
      | page             |
      | request-a-sample |

  # The exact message match also proves the error doesn't repeat the long
  # declaration text.
  @WAT-395
  Scenario: REG-007 Declaration checkbox shows the generic message
    Given I am on the "contact-us" page
    When I fill in every required field in the "main form" with test data
    And I click on the "main form submit" button
    Then the "Declaration" field should show the validation error "{msg:checkbox_required}"

  @WAT-395
  Scenario: REG-008 Form can still be submitted after repeated failures
    Given I am on the "contact-us" page
    When I click on the "main form submit" button
    And I click on the "main form submit" button
    And I click on the "main form submit" button
    Then I should see "1" "main form error summary" displayed
    When I fill in every required field in the "main form" with test data and tick its required checkboxes
    Then no field in the "main form" should show a validation error
    And the "main form error summary" should not be displayed

  @WAT-395 @known-issue-9
  Scenario: REG-009 Dropdown errors have an outline, icon and text
    Given I am on the "register" page
    When I click on the "register submit" button
    Then the "Title" field should show the validation error "{msg:required_choice}"
    And the "Title" field should have an error outline and icon

  @WAT-395
  Scenario: REG-010 Errors are linked to their fields for screen readers
    Given I am on the "contact-us" page
    When I click on the "main form submit" button
    Then the "main form error summary" should be displayed
    And every invalid field in the "main form" should be linked to its own error message
    And the "main form error summary" should have attribute "role" with value "alert"

  @WAT-395 @known-issue-9 @uk-only
  Scenario: REG-011 Error text meets AA contrast on a grey background
    Given I am on the "lifting-the-lid" page
    When I click on the "main form submit" button
    Then the "Full name error" text should have a contrast ratio of at least 4.5 to 1

  @WAT-395 @unverified @catalogue-form
  Scenario: REG-012 Over-length value shows an error message
    Given I am on the "request-a-catalogue" page
    When I fill in the "Phone" input field with "0770090000007700900000077009000000770090000007700900000077009000000"
    And I click on the "main form submit" button
    Then the "Phone" field should show a validation error

  # ===========================================================================
  # WAT-396 reCAPTCHA only runs when the form is valid
  # ===========================================================================

  # The challenge request names (api2 reload/userverify) are what invisible
  # reCAPTCHA sends when it runs; the bframe iframe hosts the challenge and
  # is always in the DOM, hidden.
  @WAT-396 @smoke
  Scenario: REG-020 Invalid contact-us does not start reCAPTCHA by click
    Given I start counting requests to URLs matching "recaptcha/api2/reload"
    And I am on the "contact-us" page
    And at least 1 request to URLs matching "recaptcha/api2/reload" should have been made
    And I wait for the page to settle
    And I start counting requests to URLs matching "recaptcha/api2/(reload|userverify)"
    When I click on the "main form submit" button
    Then the "main form error summary" should be displayed
    And exactly 0 requests to URLs matching "recaptcha/api2/(reload|userverify)" should have been made
    And the "reCAPTCHA challenge" should not be visible
    And I should be redirected to the "contact-us" page

  @WAT-396 @smoke
  Scenario Outline: REG-020 Invalid <page> does not start reCAPTCHA by enter key
    Given I start counting requests to URLs matching "recaptcha/api2/reload"
    And I am on the "<page>" page
    And at least 1 request to URLs matching "recaptcha/api2/reload" should have been made
    And I wait for the page to settle
    And I start counting requests to URLs matching "recaptcha/api2/(reload|userverify)"
    When I press Enter in the "Email address" input field
    Then the "Email address" field should show a validation error
    And exactly 0 requests to URLs matching "recaptcha/api2/(reload|userverify)" should have been made
    And the "reCAPTCHA challenge" should not be visible
    And I should be redirected to the "<page>" page

    Examples:
      | page            |
      | request-a-quote |
      | register        |

    @catalogue-form
    Examples:
      | page                |
      | request-a-catalogue |

    @sample-form
    Examples:
      | page             |
      | request-a-sample |

  @WAT-396 @submits-real-form @uk-only
  Scenario: REG-021 Valid form runs reCAPTCHA and submits
    Given I am on the "contact-us" page
    When I fill in the "Full name" input field with "Velstar Test"
    And I fill in the "Email address" input field with "{user:account test user 1:email}"
    And I fill in the "Your enquiry" input field with "Velstar Test - WAT-389 automated form validation check, please ignore"
    And I click on the "1st" "Declaration" element via JavaScript
    And I click on the "main form submit" button
    Then I should eventually be redirected to the "contact-us-thanks" page

  @WAT-396
  Scenario: REG-022 Submitting one form does not affect others on the page
    Given I am on the "contact-us" page
    When I click on the "main form submit" button
    Then the "main form error summary" should be displayed
    And no field in the "newsletter form" should show a validation error

  @WAT-396 @unverified @submits-real-form @uk-only
  Scenario: REG-023 Double-clicking submit sends the form once
    Given I am on the "contact-us" page
    And I fill in the "Full name" input field with "Velstar Test"
    And I fill in the "Email address" input field with "{user:account test user 1:email}"
    And I fill in the "Your enquiry" input field with "Velstar Test - WAT-389 double-click check, please ignore"
    And I click on the "1st" "Declaration" element via JavaScript
    And I start counting form submissions
    When I double-click on the "main form submit" button
    Then exactly 1 form submission should have been made

  @WAT-396 @unverified
  Scenario: REG-024 Validation still works if reCAPTCHA cannot load
    Given requests to URLs matching "(google\.com|gstatic\.com|recaptcha\.net)/recaptcha" are blocked
    And I am on the "contact-us" page
    When I click on the "main form submit" button
    Then the "main form error summary" should be displayed

  @WAT-396 @unverified
  Scenario: REG-025 Validation works with a cold cache
    Given the browser cache is disabled
    And I start counting requests to URLs matching "recaptcha/api2/reload"
    And I am on the "contact-us" page
    And at least 1 request to URLs matching "recaptcha/api2/reload" should have been made
    And I wait for the page to settle
    And I start counting requests to URLs matching "recaptcha/api2/(reload|userverify)"
    When I click on the "main form submit" button
    Then the "main form error summary" should be displayed
    And exactly 0 requests to URLs matching "recaptcha/api2/(reload|userverify)" should have been made

  # ===========================================================================
  # WAT-397 CMS forms inherit the validation
  # ===========================================================================

  @WAT-397 @smoke
  Scenario Outline: REG-030 <page> has validation switched on
    When I am on the "<page>" page
    Then the "main form" should have the "data-validate" attribute
    And the "main form" should have the "novalidate" attribute

    Examples:
      | page            |
      | contact-us      |
      | request-a-quote |

    @catalogue-form
    Examples:
      | page                |
      | request-a-catalogue |

    @sample-form
    Examples:
      | page             |
      | request-a-sample |

    @sample-request-page
    Examples:
      | page           |
      | sample-request |

    @product-question
    Examples:
      | page             |
      | product-question |

  @WAT-397
  Scenario Outline: REG-031 Optional fields are not flagged on <page>
    Given I am on the "<page>" page
    When I click on the "main form submit" button
    Then every required field in the "main form" should show a validation error
    And no optional field in the "main form" should show a validation error

    Examples:
      | page            |
      | contact-us      |
      | request-a-quote |

    @catalogue-form
    Examples:
      | page                |
      | request-a-catalogue |

  @WAT-397 @submits-real-form @uk-only
  Scenario: REG-032 Valid catalogue request submits
    Given I am on the "request-a-catalogue" page
    When I fill in the "First name" input field with "Velstar"
    And I fill in the "Last name" input field with "Test"
    And I fill in the "Email address" input field with "{user:account test user 1:email}"
    And I fill in the "Company" input field with "Velstar Test - please do not send"
    And I fill in the "Phone" input field with "07700900000"
    And I fill in the "Address 1" input field with "Velstar Test automated check, please do not send"
    And I click on the "1st" "Declaration" element via JavaScript
    And I click on the "main form submit" button
    Then I should eventually be redirected to the "request-a-catalogue-thanks" page

  @WAT-397 @unverified @submits-real-form @uk-only
  Scenario: REG-033 Valid sample request submits
    Given I am on the "request-a-sample" page
    When I fill in the "First name" input field with "Velstar"
    And I fill in the "Last name" input field with "Test"
    And I fill in the "Company" input field with "Velstar Test - please do not send"
    And I fill in the "Address" input field with "Velstar Test automated check, please do not send"
    And I fill in the "Phone" input field with "07700900000"
    And I fill in the "Email address" input field with "{user:account test user 1:email}"
    And I fill in the "Product sample required" input field with "Velstar Test"
    And I fill in the "Project details" input field with "Velstar Test - WAT-389 automated check, please ignore"
    And I click on the "1st" "Declaration" element via JavaScript
    And I click on the "main form submit" button
    Then the current URL should contain "thanks"

  @WAT-397 @known-issue-7 @uk-only
  Scenario: REG-034 Every summary link names its field on Lifting the Lid
    Given I am on the "lifting-the-lid" page
    When I click on the "main form submit" button
    Then the "main form error summary" should list every invalid field in the "main form" with its label and error

  # The page has a second CMS form above with the same field ids, so the
  # link must land on the enquiry form's own field.
  @WAT-397 @uk-only
  Scenario: REG-035 Summary link focuses the field in the same form
    Given I am on the "lifting-the-lid" page
    And I click on the "main form submit" button
    When I click on the "3rd" "main form error summary link" element
    Then the "Email address" field should have focus

  @WAT-397 @smoke
  Scenario: REG-036 Newsletter shows inline errors without a summary
    Given I am on the "contact-us" page
    When I click on the "newsletter submit" button
    Then the "newsletter email" field should show the validation error "{msg:required}"
    And the "newsletter checkbox" field should show the validation error "{msg:checkbox_required}"
    And the "newsletter error summary" should not be displayed

  # ===========================================================================
  # WAT-398 Account forms
  # ===========================================================================

  @WAT-398
  Scenario: REG-040 Register flags required fields only
    Given I am on the "register" page
    When I click on the "register submit" button
    Then every required field in the "register form" should show a validation error
    And no optional field in the "register form" should show a validation error
    And the "register error summary" should list every invalid field in the "register form" with its label and error

  @WAT-398 @unverified
  Scenario: REG-041 Register rejects passwords that do not match
    Given I am on the "register" page
    When I fill in the "Password" input field with "VelstarTest1!"
    And I fill in the "Repeat password" input field with "VelstarTest2!"
    And I leave the "Repeat password" field
    Then the "Repeat password" field should show the validation error "{msg:confirmation}"

  # Submits the registration form with an email that is already registered
  # (the feature-site test account), so no account is created.
  @WAT-398 @unverified
  Scenario: REG-042 Existing email uses the shared error styling
    Given I am on the "register" page
    When I fill in every required field in the "register form" with test data and tick its required checkboxes
    And I fill in the "Email address" input field with "{user:account test user 1:email}"
    And I fill in the "Password" input field with "VelstarTest1!"
    And I fill in the "Repeat password" input field with "VelstarTest1!"
    And I click on the "register submit" button
    Then the "Email address" field should show a validation error
    And the "old error banner" should not be displayed

  @WAT-398 @smoke
  Scenario: REG-043 Empty login shows errors
    Given I am on the "login" page
    When I click on the "Login button" button
    Then the "Email address" field should show the validation error "{msg:required}"
    And the "Password" field should show the validation error "{msg:required}"

  @WAT-398 @known-issue-8
  Scenario: REG-044 Login button message has its own space
    Given I am on the "login" page
    When I click on the "Login button" button
    Then the "login submit message" should not overlap the "Login button"
    And the "login submit message" should not overlap the "Forgotten password? link"

  # The server's wrong-password text is backend copy, outside WAT-400, so
  # only the shared styling is checked. Automation runs without saved
  # passwords, so autofill (suspected of hiding the icon manually) is off.
  @WAT-398
  Scenario: REG-045 Wrong password uses the shared error styling
    Given I am on the "login" page
    When I fill in the "Email address" input field with the "account test user 1" user's email
    And I fill in the "Password" input field with "VelstarWrongPassword1!"
    And I click on the "Login button" button
    Then the "Password" field should show a validation error
    And the "Password" field should have an error outline and icon
    And the "old error banner" should not be displayed

  @WAT-398
  Scenario: REG-046 Forgotten password shows an inline error only
    Given I am on the "forgotten" page
    When I click on the "forgotten password submit" button
    Then the "Email" field should show the validation error "{msg:required}"
    And the "forgotten error summary" should not be displayed

  @WAT-398 @known-issue-2
  Scenario: REG-047 Unregistered email uses the shared error styling
    Given I am on the "forgotten" page
    When I fill in the "Email" input field with "velstar-test-does-not-exist@example.com"
    And I click on the "forgotten password submit" button
    Then the "Email" field should show a validation error
    And the "old error banner" should not be displayed

  @WAT-398
  Scenario: REG-049 Clearing First name on the profile page shows an error
    Given I am on the "login" page
    And I fill in the "Email address" input field with the "account test user 1" user's email
    And I fill in the "Password" input field with the "account test user 1" user's password
    And I click on the "Sign In" button
    And I should be redirected to the "account" page
    And I am on the "account-profile" page
    And I wait for the page to settle
    When I clear the "First name" field
    And I press Enter in the "First name" input field
    Then the "First name" field should show the validation error "{msg:required}"
    And the "profile error summary" should link to the "First name" field
    When I reload the page
    Then the "First name" should not equal the value ""

  @WAT-398
  Scenario: REG-049 Clearing First name on the edit page for a saved address shows an error
    Given I am on the "login" page
    And I fill in the "Email address" input field with the "account test user 1" user's email
    And I fill in the "Password" input field with the "account test user 1" user's password
    And I click on the "Sign In" button
    And I should be redirected to the "account" page
    And I am on the "address-book-list" page
    And I click on the "first Edit address link" link
    And I should be redirected to the "address-book-edit" page
    And I wait for the page to settle
    When I clear the "First name" field
    And I press Enter in the "First name" input field
    Then the "First name" field should show the validation error "{msg:required}"
    And the "address error summary" should link to the "First name" field
    When I reload the page
    Then the "First name" should not equal the value ""

  @WAT-398 @known-issue-9
  Scenario: REG-050 Empty new address flags required fields
    Given I am on the "login" page
    And I fill in the "Email address" input field with the "account test user 1" user's email
    And I fill in the "Password" input field with the "account test user 1" user's password
    And I click on the "Sign In" button
    And I should be redirected to the "account" page
    And I am on the "address-book-new" page
    When I click on the "Save address" button
    Then every required field in the "address form" should show a validation error
    And no optional field in the "address form" should show a validation error
    And the "Country" field should show the validation error "{msg:required_choice}"
    And the "Country" field should have an error outline and icon

  @WAT-398 @change-email
  Scenario: REG-051 Change email rejects an invalid address
    Given I am on the "login" page
    And I fill in the "Email address" input field with the "account test user 1" user's email
    And I fill in the "Password" input field with the "account test user 1" user's password
    And I click on the "Sign In" button
    And I should be redirected to the "account" page
    And I am on the "change-email" page
    When I fill in the "New email address" input field with "notanemail"
    And I press Enter in the "New email address" input field
    Then the "New email address" field should show the validation error "{msg:email}"

  @WAT-398
  Scenario: REG-052 Change password requires both fields
    Given I am on the "login" page
    And I fill in the "Email address" input field with the "account test user 1" user's email
    And I fill in the "Password" input field with the "account test user 1" user's password
    And I click on the "Sign In" button
    And I should be redirected to the "account" page
    And I am on the "change-password" page
    When I click on the "Save new password" button
    Then the "Password" field should show the validation error "{msg:required}"
    And the "Repeat password" field should show the validation error "{msg:required}"

  @WAT-398 @unverified
  Scenario: REG-053 Change password rejects passwords that do not match
    Given I am on the "login" page
    And I fill in the "Email address" input field with the "account test user 1" user's email
    And I fill in the "Password" input field with the "account test user 1" user's password
    And I click on the "Sign In" button
    And I should be redirected to the "account" page
    And I am on the "change-password" page
    When I fill in the "Password" input field with "VelstarTest1!"
    And I fill in the "Repeat password" input field with "VelstarTest2!"
    And I leave the "Repeat password" field
    Then the "Repeat password" field should show the validation error "{msg:confirmation}"

  # Creates a quote on the feature-site test account and deletes it again.
  @WAT-398 @not-on-production
  Scenario: REG-054 Quote name cannot be empty
    Given I am on the "login" page
    And I fill in the "Email address" input field with the "account test user 1" user's email
    And I fill in the "Password" input field with the "account test user 1" user's password
    And I click on the "Sign In" button
    And I should be redirected to the "account" page
    And I navigate directly to the path "/account/quote/create"
    And I should be redirected to the "quote-detail" page
    And I wait for the page to settle
    And I click on the "Edit quote name" element, retrying until the "quote name" appears
    When I clear the "quote name" field
    And I click on the "Save quote name" button
    Then the "quote name" field should show the validation error "{msg:required}"
    When I reload the page
    And I click on the "Delete Quote" link
    Then I should be redirected to the "quote-list" page

  @WAT-398 @not-on-production @known-issue-5
  Scenario: REG-055 Quote quick add shows an inline error only
    Given I am on the "login" page
    And I fill in the "Email address" input field with the "account test user 1" user's email
    And I fill in the "Password" input field with the "account test user 1" user's password
    And I click on the "Sign In" button
    And I should be redirected to the "account" page
    And I navigate directly to the path "/account/quote/create"
    And I should be redirected to the "quote-detail" page
    And I remember the current URL path as "new quote"
    When I click on the "quote quick add button" button
    Then the "quote quick add field" field should show the validation error "{msg:required}"
    And the "quote quick add error summary" should not be displayed
    And the "quote quick add field" field should have an error outline and icon
    # Clean-up (runs only if the checks above pass; a failed run leaves an
    # empty quote on the test account).
    When I navigate directly to the remembered path "new quote"
    And I click on the "Delete Quote" link
    Then I should be redirected to the "quote-list" page

  @WAT-398 @unverified @places-real-order @uk-only
  Scenario: REG-056 Registration after a guest order validates
    Given I am on the "form-validation-product" page
    And I click on the "Add to basket" button
    And I wait for the page to settle
    And I am on the "basket" page
    And I click on the "Checkout now" button
    And I click on the "guest checkout toggle" element
    And I fill in the "guest email" input field with a unique guest email
    And I click on the "guest email submit" button
    And I should be redirected to the "checkout-delivery" page
    And I fill in the "First name" input field with "Velstar"
    And I fill in the "Last name" input field with "Test"
    And I fill in the "Telephone" input field with "{data:telephone}"
    And I click on the "Enter address manually" link, retrying until the "Address line 1" appears
    And I fill in the "Address line 1" input field with "{data:address_line_1}"
    And I fill in the "City" input field with "{data:city}"
    And I fill in the "Postcode" input field with "{data:postcode}"
    And I select the "{data:country}" option from the "Country" dropdown
    And I click on the "accordion continue" element
    And the "first shipping option" should be displayed
    And I check the "first shipping option"
    And I click on the "accordion continue" element
    And the "Pay by card" should be displayed
    And I click on the "Pay by card" element
    And I check the "Adyen terms", retrying until it is checked
    And I fill in the Adyen test card details
    And I click on the "Adyen pay button" button
    And I should be redirected to the "checkout-thanks" page
    When I click on the "thank you register submit" button
    Then the "thank you register form" should be displayed
    And the "thank you register first invalid field" should be displayed

  # ===========================================================================
  # WAT-399 Commerce forms
  # ===========================================================================

  @WAT-399 @known-issue-3
  Scenario: REG-060 Blank product quantity keeps the control intact
    Given I am on the "form-validation-product" page
    And I remember the width of the "product quantity" as "quantity width"
    When I clear the "product quantity" field
    And I leave the "product quantity" field
    Then the "product quantity" field should show the validation error "{msg:required}"
    And the width of the "product quantity" should equal the remembered "quantity width"
    And the "product quantity error" should sit below the "product quantity minus"
    And the "product quantity error" should sit below the "product quantity plus"

  @WAT-399 @mobile @known-issue-4
  Scenario: REG-061 Blank quantity in the mobile bar is blocked
    Given I resize the browser to a "mobile" viewport
    And I am on the "form-validation-product" page
    And I start counting requests to the "added-to-basket" page
    When I clear the "sticky bar quantity" field
    And I click on the "sticky bar Add to basket" button
    Then exactly 0 requests to the "added-to-basket" page should have been made
    And the "sticky bar quantity" field should show a validation error

  @WAT-399 @existing-behaviour
  Scenario Outline: REG-062 Product quantity "<value>" resets to 1
    Given I am on the "form-validation-product" page
    When I fill in the "product quantity" input field with "<value>"
    And I leave the "product quantity" field
    Then the "product quantity" should equal the value "1"

    Examples:
      | value |
      | 0     |
      | abc   |

  @WAT-399 @coverage-calculator
  Scenario Outline: REG-063 Calculator rejects area "<value>"
    Given I am on the "form-validation-product" page
    And I wait for the page to settle
    And I click on the "coverage calculator button" button
    And I click on the "calculator Yes" element
    When I fill in the "Area" input field with "<value>"
    And I leave the "Area" field
    Then the "Area" field should show the validation error "<error>"

    Examples:
      | value | error           |
      |       | {msg:required}  |
      | 0     | {msg:number}    |
      | -5    | {msg:number}    |
      | abc   | {msg:number}    |

  @WAT-399 @coverage-calculator
  Scenario: REG-064 Calculator accepts a comma decimal
    Given I am on the "form-validation-product" page
    And I wait for the page to settle
    And I click on the "coverage calculator button" button
    And I click on the "calculator Yes" element
    When I fill in the "Area" input field with "12,5"
    And I click on the "Calculate" button
    Then the "Area" field should show no validation error
    And the "calculator result" should contain the text "12"

  @WAT-399 @unverified @coverage-calculator
  Scenario Outline: REG-065 Calculator rejects <field> "<value>"
    Given I am on the "form-validation-product" page
    And I wait for the page to settle
    And I click on the "coverage calculator button" button
    And I click on the "calculator No" element
    When I fill in the "<field>" input field with "<value>"
    And I leave the "<field>" field
    Then the "<field>" field should show the validation error "{msg:number}"

    Examples:
      | field  | value |
      | Width  | 0     |
      | Length | -5    |

  @WAT-399 @known-issue-5
  Scenario: REG-066 Basket quick buy shows an inline error only
    Given I am on the "form-validation-product" page
    And I click on the "Add to basket" button
    And I wait for the page to settle
    And I am on the "basket" page
    When I click on the "quick buy Add" button
    Then the "quick buy field" field should show the validation error "{msg:required}"
    And the "quick buy error summary" should not be displayed
    And the "quick buy field" field should have an error outline and icon

  @WAT-399 @known-issue-3
  Scenario: REG-067 Blank basket quantity keeps the control intact
    Given I am on the "form-validation-product" page
    And I click on the "Add to basket" button
    And I wait for the page to settle
    And I am on the "basket" page
    When I clear the "basket line quantity" field
    And I leave the "basket line quantity" field
    Then the "basket line quantity" field should show the validation error "{msg:required}"
    And the "basket quantity error" should sit below the "basket quantity minus"
    And the "basket quantity error" should sit below the "basket quantity plus"

  @WAT-399 @existing-behaviour
  Scenario: REG-068 Checkout does not proceed with a blank basket quantity
    Given I am on the "form-validation-product" page
    And I click on the "Add to basket" button
    And I wait for the page to settle
    And I am on the "basket" page
    And I clear the "basket line quantity" field
    When I click on the "Checkout now" button
    And I wait for the page to settle
    Then I should be redirected to the "basket" page

  @WAT-399 @needs-decision
  Scenario: REG-069 Empty promo code shows an inline error
    Given I am on the "form-validation-product" page
    And I click on the "Add to basket" button
    And I wait for the page to settle
    And I am on the "basket" page
    When I click on the "promo code apply" button
    Then the "promo code input" field should show the validation error "{msg:required}"

  # The invalid-code text is backend copy, outside WAT-400, so only the
  # shared styling is checked.
  @WAT-399 @needs-decision @known-issue-2
  Scenario: REG-070 Invalid promo code uses the shared error styling
    Given I am on the "form-validation-product" page
    And I click on the "Add to basket" button
    And I wait for the page to settle
    And I am on the "basket" page
    When I fill in the "promo code input" input field with "VELSTARNOTACODE"
    And I click on the "promo code apply" button
    Then the "promo code input" field should show a validation error
    And the "old error banner" should not be displayed

  @WAT-399 @smoke
  Scenario: REG-071 Checkout sign-in shows errors when empty
    Given I am on the "form-validation-product" page
    And I click on the "Add to basket" button
    And I wait for the page to settle
    And I am on the "basket" page
    And I click on the "Checkout now" button
    And I should be redirected to the "checkout" page
    And I wait for the page to settle
    When I click on the "Sign in option" element, retrying until the "Sign in button" appears
    And I click on the "Sign in button" button
    Then the "Email" field should show the validation error "{msg:required}"
    And the "Password" field should show the validation error "{msg:required}"

  @WAT-399 @known-issue-6
  Scenario: REG-072 Checkout sign-in shows the message by its own button
    Given I am on the "form-validation-product" page
    And I click on the "Add to basket" button
    And I wait for the page to settle
    And I am on the "basket" page
    And I click on the "Checkout now" button
    And I should be redirected to the "checkout" page
    And I wait for the page to settle
    When I click on the "Sign in option" element, retrying until the "Sign in button" appears
    And I click on the "Sign in button" button
    Then the "Sign in submit message" should be displayed
    And the "Sign in submit message" should equal text "{msg:submit_message}"

  @WAT-399 @known-issue-6
  Scenario: REG-073 Sign-in errors do not carry over to guest
    Given I am on the "form-validation-product" page
    And I click on the "Add to basket" button
    And I wait for the page to settle
    And I am on the "basket" page
    And I click on the "Checkout now" button
    And I should be redirected to the "checkout" page
    And I wait for the page to settle
    And I click on the "Sign in option" element, retrying until the "Sign in button" appears
    And I click on the "Sign in button" button
    And the "Password" field should show a validation error
    When I click on the "guest checkout toggle" element
    Then the "Email" field should show no validation error
    And the "checkout welcome error summary" should not link to the "Password" field

  @WAT-399 @smoke
  Scenario: REG-074 Empty delivery address shows errors without tracking
    Given I am on the "form-validation-product" page
    And I click on the "Add to basket" button
    And I wait for the page to settle
    And I am on the "basket" page
    And I click on the "Checkout now" button
    And I click on the "guest checkout toggle" element
    And I fill in the "guest email" input field with a unique guest email
    And I click on the "guest email submit" button
    And I should be redirected to the "checkout-delivery" page
    And I wait for the page to settle
    And I start recording dataLayer events
    When I click on the "Confirm delivery address" button
    Then every required field in the "delivery form" should show a validation error
    And the "First name" field should show the validation error "{msg:required}"
    And no dataLayer event matching "checkout|shipping|payment" should have been pushed

  @WAT-399 @known-issue-9
  Scenario: REG-075 Manual delivery address flags required fields
    Given I am on the "form-validation-product" page
    And I click on the "Add to basket" button
    And I wait for the page to settle
    And I am on the "basket" page
    And I click on the "Checkout now" button
    And I click on the "guest checkout toggle" element
    And I fill in the "guest email" input field with a unique guest email
    And I click on the "guest email submit" button
    And I should be redirected to the "checkout-delivery" page
    And I click on the "Enter address manually" link, retrying until the "Address line 1" appears
    When I click on the "Confirm delivery address" button
    Then every required field in the "delivery form" should show a validation error
    And no optional field in the "delivery form" should show a validation error
    And the "Address line 1" field should show the validation error "{msg:required}"
    And the "Country" field should show the validation error "{msg:required_choice}"
    And the "Country" field should have an error outline and icon

  # Unticking "same as delivery" on the delivery step leads to a separate
  # billing page with its own billing form.
  @WAT-399
  Scenario: REG-076 Billing errors do not block "same as delivery"
    Given I am on the "form-validation-product" page
    And I click on the "Add to basket" button
    And I wait for the page to settle
    And I am on the "basket" page
    And I click on the "Checkout now" button
    And I click on the "guest checkout toggle" element
    And I fill in the "guest email" input field with a unique guest email
    And I click on the "guest email submit" button
    And I should be redirected to the "checkout-delivery" page
    And I fill in the "First name" input field with "Velstar"
    And I fill in the "Last name" input field with "Test"
    And I fill in the "Telephone" input field with "{data:telephone}"
    And I click on the "Enter address manually" link, retrying until the "Address line 1" appears
    And I fill in the "Address line 1" input field with "{data:address_line_1}"
    And I fill in the "City" input field with "{data:city}"
    And I fill in the "Postcode" input field with "{data:postcode}"
    And I select the "{data:country}" option from the "Country" dropdown
    And I click on the "accordion continue" element
    And the "first shipping option" should be displayed
    And I check the "first shipping option"
    And I click precisely on the "billing same as delivery label" element
    And I click on the "accordion continue" element
    And I should be redirected to the "checkout-billing" page
    And I wait for the page to settle
    And I click on the "Confirm billing address" button
    And the "billing first name" field should show the validation error "{msg:required}"
    When I click precisely on the "billing same as delivery label" element
    And I click on the "Confirm billing address" button
    Then I should be redirected to the "checkout-payment" page

  # The VAT error text is backend copy, outside WAT-400.
  @WAT-399
  Scenario: REG-077 Invalid VAT number shows an error at Express Checkout
    Given I am on the "form-validation-product" page
    And I click on the "Add to basket" button
    And I wait for the page to settle
    And I am on the "basket" page
    And I click on the "Checkout now" button
    And I should be redirected to the "checkout" page
    And I wait for the page to settle
    And I click on the "express checkout toggle" element, retrying until the "express VAT number" appears
    When I fill in the "express VAT number" input field with "BADVAT"
    And I click on the "express VAT apply" button
    Then the "express VAT number" field should show a validation error
    And the "express VAT number" field should have an error outline and icon

  @WAT-399
  Scenario: REG-077 Invalid VAT number shows an error at the payment step
    Given I am on the "form-validation-product" page
    And I click on the "Add to basket" button
    And I wait for the page to settle
    And I am on the "basket" page
    And I click on the "Checkout now" button
    And I click on the "guest checkout toggle" element
    And I fill in the "guest email" input field with a unique guest email
    And I click on the "guest email submit" button
    And I should be redirected to the "checkout-delivery" page
    And I fill in the "First name" input field with "Velstar"
    And I fill in the "Last name" input field with "Test"
    And I fill in the "Telephone" input field with "{data:telephone}"
    And I click on the "Enter address manually" link, retrying until the "Address line 1" appears
    And I fill in the "Address line 1" input field with "{data:address_line_1}"
    And I fill in the "City" input field with "{data:city}"
    And I fill in the "Postcode" input field with "{data:postcode}"
    And I select the "{data:country}" option from the "Country" dropdown
    And I click on the "accordion continue" element
    And the "first shipping option" should be displayed
    And I check the "first shipping option"
    And I click on the "accordion continue" element
    And the "VAT number" should be displayed
    And I wait for the page to settle
    When I fill in the "VAT number" input field with "BADVAT"
    And I click on the "VAT apply" button
    Then the "VAT number" field should show a validation error
    And the "VAT number" field should have an error outline and icon

  @WAT-399
  Scenario: REG-078 Payment form is excluded from the shared validation
    Given I am on the "form-validation-product" page
    And I click on the "Add to basket" button
    And I wait for the page to settle
    And I am on the "basket" page
    And I click on the "Checkout now" button
    And I click on the "guest checkout toggle" element
    And I fill in the "guest email" input field with a unique guest email
    And I click on the "guest email submit" button
    And I should be redirected to the "checkout-delivery" page
    And I fill in the "First name" input field with "Velstar"
    And I fill in the "Last name" input field with "Test"
    And I fill in the "Telephone" input field with "{data:telephone}"
    And I click on the "Enter address manually" link, retrying until the "Address line 1" appears
    And I fill in the "Address line 1" input field with "{data:address_line_1}"
    And I fill in the "City" input field with "{data:city}"
    And I fill in the "Postcode" input field with "{data:postcode}"
    And I select the "{data:country}" option from the "Country" dropdown
    And I click on the "accordion continue" element
    And the "first shipping option" should be displayed
    And I check the "first shipping option"
    And I click on the "accordion continue" element
    When the "Pay by card" should be displayed
    Then the "payment form" should not have the "data-validate" attribute

  @WAT-399 @places-real-order @uk-only
  Scenario: REG-079 Guest order completes with an Adyen test card
    Given I am on the "form-validation-product" page
    And I click on the "Add to basket" button
    And I wait for the page to settle
    And I am on the "basket" page
    And I click on the "Checkout now" button
    And I click on the "guest checkout toggle" element
    And I fill in the "guest email" input field with a unique guest email
    And I click on the "guest email submit" button
    And I should be redirected to the "checkout-delivery" page
    And I fill in the "First name" input field with "Velstar"
    And I fill in the "Last name" input field with "Test"
    And I fill in the "Telephone" input field with "{data:telephone}"
    And I click on the "Enter address manually" link, retrying until the "Address line 1" appears
    And I fill in the "Address line 1" input field with "{data:address_line_1}"
    And I fill in the "City" input field with "{data:city}"
    And I fill in the "Postcode" input field with "{data:postcode}"
    And I select the "{data:country}" option from the "Country" dropdown
    And I click on the "accordion continue" element
    And the "first shipping option" should be displayed
    And I check the "first shipping option"
    And I click on the "accordion continue" element
    And the "Pay by card" should be displayed
    When I click on the "Pay by card" element
    And I check the "Adyen terms", retrying until it is checked
    And I fill in the Adyen test card details
    And I click on the "Adyen pay button" button
    Then I should be redirected to the "checkout-thanks" page
    And the "order number" should contain the text "WUK"
