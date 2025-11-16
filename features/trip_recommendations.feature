Feature: Trip Recommendations
  As a regular user
  I want to see up to 5 similar trips when viewing a trip
  So that I can explore alternatives

  Background:
    Given I am on the trip details page as a regular user
    And there are similar trips available in the system

  Scenario: Viewing recommendations as a regular user
    Given I am logged in as a regular user
    And I am viewing a trip from "Paris" to "Berlin" costing "100" euros by "train"
    And there exists a similar trip from "Paris" to "Berlin" costing "90" euros by "train"
    When I look at the trip details page
    Then I should see a "Similar Trips You Might Like" section
    And I should see the similar trip displayed with image, route, price, date, and CO₂ information

  Scenario: No recommendations available
    Given I am logged in as a regular user  
    And I am viewing a unique trip with no similar alternatives
    When I look at the trip details page
    Then I should see a "Similar Trips You Might Like" section
    And I should see "No similar trips found at the moment"
    And I should see "Check back later for new recommendations!"

  Scenario: Recommendations not visible to anonymous users
    Given I am not logged in
    And I am viewing a trip details page
    When I look at the page content
    Then I should not see a "Similar Trips You Might Like" section

  Scenario: Recommendations not visible to admin users
    Given I am logged in as an admin user
    And I am viewing a trip details page  
    When I look at the page content
    Then I should not see a "Similar Trips You Might Like" section

  Scenario: Clicking on a recommendation
    Given I am logged in as a regular user
    And I am viewing a trip details page with recommendations
    When I click on a recommended trip
    Then I should be taken to that trip's details page
    And I should see the details of the recommended trip

  Scenario: Maximum 5 recommendations displayed
    Given I am logged in as a regular user
    And I am viewing a trip that has 7 similar alternatives available
    When I look at the recommendations section
    Then I should see at most 5 recommended trips displayed
    And they should be sorted by similarity score

  Scenario: Recommendation similarity algorithm
    Given I am logged in as a regular user
    And I am viewing a trip from "Paris" to "Berlin" costing "100" euros by "train"
    And there are the following similar trips available:
      | source | destination | price | transport | similarity_level |
      | Paris  | Berlin      | 95    | train     | exact_match      |
      | Paris  | Munich      | 100   | train     | partial_match    |
      | London | Amsterdam   | 105   | train     | different_cities |
    When I look at the recommendations
    Then the trips should be ordered by similarity with "exact_match" trips first
    And "partial_match" trips should come second
    And "different_cities" trips should come last

  Scenario: Price range filtering
    Given I am logged in as a regular user
    And I am viewing a trip costing "100" euros
    And there are trips with the following prices available:
      | price | should_appear |
      | 80    | yes          |
      | 90    | yes          |
      | 110   | yes          |
      | 120   | yes          |
      | 130   | no           |
      | 70    | no           |
    When I look at the recommendations
    Then only trips within the ±20% price range should be displayed
    And trips outside the price range should not appear