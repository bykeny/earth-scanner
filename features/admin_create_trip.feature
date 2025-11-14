# FR-07: Admin Trip Creation
Feature: Admin creates a new trip
  As an admin
  I want to create a new trip with all details
  So that regular users can search and book it

  Background:
    Given I am logged in as an admin

  # Happy Path Scenarios
  Scenario: Admin successfully creates a trip with all required fields
    Given I am on the trip creation page
    When I fill in "Transportation Mean" with "plane"
    And I fill in "Source City" with "Madrid"
    And I fill in "Destination City" with "Barcelona"
    And I fill in "Departure Time" with "2025-12-01T10:00:00"
    And I fill in "Arrival Time" with "2025-12-01T12:00:00"
    And I fill in "Price" with "99.99"
    And I fill in "CO₂ Pollution" with "150.50"
    And I fill in "Trip Dates" with "2025-12-01, 2025-12-08"
    And I fill in "Available Tickets" with "50"
    And I click "Create Trip"
    Then I should see "Trip created successfully"
    And I should be on the admin trips page

  Scenario: Trip duration is automatically calculated
    Given I am on the trip creation page
    When I create a trip with departure "2025-12-01T10:00:00" and arrival "2025-12-01T13:30:00"
    Then the trip duration should be calculated as "210 minutes"

  Scenario: Admin creates a trip with multiple dates
    Given I am on the trip creation page
    When I create a trip with dates "2025-12-01, 2025-12-08, 2025-12-15"
    Then the trip should have "3" scheduled dates

  # Negative Scenarios - Validation Errors
  Scenario: Admin tries to create trip without required fields
    Given I am on the trip creation page
    When I click "Create Trip" without filling any fields
    Then I should see "can't be blank"
    And I should remain on the trip creation page

  Scenario: Admin tries to create trip with negative price
    Given I am on the trip creation page
    When I fill in all required fields except "Price" with "-10.00"
    Then I should see "must be greater than 0"
    And I should remain on the trip creation page

  Scenario: Admin tries to create trip with negative CO₂ pollution
    Given I am on the trip creation page
    When I fill in all required fields except "CO₂ Pollution" with "-50.00"
    Then I should see "must be greater than or equal to 0"
    And I should remain on the trip creation page

  Scenario: Admin tries to create trip with zero available tickets
    Given I am on the trip creation page
    When I fill in all required fields except "Available Tickets" with "0"
    Then I should see "must be greater than 0"
    And I should remain on the trip creation page

  Scenario: Admin tries to create trip with invalid transportation mean
    Given I am on the trip creation page
    When I fill in all required fields except "Transportation Mean" with "spaceship"
    Then I should see "must be one of"
    And I should remain on the trip creation page

  Scenario: Admin tries to create trip with arrival before departure
    Given I am on the trip creation page
    When I fill in "Departure Time" with "2025-12-01T12:00:00"
    And I fill in "Arrival Time" with "2025-12-01T10:00:00"
    And I fill in all other required fields
    Then I should see "must be after departure time"
    And I should remain on the trip creation page

  Scenario: Admin tries to create trip with empty trip dates
    Given I am on the trip creation page
    When I fill in all required fields except "Trip Dates" with ""
    Then I should see "can't be blank"
    And I should remain on the trip creation page

  # Authorization Scenarios
  Scenario: Regular user cannot access trip creation
    Given I am logged in as a regular user
    When I try to access the trip creation page
    Then I should see "You must be an administrator to access this page"
    And I should be redirected to the home page

  Scenario: Unauthenticated user cannot access trip creation
    Given I am not logged in
    When I try to access the trip creation page
    Then I should see "You must be logged in to access this page"
    And I should be redirected to the login page