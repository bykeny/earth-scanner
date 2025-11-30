Feature: Sort Trips
  As a regular user
  I want to sort results by price, CO₂, duration, and departure time
  So that I can find the best option for my needs

  Background:
    Given the following trips exist:
      | price | co2_pollution | duration_minutes | departure_time        |
      | 10    | 50             | 60               | 2025-01-01T10:00:00Z  |
      | 20    | 30             | 120              | 2025-01-01T09:00:00Z  |
      | 15    | 40             | 90               | 2025-01-01T12:00:00Z  |

  Scenario: Sort by price ascending
    When I sort trips by "price" "asc"
    Then the result order should be: 10, 15, 20

  Scenario: Sort by price descending
    When I sort trips by "price" "desc"
    Then the result order should be: 20, 15, 10

  Scenario: Sort by CO2 ascending
    When I sort trips by "co2" "asc"
    Then the CO2 order should be: 30, 40, 50

  Scenario: Sort by CO2 descending
    When I sort trips by "co2" "desc"
    Then the CO2 order should be: 50, 40, 30

  Scenario: Sort by departure_time ascending (default)
    When I sort trips by "departure_time" "asc"
    Then the departure order should be: 09:00, 10:00, 12:00

  Scenario: Sort by departure_time descending
    When I sort trips by "departure_time" "desc"
    Then the departure order should be: 12:00, 10:00, 09:00

  Scenario: Sort by rating descending
    Given the following rated trips exist:
      | average_rating | price | co2_pollution | duration_minutes | departure_time       |
      | 4.8            | 30    | 20            | 60               | 2025-01-02T10:00:00Z |
      | 3.5            | 25    | 25            | 90               | 2025-01-02T09:00:00Z |
      | 4.2            | 40    | 30            | 120              | 2025-01-02T11:00:00Z |
    When I sort trips by "rating" "desc"
    Then the rating order should be: 4.8, 4.2, 3.5
