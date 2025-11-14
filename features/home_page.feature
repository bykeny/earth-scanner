# Feature: Home page displays correctly and navigation links work based on authentication state

#   Scenario: Visitor sees home page with login/register links
#     Given the database is clean
#     And I am on the home page
#     Then I should see "Explore the Planet"
#     And I should see "Login" in the navigation
#     And I should see "Register" in the navigation
#     And I should see "Create Free Account" button
#     And I should see "Log In" button
#     And I should not see "Logout" in the navigation
#     And I should not see "My Account" in the navigation

#   Scenario: Logged-in user sees logout link
#     Given the database is clean
#     And a user exists with username "testuser" and password "password123"
#     And I am on the login page
#     When I fill in "username" with "testuser"
#     And I fill in "password" with "password123"
#     And I submit the login form
#     And I am on the home page
#     Then I should see "Hello, testuser!" in the navigation
#     And I should see "Logout" in the navigation
#     And I should see "My Account" in the navigation
#     And I should see "Start Searching Trips" button
#     And I should not see "Login" in the navigation
#     And I should not see "Register" in the navigation

#   Scenario: Navigation changes based on auth state
#     Given the database is clean
#     And I am on the home page
#     Then I should see "Login" in the navigation
#     And I should see "Register" in the navigation
#     And I should not see "Logout" in the navigation
#     When a user exists with username "testuser" and password "password123"
#     And I am on the login page
#     And I fill in "username" with "testuser"
#     And I fill in "password" with "password123"
#     And I submit the login form
#     And I am on the home page
#     Then I should see "Logout" in the navigation
#     And I should see "My Account" in the navigation
#     And I should not see "Login" in the navigation
#     And I should not see "Register" in the navigation

#   Scenario: Links navigate correctly
#     Given the database is clean
#     And I am on the home page
#     When I click on "Login" link
#     Then I should be on the login page
#     When I am on the home page
#     And I click on "Register" link
#     Then I should be on the registration page
#     When a user exists with username "testuser" and password "password123"
#     And I am on the login page
#     And I fill in "username" with "testuser"
#     And I fill in "password" with "password123"
#     And I submit the login form
#     And I am on the home page
#     When I click on "Logout" link
#     Then I should be on the home page
#     And I should see "Login" in the navigation
#     And I should see "Register" in the navigation

