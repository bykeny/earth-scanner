# Feature: User Logout (FR-03)
#   As a logged-in user
#   I want to log out of my account
#   So that I can secure my session

#   Background:
#     Given the database is clean
#     And a user exists with username "testuser" and password "password123"

#   Scenario: User logs out successfully
#     Given I am on the login page
#     When I fill in "username" with "testuser"
#     And I fill in "password" with "password123"
#     And I submit the login form
#     Then I should see "Welcome back"
#     When I click on "Logout"
#     Then I should see "You have been logged out"
#     And I should see "Login"
#     And I should not see "Logout"

#   Scenario: Session is cleared after logout
#     Given I am on the login page
#     When I fill in "username" with "testuser"
#     And I fill in "password" with "password123"
#     And I submit the login form
#     And I click on "Logout"
#     Then I should not be logged in
#     And I should see "Login"

#   Scenario: Logout link only visible when logged in
#     Given I am on the home page
#     Then I should not see "Logout"
#     And I should see "Login"

#   Scenario: User can log in again after logout
#     Given I am on the login page
#     When I fill in "username" with "testuser"
#     And I fill in "password" with "password123"
#     And I submit the login form
#     Then I should see "Welcome back"
#     When I click on "Logout"
#     Then I should see "You have been logged out"
#     When I am on the login page
#     And I fill in "username" with "testuser"
#     And I fill in "password" with "password123"
#     And I submit the login form
#     Then I should see "Welcome back"
#     And I should be logged in
