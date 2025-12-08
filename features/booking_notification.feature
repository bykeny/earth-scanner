Feature: Booking Confirmation Notification
  As a regular user
  I want to receive a notification when I successfully book a trip
  So that I have confirmation of my purchase

  Background:
    Given the following users exist:
      | username | email              | password  | role    |
      | admin1   | admin@test.com     | Pass123!  | admin   |
      | user1    | user1@test.com     | Pass123!  | regular |
    And the following trips exist:
      | source_city | destination_city | transportation_mean | departure_time      | arrival_time        | price | co2_pollution | available_tickets | admin   |
      | Tallinn     | Helsinki         | plane               | 2025-12-15 10:00:00 | 2025-12-15 11:30:00 | 100   | 50            | 10                | admin1  |

  Scenario: User receives notification after successful booking
    Given I am logged in as "user1" with password "Pass123!"
    And I am on the trip details page for "Tallinn" to "Helsinki"
    When I click the "Purchase Ticket" button
    Then I should see a flash message "Ticket purchased successfully! A confirmation has been sent to your notifications."
    And I should have 1 unread notification
    And the notification should contain "Booking confirmed! Tallinn → Helsinki"
    And the notification should contain the trip date
    And the notification should contain the price "€100"
    And the notification type should be "booking"

  Scenario: Notification appears in notification center
    Given I am logged in as "user1" with password "Pass123!"
    And I have purchased a ticket for "Tallinn" to "Helsinki"
    When I open the notification dropdown
    Then I should see a booking notification
    And the notification should show "Booking confirmed!"
    And the notification should have a green check icon

  Scenario: Notification has correct timestamp
    Given I am logged in as "user1" with password "Pass123!"
    When I purchase a ticket for "Tallinn" to "Helsinki"
    And I open the notification dropdown
    Then the notification timestamp should say "Just now"

  Scenario: Multiple bookings create multiple notifications
    Given the following trips exist:
      | source_city | destination_city | transportation_mean | departure_time      | arrival_time        | price | co2_pollution | available_tickets | admin   |
      | Tallinn     | Riga            | bus                 | 2025-12-20 14:00:00 | 2025-12-20 18:00:00 | 50    | 30            | 20                | admin1  |
    And I am logged in as "user1" with password "Pass123!"
    When I purchase a ticket for "Tallinn" to "Helsinki"
    And I purchase a ticket for "Tallinn" to "Riga"
    Then I should have 2 unread notifications
    And I should see a notification for "Helsinki"
    And I should see a notification for "Riga"

  Scenario: Notification persists after page reload
    Given I am logged in as "user1" with password "Pass123!"
    And I have purchased a ticket for "Tallinn" to "Helsinki"
    When I reload the page
    And I open the notification dropdown
    Then I should still see the booking notification

  Scenario: Failed booking does not create notification
    Given I am logged in as "user1" with password "Pass123!"
    And the trip from "Tallinn" to "Helsinki" is sold out
    When I attempt to purchase a ticket
    Then I should see an error message
    And I should have 0 notifications