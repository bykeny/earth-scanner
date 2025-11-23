# FR-??: View Upcoming Trips
Feature: View upcoming trips
  As a regular user
  I want to see trips I've purchased that haven't departed yet
  So that I can review my upcoming plans

  Background:
    Given the database is clean
    And I am logged in as a regular user

  Scenario: Upcoming trips are listed soonest first
    Given I have a confirmed future booking from "Paris" to "Berlin" 2 days from now
    And I have a confirmed future booking from "Lisbon" to "Porto" 5 days from now
    When I visit the upcoming trips page
    Then I should see "Paris" before "Lisbon" in my upcoming trips
    And I should see the transport types for my upcoming trips
    And I should see the prices for my upcoming trips

  Scenario: Upcoming trips show a return ticket button
    Given I have a confirmed future booking from "Madrid" to "Barcelona" 1 day from now
    When I visit the upcoming trips page
    Then I should see a return ticket button for "Madrid" to "Barcelona"

  Scenario: Empty state when no upcoming trips
    Given I have no upcoming bookings
    When I visit the upcoming trips page
    Then I should see "No upcoming trips"
