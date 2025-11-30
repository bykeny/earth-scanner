# User Story: EXTRA-01 - Rate and Review Completed Trip
# Feature file: features/trip_reviews.feature

Feature: Trip Reviews and Ratings
  As a regular user
  I want to rate and review trips I've completed
  So that other users can benefit from my experience

  Background:
    Given the following users exist:
      | username    | email              | role    |
      | admin1      | admin1@test.com    | admin   |
      | traveler1   | traveler1@test.com | regular |
      | traveler2   | traveler2@test.com | regular |
    And a past trip exists with the following details:
      | source      | destination | price | admin   | departure_days_ago |
      | Tallinn     | Berlin      | 150   | admin1  | 7                  |
    And "traveler1" has purchased a ticket for the trip

  Scenario: User writes a review for a completed trip
    Given I am logged in as "traveler1"
    And I am on the past trips page
    When I click "Write Review" for the "Tallinn to Berlin" trip
    Then I should see the review form
    When I select a rating of 5 stars
    And I enter the review text "Excellent trip! Very comfortable and arrived on time."
    And I submit the review
    Then I should see "Review submitted successfully"
    And I should be redirected to the trip details page
    And the trip should show an average rating of 5.0
    And the trip should show 1 review

  Scenario: User submits a review with only a rating (no text)
    Given I am logged in as "traveler1"
    When I navigate to write a review for the trip
    And I select a rating of 4 stars
    And I submit the review without entering text
    Then I should see "Review submitted successfully"
    And the review should be saved with rating 4 and no text

  Scenario: User updates their existing review
    Given I am logged in as "traveler1"
    And I have already reviewed the trip with rating 3
    When I navigate to write a review for the trip
    Then I should see "Update Review"
    And the form should show my existing rating of 3
    When I select a rating of 5 stars
    And I enter the review text "Actually, it was excellent! Changed my mind."
    And I submit the review
    Then I should see "Review submitted successfully"
    And my review should be updated to rating 5
    And there should still be only 1 review for the trip

  Scenario: User cannot review a trip they haven't purchased
    Given I am logged in as "traveler2"
    When I try to access the review form for the trip
    Then I should be redirected to the trip details page
    And I should see an error "You have not purchased this trip"

  Scenario: User cannot review a future trip
    Given I am logged in as "traveler1"
    And a future trip exists with the following details:
      | source  | destination | departure_days_ahead |
      | Tallinn | Paris       | 7                    |
    And "traveler1" has purchased a ticket for the future trip
    When I try to access the review form for the future trip
    Then I should be redirected to the trip details page
    And I should see an error "You can only review trips that have already departed"

  Scenario: Review validation - rating is required
    Given I am logged in as "traveler1"
    When I navigate to write a review for the trip
    And I submit the review without selecting a rating
    Then I should see an error "can't be blank"
    And the review should not be saved

  Scenario: Review validation - rating must be between 1 and 5
    Given I am logged in as "traveler1"
    When I navigate to write a review for the trip
    And I attempt to submit a rating of 0
    Then I should see an error "must be greater than or equal to 1"
    When I attempt to submit a rating of 6
    Then I should see an error "must be less than or equal to 5"

  Scenario: Review validation - text must be 20-500 characters if provided
    Given I am logged in as "traveler1"
    When I navigate to write a review for the trip
    And I select a rating of 5 stars
    And I enter the review text "Too short"
    And I submit the review
    Then I should see an error "should be at least 20 character"
    When I enter a review text with 501 characters
    And I submit the review
    Then I should see an error "should be at most 500 character"

  Scenario: Multiple users review the same trip - average rating calculation
    Given I am logged in as "traveler1"
    And "traveler2" has also purchased a ticket for the trip
    When "traveler1" submits a review with rating 5
    And "traveler2" submits a review with rating 3
    Then the trip should show an average rating of 4.0
    And the trip should show 2 reviews

  Scenario: Viewing reviews on trip details page
    Given I am logged in as "traveler2"
    And "traveler1" has reviewed the trip with rating 5 and text "Excellent trip!"
    When I view the trip details page
    Then I should see the average rating displayed
    And I should see the review from "traveler1"
    And I should see the rating of 5 stars
    And I should see the review text "Excellent trip!"
    And I should see the review date

  Scenario: Anonymous user can view reviews but cannot write them
    Given I am not logged in
    And "traveler1" has reviewed the trip with rating 4
    When I view the trip details page
    Then I should see the average rating displayed
    And I should see the reviews
    But I should not see a "Write Review" button

  Scenario: User can edit their own review
    Given I am logged in as "traveler1"
    And I have already reviewed the trip with rating 4 and text "Good trip overall"
    When I navigate to edit my review
    Then I should see the edit review form
    And the form should show my existing rating of 4
    And the form should show my existing review text "Good trip overall"
    When I update the rating to 5
    And I update the review text to "Actually, it was excellent!"
    And I submit the changes
    Then I should see "Review updated successfully"
    And my review should be updated

  Scenario: User cannot edit another user's review
    Given I am logged in as "traveler1"
    And "traveler2" has purchased a ticket for the trip
    And "traveler2" has reviewed the trip
    When I try to access the edit form for "traveler2"'s review
    Then I should be redirected to the past trips page
    And I should see an error "You can only edit your own reviews"

  Scenario: Review displays on past trips page with Write Review button
    Given I am logged in as "traveler1"
    When I am on the past trips page
    Then I should see the completed trip
    And I should see a "Write Review" button for the trip