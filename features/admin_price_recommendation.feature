Feature: Admin Price Recommendation
  As an admin
  I want to get price recommendations for trips
  So that I can set competitive prices based on similar trips

  Background:
    Given I am logged in as an admin
    And I am on the new trip page

  Scenario: Admin clicks "Get Recommendation" and sees a calculated price
    Given there are similar trips with prices "100.00" and "150.00"
    When I fill in the trip form with transportation "plane", source "Tallinn", destination "Berlin", departure time "2024-12-01 10:00", arrival time "2024-12-01 12:00"
    And I click the "Get Recommendation" button
    Then I should see the recommendation section with price "€125.00" and "2" similar trips
    And the "Use This Price" button should be enabled

  Scenario: Admin clicks "Use This Price" and the price field is updated
    Given there are similar trips with prices "200.00"
    When I fill in the trip form with transportation "plane", source "Tallinn", destination "Berlin", departure time "2024-12-01 10:00", arrival time "2024-12-01 12:00"
    And I click the "Get Recommendation" button
    And I click the "Use This Price" button
    Then the price field should be filled with "200.00"

  Scenario: Admin sees a message when no similar trips are found
    Given there are no similar trips
    When I fill in the trip form with transportation "bus", source "Unknown", destination "Nowhere", departure time "2024-12-01 10:00", arrival time "2024-12-01 12:00"
    And I click the "Get Recommendation" button
    Then I should see the message "No similar trips found for recommendation."
    And the "Use This Price" button should be disabled

  Scenario: Recommendation algorithm filters correctly by transport and duration
    Given there are trips with different transports and durations:
      | transport | source   | destination | duration | price   |
      | plane     | Tallinn  | Berlin     | 120      | 100.00  |
      | bus       | Tallinn  | Berlin     | 120      | 50.00   |
      | plane     | Tallinn  | Berlin     | 300      | 200.00  |
    When I fill in the trip form with transportation "plane", source "Tallinn", destination "Berlin", departure time "2024-12-01 10:00", arrival time "2024-12-01 12:00"
    And I click the "Get Recommendation" button
    Then I should see the recommendation section with price "€100.00" and "1" similar trips
