Feature: In-App Notification Center (EXTRA-06)
  As a logged-in user
  I want to view and manage my notifications
  So that I can stay informed about system events and updates

  Background:
    Given the database is clean
    And a user exists with username "traveler" and email "traveler@example.com" and password "password123"
    And the user "traveler" has the following notifications:
      | message                          | type          | read  |
      | Your booking has been confirmed  | booking       | false |
      | Trip to Paris has been updated   | trip_update   | false |
      | New recommendation available     | system        | false |
      | Your trip has been cancelled     | trip_cancelled| true  |

  Scenario: User sees notification badge with unread count
    Given I am logged in as "traveler"
    When I am on the home page
    Then I should see the notification bell icon
    And the notification badge should show "3"

  Scenario: User views notification dropdown
    Given I am logged in as "traveler"
    When I am on the home page
    And I click the notification bell icon
    Then I should see a dropdown with notifications
    And I should see "Your booking has been confirmed"
    And I should see "Trip to Paris has been updated"
    And I should see "New recommendation available"
    And I should see "Your trip has been cancelled"

  Scenario: User distinguishes between read and unread notifications
    Given I am logged in as "traveler"
    When I am on the home page
    And I click the notification bell icon
    Then the notification "Your booking has been confirmed" should be marked as unread
    And the notification "Trip to Paris has been updated" should be marked as unread
    And the notification "Your trip has been cancelled" should be marked as read

  Scenario: User marks a single notification as read
    Given I am logged in as "traveler"
    When I am on the home page
    And I click the notification bell icon
    And I click "Mark as read" for the notification "Your booking has been confirmed"
    Then the notification "Your booking has been confirmed" should be marked as read
    And the notification badge should show "2"

  Scenario: User marks all notifications as read
    Given I am logged in as "traveler"
    When I am on the home page
    And I click the notification bell icon
    And I click "Mark all as read"
    Then all notifications should be marked as read
    And the notification badge should not be visible

  Scenario: User with no unread notifications sees no badge
    Given I am logged in as "traveler"
    And all notifications for "traveler" are marked as read
    When I am on the home page
    Then I should see the notification bell icon
    And the notification badge should not be visible

  Scenario: User sees relative timestamps
    Given I am logged in as "traveler"
    When I am on the home page
    And I click the notification bell icon
    Then I should see relative time information like "Just now" or "minutes ago"

  Scenario: Dropdown shows maximum 20 notifications
    Given I am logged in as "traveler"
    And the user "traveler" has 25 notifications
    When I am on the home page
    And I click the notification bell icon
    Then I should see exactly 20 notifications in the dropdown

  Scenario: User clicks "View all notifications" link
    Given I am logged in as "traveler"
    When I am on the home page
    And I click the notification bell icon
    And I click "View all notifications"
    Then I should be on the notifications page

  Scenario: Guest user does not see notification bell
    Given I am not logged in
    When I am on the home page
    Then I should not see the notification bell icon

  Scenario: Notification badge updates after marking as read
    Given I am logged in as "traveler"
    When I am on the home page
    Then the notification badge should show "3"
    When I mark one notification as read via API
    And I refresh the page
    Then the notification badge should show "2"
