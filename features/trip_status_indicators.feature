Feature: Trip Status Indicators (FR-27)
  As a user
  I want to see visual indicators for trip status
  So that I can quickly identify which trips I've booked and which are sold out

  Background:
    Given the database is clean
    And I am logged in as a regular user
    And the following trips exist:
      | source_city | destination_city | price | available_tickets |
      | Hamburg     | Berlin           | 50    | 5                 |
      | Munich      | Frankfurt        | 80    | 0                 |
      | Cologne     | Dortmund         | 30    | 10                |

  Scenario: Regular user sees "Booked" badge on purchased trip
    Given I have purchased a ticket for the trip from "Hamburg" to "Berlin"
    When I search for trips from "Hamburg" to "Berlin"
    Then I should see the trip from "Hamburg" to "Berlin"
    And I should see a "Booked" badge on the trip
    And the "Booked" badge should have a checkmark icon
    And the trip card should have a green border
    And the badge should have role "status"
    And the badge should have an accessible label

  Scenario: Sold-out trip displays "Sold Out" badge
    When I search for trips from "Munich" to "Frankfurt"
    Then I should see the trip from "Munich" to "Frankfurt"
    And I should see a "Sold Out" badge on the trip
    And the "Sold Out" badge should have a prohibition icon
    And the trip card should have a gray border
    And the trip card should appear muted
    And the badge should have role "status"
    And the badge should have an accessible label

  Scenario: Trip that is both booked and sold out shows both indicators
    Given I have purchased a ticket for the trip from "Munich" to "Frankfurt"
    When I search for trips from "Munich" to "Frankfurt"
    Then I should see the trip from "Munich" to "Frankfurt"
    And I should see a "Booked" badge on the trip
    And I should see a "Sold Out" badge on the trip
    And the trip card should have a green border
    And both badges should be visible simultaneously

  Scenario: Regular trip without status shows no badges
    When I search for trips from "Cologne" to "Dortmund"
    Then I should see the trip from "Cologne" to "Dortmund"
    And I should not see a "Booked" badge
    And I should not see a "Sold Out" badge
    And the trip card should have default styling

  Scenario: Purchase button is disabled on sold-out trip
    When I view the trip details from "Munich" to "Frankfurt"
    Then I should see "Sold Out" status in the availability section
    And the purchase button should be disabled
    And the purchase button should display "Sold Out"
    And the availability section should have role "status"

  Scenario: Purchased trip shows confirmation on details page
    Given I have purchased a ticket for the trip from "Hamburg" to "Berlin"
    When I view the trip details from "Hamburg" to "Berlin"
    Then I should see "Ticket Purchased" on the purchase button
    And the purchase button should be disabled
    And there should be a message indicating I already purchased a ticket

  Scenario: Indicators are visible on mobile view
    Given I am using a mobile device
    And I have purchased a ticket for the trip from "Hamburg" to "Berlin"
    When I search for trips from "Hamburg" to "Berlin"
    Then I should see the trip from "Hamburg" to "Berlin"
    And I should see a "Booked" badge on the trip
    And the badge should be clearly visible on mobile
    And the badge should not overlap important trip information

  Scenario: Accessibility - Status conveyed without color alone
    Given I have purchased a ticket for the trip from "Hamburg" to "Berlin"
    When I search for trips from "Hamburg" to "Berlin"
    Then the "Booked" badge should contain text "Booked"
    And the "Booked" badge should contain an icon
    And the badge should have an ARIA label
    When I search for trips from "Munich" to "Frankfurt"
    Then the "Sold Out" badge should contain text "Sold Out"
    And the "Sold Out" badge should contain an icon
    And the badge should have an ARIA label

  Scenario: Screen reader announces trip status
    Given I have purchased a ticket for the trip from "Hamburg" to "Berlin"
    When I search for trips from "Hamburg" to "Berlin"
    Then the "Booked" badge should announce "This trip has been booked" to screen readers
    When I search for trips from "Munich" to "Frankfurt"
    Then the "Sold Out" badge should announce "This trip is sold out" to screen readers
