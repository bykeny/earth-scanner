Feature: Profile Editing (FR-04)
  As a registered user
  I want to edit my profile information
  So that I can keep my details up-to-date

  Background:
    Given the database is clean
    And a user exists with username "testuser" and password "password123" with full profile data

  Scenario: User can access profile edit form
    Given I am logged in as "testuser" with password "password123"
    When I navigate to the profile page
    And I click on "Edit Profile"
    Then I should be on the profile edit page
    And I should see the profile edit form

  Scenario: All profile fields are pre-populated with current data
    Given I am logged in as "testuser" with password "password123"
    When I navigate to the profile edit page
    Then the form field "name" should contain "John"
    And the form field "last_name" should contain "Doe"
    And the form field "email" should contain "testuser@example.com"
    And the form field "phone" should contain "+1234567890"
    And the form field "birthdate" should contain "1990-05-15"
    And the form field "nationality" should contain "American"
    And the form field "address" should contain "123 Main St"
    And the username field should display "testuser" as read-only

  Scenario: Can edit profile fields successfully
    Given I am logged in as "testuser" with password "password123"
    When I navigate to the profile edit page
    And I fill in "name" with "Jane"
    And I fill in "last_name" with "Smith"
    And I fill in "email" with "jane.smith@example.com"
    And I fill in "phone" with "+9876543210"
    And I fill in "birthdate" with "1985-12-20"
    And I fill in "nationality" with "British"
    And I fill in "address" with "456 Oak Ave"
    And I submit the profile edit form
    Then I should see "Profile updated successfully!"
    And I should be redirected to the profile page
    And my profile should show the updated information

  Scenario: Username cannot be edited (immutable)
    Given I am logged in as "testuser" with password "password123"
    When I navigate to the profile edit page
    Then the username field should be read-only
    And I should see "Username cannot be changed"

  Scenario: Changes are validated - invalid email format
    Given I am logged in as "testuser" with password "password123"
    When I navigate to the profile edit page
    And I fill in "email" with "invalid-email"
    And I submit the profile edit form
    Then I should see "must be a valid email"
    And I should remain on the profile edit page

  Scenario: Changes are validated - required fields
    Given I am logged in as "testuser" with password "password123"
    When I navigate to the profile edit page
    And I clear the field "email"
    And I clear the field "phone"
    And I submit the profile edit form
    Then I should see validation errors for required fields
    And I should remain on the profile edit page

  Scenario: Changes are validated - future birthdate
    Given I am logged in as "testuser" with password "password123"
    When I navigate to the profile edit page
    And I fill in "birthdate" with a future date
    And I submit the profile edit form
    Then I should see "cannot be a future date"
    And I should remain on the profile edit page

  Scenario: Changes are validated - duplicate email
    Given a user exists with email "other@example.com"
    And I am logged in as "testuser" with password "password123"
    When I navigate to the profile edit page
    And I fill in "email" with "other@example.com"
    And I submit the profile edit form
    Then I should see "email has already been registered"
    And I should remain on the profile edit page

  Scenario: Success message shown on save
    Given I am logged in as "testuser" with password "password123"
    When I navigate to the profile edit page
    And I fill in "name" with "Updated Name"
    And I submit the profile edit form
    Then I should see "Profile updated successfully!"

  Scenario: Validation errors shown clearly
    Given I am logged in as "testuser" with password "password123"
    When I navigate to the profile edit page
    And I fill in "email" with "invalid"
    And I fill in "phone" with "abc"
    And I submit the profile edit form
    Then I should see "must be a valid email"
    And I should see "must be a valid phone number"
    And the form should highlight the fields with errors

  Scenario: Unauthenticated users cannot access profile edit
    Given I am not logged in
    When I try to navigate to the profile edit page
    Then I should be redirected to the login page
    And I should see "You must be logged in to edit your profile"