Feature: Admin Delete Trip
  As an admin
  I want to delete future trips I created
  So that I can remove trips that are no longer needed

  Background:
    Given I am logged in as an admin
    And there is a future trip created by me

  Scenario: Admin deletes a future trip successfully
    When I visit the future trips page
    And I click the "Delete" button for the future trip
    And I confirm the deletion in the modal
    Then I should see a success message "Trip deleted successfully."
    And the trip should no longer appear in the future trips list

  Scenario: Admin sees confirmation dialog before deletion
    When I visit the future trips page
    And I click the "Delete" button for the future trip
    Then I should see a confirmation modal with the message "Are you sure you want to delete this trip?"
    And I should see "Cancel" and "Delete" buttons in the modal

  Scenario: Admin cannot delete a past trip
    Given there is a past trip created by me
    When I visit the future trips page
    Then I should not see a "Delete" button for the past trip

  Scenario: Admin cannot delete another admin's trip
    Given there is a future trip created by another admin
    When I visit the future trips page
    Then I should not see the other admin's trip in the list
