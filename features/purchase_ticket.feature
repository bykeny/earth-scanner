# FR-17: Purchase a Ticket
Feature: Purchase a Ticket
  As a regular user 
  I want to purchase a ticket for a trip
  So that I can reserve my spot

  Background:
    Given the database is clean
    And a user exists with username "admin_user" and password "password123" and role "admin"
    And a user exists with username "regular_user" and password "password123" and role "regular"
    And a trip exists with 5 available tickets owned by "admin_user"

  Scenario: Regular user successfully purchases a ticket
    Given I am logged in as "regular_user"
    And I am on the trip details page
    When I click "Purchase Ticket"
    Then I should see "Ticket purchased successfully!"
    And the trip should have 4 available tickets
    And I should see "Ticket Purchased"
    And I should not see "Purchase Ticket" button

  Scenario: Purchase button visible for logged-in regular users
    Given I am logged in as "regular_user"
    And I am on the trip details page
    Then I should see "Purchase Ticket" button
    And the button should be enabled

  Scenario: Purchase button disabled when trip is sold out
    Given I am logged in as "regular_user"
    And the trip is sold out
    And I am on the trip details page
    Then I should see "Sold Out"
    And I should not see "Purchase Ticket" button

  Scenario: Purchase button only visible to logged-in regular users
    Given I am logged in as "admin_user"
    And I am on the trip details page
    Then I should see "Admin accounts cannot purchase tickets"
    And I should not see "Purchase Ticket" button

  Scenario: Anonymous users see login message
    Given I am on the trip details page
    Then I should see "Login to Purchase"
    And I should not see "Purchase Ticket" button

  Scenario: Available tickets decrease after purchase
    Given I am logged in as "regular_user"
    And I am on the trip details page
    And I should see "5 tickets available"
    When I click "Purchase Ticket"
    Then I should see "4 tickets available"

  Scenario: Cannot purchase same trip twice
    Given I am logged in as "regular_user"
    And I have already purchased a ticket for the trip
    And I am on the trip details page
    Then I should see "Ticket Purchased"
    And I should see "You have already purchased a ticket for this trip"
    And I should not see "Purchase Ticket" button

  Scenario: Trip is added to user's purchased trips list
    Given I am logged in as "regular_user"
    And I am on the trip details page
    When I click "Purchase Ticket"
    Then the trip should be added to my future purchased trips

  Scenario: Transaction is atomic - booking and inventory update succeed together
    Given I am logged in as "regular_user" 
    And the trip has 1 available ticket
    And I am on the trip details page
    When I click "Purchase Ticket"
    Then I should see "Ticket purchased successfully!"
    And the trip should have 0 available tickets
    And I should have a confirmed booking for the trip

  Scenario: Purchase fails gracefully when trip becomes sold out
    Given I am logged in as "regular_user"
    And another user is also trying to purchase the last ticket
    And the trip has 1 available ticket
    And I am on the trip details page
    When I click "Purchase Ticket"
    And the other user purchases first
    Then I should see "Sorry, this trip is sold out"
    And the trip should have 0 available tickets

  Scenario: Confirmation message shown after purchase
    Given I am logged in as "regular_user"
    And I am on the trip details page
    When I click "Purchase Ticket"
    Then I should see "Ticket purchased successfully!"
    And I should be on the trip details page
    And I should see "Ticket Purchased"

  Scenario: Unauthorized access denied
    Given I am not logged in
    When I try to purchase a ticket directly
    Then I should be redirected to the login page
    And I should see "You must be logged in as a regular user to purchase tickets"