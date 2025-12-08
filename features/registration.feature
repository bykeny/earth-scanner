Feature: User Registration (FR-01)
  As a visitor
  I want to register for an account
  So that I can access the system

  Background:
    Given the database is clean

  Scenario: Successful registration with all fields
    Given I am on the registration page
    When I fill in "username" with "johndoe"
    And I fill in "password" with "SecurePass123"
    And I fill in "name" with "John"
    And I fill in "last_name" with "Doe"
    And I fill in "email" with "john.doe@example.com"
    And I fill in "birthdate" with "1990-05-15"
    And I fill in "nationality" with "American"
    And I fill in "phone" with "+1234567890"
    And I fill in "address" with "123 Main St, City, State"
    And I submit the registration form
    Then I should see "Registration successful"
    And I should be logged in
    And my role should be "regular"

  Scenario: Successful registration with only required fields
    Given I am on the registration page
    When I fill in "username" with "janedoe"
    And I fill in "password" with "AnotherPass456"
    And I fill in "email" with "jane.doe@example.com"
    And I fill in "phone" with "+9876543210"
    And I submit the registration form
    Then I should see "Registration successful"
    And I should be logged in

  Scenario: User selects admin role during registration
    Given I am on the registration page
    When I fill in "username" with "adminuser"
    And I fill in "password" with "AdminPass123"
    And I fill in "email" with "admin@example.com"
    And I fill in "phone" with "+1234567890"
    And I select role "admin"
    And I submit the registration form
    Then I should see "Registration successful"
    And I should be logged in
    And my role should be "admin"

  Scenario: User explicitly selects regular role during registration
    Given I am on the registration page
    When I fill in "username" with "regularuser2"
    And I fill in "password" with "RegularPass123"
    And I fill in "email" with "regular2@example.com"
    And I fill in "phone" with "+1234567890"
    And I select role "regular"
    And I submit the registration form
    Then I should see "Registration successful"
    And I should be logged in
    And my role should be "regular"

  Scenario: Default role is set to regular
    Given I am on the registration page
    When I fill in "username" with "regularuser"
    And I fill in "password" with "SecurePass123"
    And I fill in "email" with "regular@example.com"
    And I fill in "phone" with "+1234567890"
    And I submit the registration form
    Then I should see "Registration successful"
    And my role should be "regular"

  Scenario: Registration fails with missing username
    Given I am on the registration page
    When I fill in "password" with "SecurePass123"
    And I fill in "email" with "test@example.com"
    And I fill in "phone" with "+1234567890"
    And I submit the registration form
    Then I should see "Registration failed"
    And I should remain on the registration page

  Scenario: Registration fails with missing password
    Given I am on the registration page
    When I fill in "username" with "testuser"
    And I fill in "email" with "test@example.com"
    And I fill in "phone" with "+1234567890"
    And I submit the registration form
    Then I should see "Registration failed"
    And I should remain on the registration page

  Scenario: Registration fails with missing email
    Given I am on the registration page
    When I fill in "username" with "testuser"
    And I fill in "password" with "SecurePass123"
    And I fill in "phone" with "+1234567890"
    And I submit the registration form
    Then I should see "Registration failed"
    And I should remain on the registration page

  Scenario: Registration fails with missing phone
    Given I am on the registration page
    When I fill in "username" with "testuser"
    And I fill in "password" with "SecurePass123"
    And I fill in "email" with "test@example.com"
    And I submit the registration form
    Then I should see "Registration failed"
    And I should remain on the registration page

  Scenario: Registration fails with invalid email format
    Given I am on the registration page
    When I fill in "username" with "testuser"
    And I fill in "password" with "SecurePass123"
    And I fill in "email" with "invalid-email"
    And I fill in "phone" with "+1234567890"
    And I submit the registration form
    Then I should see "Registration failed"
    And I should see "must be a valid email"

  Scenario: Registration fails with short username
    Given I am on the registration page
    When I fill in "username" with "ab"
    And I fill in "password" with "SecurePass123"
    And I fill in "email" with "test@example.com"
    And I fill in "phone" with "+1234567890"
    And I submit the registration form
    Then I should see "Registration failed"

  Scenario: Registration fails with short password
    Given I am on the registration page
    When I fill in "username" with "testuser"
    And I fill in "password" with "short"
    And I fill in "email" with "test@example.com"
    And I fill in "phone" with "+1234567890"
    And I submit the registration form
    Then I should see "Registration failed"

  Scenario: Registration fails with duplicate username
    Given a user exists with username "existinguser"
    And I am on the registration page
    When I fill in "username" with "existinguser"
    And I fill in "password" with "SecurePass123"
    And I fill in "email" with "new@example.com"
    And I fill in "phone" with "+1234567890"
    And I submit the registration form
    Then I should see "Registration failed"
    And I should see "has already been taken"

  Scenario: Registration fails with future birthdate
    Given I am on the registration page
    When I fill in "username" with "testuser"
    And I fill in "password" with "SecurePass123"
    And I fill in "email" with "test@example.com"
    And I fill in "phone" with "+1234567890"
    And I fill in "birthdate" with "2030-01-01"
    And I submit the registration form
    Then I should see "Registration failed"
    And I should see "cannot be in the future"

  Scenario: Navigate to login from registration page
    Given I am on the registration page
    When I click on "Login"
    Then I should be on the login page
