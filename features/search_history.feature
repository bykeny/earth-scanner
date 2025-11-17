Feature: Search History Management
  As a logged-in user
  I want to view my recent search history
  So that I can easily repeat previous searches

  Background:
    Given I am a registered user
    And I am logged in

  Scenario: Viewing recent search history
    Given I have performed some searches in the past
    When I visit my profile page
    Then I should see my recent searches listed
    And I should see up to 5 recent searches
    And each search should show source and destination cities

  Scenario: Repeating a search from history
    Given I have performed a search for "Paris" to "Berlin"
    When I visit my profile page
    And I click on the "Paris → Berlin" search in my history
    Then I should be taken to the search results page
    And I should see the search results for "Paris" to "Berlin"

  Scenario: Search history is limited to 5 items
    Given I have performed more than 5 searches
    When I visit my profile page
    Then I should see only my 5 most recent searches
    And older searches should not be visible

  Scenario: Removing individual searches from history
    Given I have performed multiple searches
    When I visit my profile page
    And I click "Remove" on a specific search in my history
    Then that search should be removed from my history
    And other searches should remain in my history
    And I should see a confirmation message

  Scenario: Clearing all search history
    Given I have performed multiple searches
    When I visit my profile page
    And I click "Clear All History"
    Then all searches should be removed from my history
    And I should see "No recent searches found"
    And I should see a confirmation message

  Scenario: Empty search history state
    Given I have never performed any searches
    When I visit my profile page
    Then I should see "No recent searches found"
    And I should not see any search history items
    And I should not see a "Clear All History" button

  Scenario: Search history is user-specific
    Given another user has performed searches
    When I visit my profile page
    Then I should only see my own search history
    And I should not see other users' searches

  Scenario: Admin users do not see search history
    Given I am an admin user
    When I visit my profile page
    Then I should not see a search history section
    And I should only see admin-specific profile information

  Scenario: Search history includes filters
    Given I have performed a search with specific filters
    When I visit my profile page
    Then I should see the search with its applied filters
    And when I click on that search, the filters should be applied

  Scenario: Authentication required for search history
    Given I am not logged in
    When I try to access the profile page
    Then I should be redirected to the login page
    And I should see an authentication error message