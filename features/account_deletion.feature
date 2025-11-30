Feature: Account Deletion
  As a logged-in user
  I want to delete my account and associated data
  So that I can remove my information from the system

  Background:
    Given the database is clean for account deletion
    And a user exists with username "delete_user" and password "Secret123!" for deletion

  Scenario: Successful account deletion
    Given I am logged in as "delete_user" with password "Secret123!" for deletion
    When I navigate to the settings page
    And I open the delete account dialog
    And I enter the password "Secret123!" for deletion
    And I submit the delete account form
    Then I should see the account deletion success message
    And I should be redirected to the home page

  Scenario: Incorrect password prevents deletion
    Given I am logged in as "delete_user" with password "Secret123!" for deletion
    When I navigate to the settings page
    And I open the delete account dialog
    And I enter the password "WrongPassword" for deletion
    And I submit the delete account form
    Then I should see a password error message
    And I should remain on the settings page
