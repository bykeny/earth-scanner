# FR-08: View Past Trips
Feature: Admin views past trips
  As an admin
  I want to view trips I created that already happened
  So that I can review historical data

  Background:
    Given I am logged in as an admin

  # Happy Path Scenarios
  Scenario: Admin views their past trips
    Given I have created a past trip from "Madrid" to "Barcelona"
    When I navigate to the past trips page
    Then I should see the trip from "Madrid" to "Barcelona"
    And I should see the departure date
    And I should see the transportation type

  Scenario: Admin sees trips sorted by most recent first
    Given I have created 3 past trips on different dates
    When I navigate to the past trips page
    Then I should see trips sorted by departure date descending

  Scenario: Admin only sees their own past trips
    Given another admin has created past trips
    And I have created my own past trips
    When I navigate to the past trips page
    Then I should only see my past trips
    And I should not see other admin's trips

  Scenario: Admin sees trip details in the list
    Given I have created a past trip with picture and details
    When I navigate to the past trips page
    Then I should see the trip picture
    And I should see the route information
    And I should see the transportation type
    And I should see the number of tickets

  # Negative Scenarios
  Scenario: Admin with no past trips sees empty state
    Given I have not created any past trips
    When I navigate to the past trips page
    Then I should see "No past trips"
    And I should see a message about no departed trips

  Scenario: Future trips are not shown in past trips
    Given I have created only future trips
    When I navigate to the past trips page
    Then I should see "No past trips"

  # Authorization Scenarios
  Scenario: Regular user cannot access past trips page
    Given I am logged in as a regular user
    When I try to access the past trips page
    Then I should see "You must be an administrator to access this page"
    And I should be redirected to the home page

  Scenario: Unauthenticated user cannot access past trips page
    Given I am not logged in
    When I try to access the past trips page
    Then I should see "You must be logged in to access this page"
    And I should be redirected to the login page