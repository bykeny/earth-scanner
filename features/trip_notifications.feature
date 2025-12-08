# User Story: Trip update and cancellation notifications for purchased trips
# Priority: High | Story Points: 3
# Feature file: features/trip_notifications.feature

Feature: Trip update and cancellation notifications
  As a regular user
  I want to receive notifications when my purchased trips are updated or cancelled
  So that I have current information about my travel

  Background:
    Given the database is clean
    And the following users exist:
      | username         | email                        | role    |
      | admin1           | admin1@example.com           | admin   |
      | traveler_active  | traveler_active@example.com  | regular |
      | traveler_skip    | traveler_skip@example.com    | regular |
      | traveler_cancel  | traveler_cancel@example.com  | regular |
    And an upcoming trip exists with the following details:
      | trip_code | source  | destination | departure_date | departure_time | location         | admin  |
      | ES-100    | Tallinn | Berlin      | 2025-12-20     | 10:00          | Tallinn Airport  | admin1 |
    And "traveler_active" has an active booking for trip "ES-100"
    And "traveler_cancel" had an active booking for trip "ES-100" but later cancelled it
    And "traveler_skip" has no booking for trip "ES-100"

  Scenario: Active traveler receives update notification with change summary
    Given I am logged in as "traveler_active"
    When the admin updates trip "ES-100" with new details:
      | departure_date | departure_time | location            |
      | 2025-12-21     | 12:30          | Tallinn Central Hub |
    Then I should see a new unread notification in the notification center for trip "ES-100"
    And the notification should show the previous trip details:
      | field          | old_value       |
      | departure_date | 2025-12-20      |
      | departure_time | 10:00           |
      | location       | Tallinn Airport |
    And the notification should show the updated trip details:
      | field          | new_value           |
      | departure_date | 2025-12-21          |
      | departure_time | 12:30               |
      | location       | Tallinn Central Hub |
    And the notification should clearly indicate that the trip was updated

  Scenario: Active traveler receives cancellation notification
    Given I am logged in as "traveler_active"
    When the admin cancels trip "ES-100"
    Then I should see a new unread notification in the notification center for trip "ES-100"
    And the notification message should mention the trip cancellation
    And "traveler_cancel" should not receive a cancellation notification for trip "ES-100"
    And "traveler_skip" should not receive a cancellation notification for trip "ES-100"

  Scenario: Travelers see detailed change summary for all key fields
    Given I am logged in as "traveler_active"
    When the admin updates trip "ES-100" with comprehensive changes:
      | transportation_mean | source  | destination | departure_date | departure_time | arrival_date | arrival_time | price  | co2_pollution | available_tickets |
      | train               | Riga    | Stockholm   | 2025-12-22     | 08:15          | 2025-12-22   | 12:45        | 180.50 | 75.0          | 80                |
    Then I should see a new unread notification in the notification center for trip "ES-100"
    And the notification change summary should include:
      | change_text                     |
      | Transport plane -> train        |
      | From Tallinn -> Riga            |
      | To Berlin -> Stockholm          |
      | Departure 2025-12-20 10:00 -> 2025-12-22 08:15 |
      | Arrival 2025-12-20 12:00 -> 2025-12-22 12:45  |
      | Price €150.0 -> €180.50         |
      | CO2 50.0 -> 75.0                |
      | Available tickets 100 -> 80     |

  Scenario: Only users with active bookings receive update notifications
    Given the admin updates trip "ES-100" with new details:
      | departure_date | departure_time | location            |
      | 2025-12-21     | 12:30          | Tallinn Central Hub |
    Then "traveler_active" should see an unread notification for trip "ES-100"
    And "traveler_cancel" should not receive a new notification for trip "ES-100"
    And "traveler_skip" should not receive a new notification for trip "ES-100"

  Scenario: Travelers are notified when an admin deletes a trip
    Given I am logged in as "traveler_active"
    When the admin deletes trip "ES-100"
    Then I should see a new unread notification in the notification center for trip "ES-100"
    And the notification message should mention the trip cancellation
    And "traveler_cancel" should not receive a cancellation notification for trip "ES-100"
    And "traveler_skip" should not receive a cancellation notification for trip "ES-100"
