# FR-18
Feature: Return Ticket
  As a regular user
  I want to return a ticket for a future trip
  So that I can cancel my reservation

  Background:
    Given I am logged in as a regular user with username "john_doe"
    And the following trips exist:
      | id | source_city | destination_city | departure_time      | price | available_tickets | transportation_mean |
      | 1  | Paris       | Berlin           | 2025-12-01 10:00:00 | 150   | 5                 | train               |
      | 2  | Tokyo       | Osaka            | 2025-11-30 08:00:00 | 200   | 10                | bus                 |
      | 3  | Rome        | Milan            | 2024-10-01 14:00:00 | 130   | 0                 | train               |

 : Story 1 - Return button visible on future trips only
  Scenario: Return button visible on future purchased trips
    Given I have purchased a ticket for trip "1"
    When I visit the upcoming trips page
    Then I should see a "Return Ticket" button for trip "Paris → Berlin"

  Scenario: Return button not visible on past purchased trips
    Given I have purchased a ticket for trip "3"
    When I visit the past trips page
    Then I should not see a "Return Ticket" button

  Scenario: Confirmation dialog shown when returning ticket
    Given I have purchased a ticket for trip "1"
    When I visit the upcoming trips page
    And I click the "Return Ticket" button for trip "Paris → Berlin"
    Then I should see a confirmation dialog
    And the dialog should say "Are you sure you want to return your ticket for Paris → Berlin?"

  Scenario: Successfully return a ticket for a future trip
    Given I have purchased a ticket for trip "1"
    And trip "1" has 5 available tickets
    When I visit the upcoming trips page
    And I click the "Return Ticket" button for trip "Paris → Berlin"
    And I confirm the ticket return
    Then I should see "Ticket returned successfully"
    And trip "1" should have 6 available tickets
    And I should not see "Paris → Berlin" in my upcoming trips

  Scenario: Cannot return ticket for a past trip
    Given I have purchased a ticket for trip "3"
    When I try to return the ticket for trip "3"
    Then I should see "Cannot return ticket for past trips"
    And I should still have a booking for trip "3"

  Scenario: Ticket return is atomic (both booking and inventory succeed together)
    Given I have purchased a ticket for trip "1"
    When I return the ticket for trip "1"
    Then the booking status should be "cancelled"
    And the available tickets should be incremented
    And both operations should complete atomically

  Scenario: Cancel the ticket return in confirmation dialog
    Given I have purchased a ticket for trip "1"
    When I visit the upcoming trips page
    And I click the "Return Ticket" button for trip "Paris → Berlin"
    And I cancel the confirmation dialog
    Then I should still see "Paris → Berlin" in my upcoming trips
    And I should still have a booking for trip "1"

  Scenario: Return one of multiple bookings
    Given I have purchased a ticket for trip "1"
    And I have purchased a ticket for trip "2"
    When I visit the upcoming trips page
    And I return the ticket for trip "1"
    Then I should not see "Paris → Berlin" in my upcoming trips
    But I should still see "Tokyo → Osaka" in my upcoming trips

  Scenario: User cannot return another user's ticket
    Given another user "jane_doe" has purchased a ticket for trip "1"
    When I try to return the ticket for trip "1" via API
    Then I should see "You are not authorized to return this ticket"

  Scenario: Ticket count increases after return
    Given I have purchased a ticket for trip "1"
    And trip "1" has 4 available tickets
    When I return the ticket for trip "1"
    Then trip "1" should have 5 available tickets

  Scenario: Cannot return an already cancelled booking
    Given I have purchased a ticket for trip "1"
    And I have already returned the ticket for trip "1"
    When I try to return the ticket for trip "1" again
    Then I should see "Booking is already cancelled"
