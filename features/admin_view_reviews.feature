# User Story: EXTRA-03 - Admin View Trip Reviews
# Feature file: features/admin_view_reviews.feature

Feature: Admin View Trip Reviews
  As an admin
  I want to view reviews for my trips
  So that I can monitor customer feedback and satisfaction

  Background:
    Given the following users exist:
      | username  | email            | role    |
      | admin1    | admin1@test.com  | admin   |
      | admin2    | admin2@test.com  | admin   |
      | traveler1 | user1@test.com   | regular |
      | traveler2 | user2@test.com   | regular |

  Scenario: Admin views reviews on trip details page
    Given I am logged in as "admin1"
    And a past trip exists for "admin1" with reviews:
      | reviewer  | rating | text                                           |
      | traveler1 | 5      | Excellent trip with wonderful service overall  |
      | traveler2 | 4      | Great experience with comfortable journey here |
    When I navigate to my trip details page
    Then I should see the average rating "4.5"
    And I should see "2 reviews"
    And I should see "traveler1"
    And I should see "traveler2"
    And I should see "Excellent trip with wonderful service overall"
    And I should see "Great experience with comfortable journey here"

  Scenario: Admin views rating distribution chart
    Given I am logged in as "admin1"
    And a past trip exists for "admin1" with reviews:
      | reviewer  | rating |
      | traveler1 | 5      |
      | traveler2 | 5      |
    When I navigate to my trip details page
    Then I should see the rating distribution section
    And the 5-star bar should show "2" reviews
    And the 4-star bar should show "0" reviews

  Scenario: Admin sees review summary on past trips page
    Given I am logged in as "admin1"
    And a past trip exists for "admin1" with 3 reviews averaging 4.7 stars
    When I navigate to the admin past trips page
    Then I should see the trip card
    And I should see the average rating "4.7"
    And I should see "3" reviews count
    And I should see a "View Details" link

  Scenario: Admin views trip with no reviews
    Given I am logged in as "admin1"
    And a past trip exists for "admin1" with no reviews
    When I navigate to my trip details page
    Then I should see "No reviews yet"
    And I should not see rating stars
    And I should not see the rating distribution section

  Scenario: Admin cannot view another admin's trip reviews
    Given I am logged in as "admin1"
    And a past trip exists for "admin2" with reviews
    When I try to access "admin2"'s trip details page
    Then I should be redirected to the future trips page
    And I should see "You can only view your own trips"
