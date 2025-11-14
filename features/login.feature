# Feature: User Login (FR-02)
#   As a registered user
#   I want to log into my account
#   So that I can access protected features

#   Background:
#     Given the database is clean
#     And a user exists with username "testuser" and password "SecurePass123"

#   Scenario: Successful login with valid credentials
#     Given I am on the login page
#     When I fill in "username" with "testuser"
#     And I fill in "password" with "SecurePass123"
#     And I submit the login form
#     Then I should see "Welcome"
#     And I should be logged in

#   Scenario: Login fails with invalid username
#     Given I am on the login page
#     When I fill in "username" with "nonexistent"
#     And I fill in "password" with "SecurePass123"
#     And I submit the login form
#     Then I should see "Invalid username or password"
#     And I should remain on the login page

#   Scenario: Login fails with invalid password
#     Given I am on the login page
#     When I fill in "username" with "testuser"
#     And I fill in "password" with "WrongPassword"
#     And I submit the login form
#     Then I should see "Invalid username or password"
#     And I should remain on the login page

#   Scenario: Login fails with missing username
#     Given I am on the login page
#     When I fill in "password" with "SecurePass123"
#     And I submit the login form
#     Then I should remain on the login page

#   Scenario: Login fails with missing password
#     Given I am on the login page
#     When I fill in "username" with "testuser"
#     And I submit the login form
#     Then I should remain on the login page

#   Scenario: Navigate to registration from login page
#     Given I am on the login page
#     When I click on "Register"
#     Then I should be on the registration page

#   Scenario: Login form displays correctly
#     Given I am on the login page
#     Then I should see a field for "username"
#     And I should see a field for "password"
#     And I should see a "Log In" button
#     And I should see a link to "Register"
