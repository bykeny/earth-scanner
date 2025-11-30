Feature: Trip Search
  As a traveler
  I want to search for available trips
  So that I can find the best option based on price, time, and CO₂ footprint

  Background:
    Given the following trips exist:
      | source_city | destination_city | departure_time        | arrival_time          | price | co2 | duration | mode  |
      | Hamburg     | Berlin           | 2099-01-01 10:00:00Z  | 2099-01-01 12:00:00Z  | 50    | 20  | 120      | bus   |
      | Hamburg     | Berlin           | 2099-01-01 10:00:00Z  | 2099-01-01 15:00:00Z  | 80    | 50  | 300      | bus   |
      | Hamburg     | Munich           | 2099-01-01 09:00:00Z  | 2099-01-01 13:00:00Z  | 120   | 100 | 240      | train |

  Scenario: Basic search returns only trips matching source and destination
    When I search trips from "Hamburg" to "Berlin"
    Then I should see 2 trips
    And all returned trips should have source "Hamburg"
    And all returned trips should have destination "Berlin"

  Scenario: Filter trips by maximum price
    When I search trips from "Hamburg" to "Berlin" with:
      | price_max | 60 |
    Then I should see 1 trip
    And the result prices should be <= 60

  Scenario: Filter trips by maximum CO₂ footprint
    When I search trips from "Hamburg" to "Berlin" with:
      | co2_max | 30 |
    Then I should see 1 trip
    And the result CO₂ should be <= 30

  Scenario: Filter trips by minimum rating
    When I search trips from "Hamburg" to "Berlin" with:
      | min_rating | 4 |
    Then I should see 1 trip
    And the result ratings should be >= 4.0

  Scenario: Filter trips by duration range
    When I search trips from "Hamburg" to "Berlin" with:
      | duration_max | 2 |
    Then I should see 1 trip
    And the result durations should be <= 120

  Scenario: Filter by departure time window
    When I search trips from "Hamburg" to "Berlin" with:
      | depart_after | 09:00 |
      | depart_before | 11:00 |
    Then I should see 2 trips
    And all trips should depart between "09:00" and "11:00"

  Scenario: Combine price and CO₂ filters
    When I search trips from "Hamburg" to "Berlin" with:
      | price_max | 70 |
      | co2_max   | 30 |
    Then I should see 1 trip
