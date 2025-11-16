Feature: Trip Details View (FR-16)
  As a user (admin or regular)
  I want to click on a trip to see all its details
  So that I can make informed decisions

  Background:
    Given the database is clean
    And a user exists with username "admin_user" and password "password123" and role "admin"
    And a user exists with username "regular_user" and password "password123" and role "regular"
    And a trip exists with all details owned by "admin_user"

  Scenario: Anonymous user views trip details
    Given I am on the trip details page
    Then I should see the trip source city "New York"
    And I should see the trip destination city "Los Angeles"
    And I should see the transportation means "plane"
    And I should see the trip price "$299.99"
    And I should see the CO2 pollution level
    And I should see the available tickets count
    And I should see the trip schedule
    And I should see "Login to Purchase" button
    And I should not see "Purchase Ticket" button
    And I should not see "Edit" button
    And I should not see "Delete" button

  Scenario: Regular user views trip with available tickets
    Given I am logged in as "regular_user"
    And I am on the trip details page
    Then I should see the trip source city "New York"
    And I should see the trip destination city "Los Angeles"
    And I should see "Purchase Ticket" button
    And I should not see "Login to Purchase" button
    And I should not see "Edit" button
    And I should not see "Delete" button
    And I should see the recommendations section

  Scenario: Regular user views sold out trip
    Given I am logged in as "regular_user"
    And the trip is sold out
    And I am on the trip details page
    Then I should see "Sold Out"
    And I should not see "Purchase Ticket" button

  Scenario: Trip owner admin views their trip
    Given I am logged in as "admin_user"
    And I am on the trip details page
    Then I should see the trip source city "New York"
    And I should see the trip destination city "Los Angeles"
    And I should see "Edit" button
    And I should see "Delete" button
    And I should not see "Purchase Ticket" button
    And I should see "Admin accounts cannot purchase tickets"
    And I should not see the recommendations section

  Scenario: Non-owner admin views trip
    Given a user exists with username "other_admin" and password "password123" and role "admin"
    And I am logged in as "other_admin"
    And I am on the trip details page
    Then I should see the trip source city "New York"
    And I should see the trip destination city "Los Angeles"
    And I should not see "Edit" button
    And I should not see "Delete" button
    And I should not see "Purchase Ticket" button
    And I should see "Admin accounts cannot purchase tickets"

  Scenario: Trip details display all attributes
    Given I am on the trip details page
    Then I should see the trip picture
    And I should see the transportation means "plane"
    And I should see the departure time
    And I should see the arrival time
    And I should see the trip duration
    And I should see the trip price "$299.99"
    And I should see the CO2 pollution "120.5 kg"
    And I should see the pollution level indicator
    And I should see the available tickets "50 tickets available"
    And I should see the trip dates

  Scenario: Navigation from trip details
    Given I am on the trip details page
    When I click on "Back to Home"
    Then I should be on the home page

  Scenario: Edit trip from details page
    Given I am logged in as "admin_user"
    And I am on the trip details page
    When I click on "Edit"
    Then I should be on the trip edit page

  Scenario: Delete trip from details page
    Given I am logged in as "admin_user"
    And I am on the trip details page
    When I click on "Delete"
    And I confirm the deletion
    Then the trip should be deleted
    And I should be redirected to the admin trips page

  Scenario: Purchase ticket from trip details
    Given I am logged in as "regular_user"
    And I am on the trip details page
    When I click on "Purchase Ticket"
    Then I should be redirected to the booking page

  Scenario: Access non-existent trip
    Given I visit a non-existent trip page
    Then I should see "Trip not found"
    And I should be redirected to the home page