# FR-08: View Past Trips
Feature: View past trips
  As a traveler
  I want to review trips I've already taken
  So that I can revisit the details of my journeys

  Background:
    Given the database is clean
    And I am logged in as a regular user

  Scenario: Past trips show for the logged-in user in descending order
    Given I have a confirmed past booking from "Madrid" to "Barcelona" 2 days ago
    And I have a confirmed past booking from "Lisbon" to "Porto" 5 days ago
    When I visit the past trips page
    Then I should see "Madrid" before "Lisbon" in my past trips
    And I should see the departure dates for my past trips
    And I should see the transport types for my past trips

  Scenario: Past trips exclude future bookings
    Given I have a confirmed future booking from "Paris" to "Berlin" 1 day from now
    When I visit the past trips page
    Then I should see "No past trips"

  Scenario: Past trips are scoped to the logged in user
    Given another user has a confirmed past booking from "Rome" to "Milan" 3 days ago
    And I have a confirmed past booking from "Dublin" to "Cork" 1 day ago
    When I visit the past trips page
    Then I should see the trip "Dublin" to "Cork"
    And I should not see the trip "Rome" to "Milan"

  Scenario: Empty state when there are no past bookings
    Given I have no past bookings
    When I visit the past trips page
    Then I should see "No past trips"
