# Feature: Quick search box displays conditionally and works correctly
#   As a user
#   I want to see the quick search box based on my role
#   So that only regular users can search for trips

#   Scenario: Regular user sees quick search box
#     Given the database is clean
#     And a user exists with username "regularuser" and password "password123" and role "regular"
#     And I am on the login page
#     When I fill in "username" with "regularuser"
#     And I fill in "password" with "password123"
#     And I submit the login form
#     And I am on the home page
#     Then I should see the quick search box

#   Scenario: Admin does not see quick search box
#     Given the database is clean
#     And a user exists with username "adminuser" and password "password123" and role "admin"
#     And I am on the login page
#     When I fill in "username" with "adminuser"
#     And I fill in "password" with "password123"
#     And I submit the login form
#     And I am on the home page
#     Then I should not see the quick search box

#   Scenario: Logged-out user does not see quick search box
#     Given the database is clean
#     And I am on the home page
#     Then I should not see the quick search box

#   Scenario: Submitting search navigates to results page
#     Given the database is clean
#     And a user exists with username "regularuser" and password "password123" and role "regular"
#     And I am on the login page
#     When I fill in "username" with "regularuser"
#     And I fill in "password" with "password123"
#     And I submit the login form
#     And I am on the home page
#     When I fill in the search source with "New York"
#     And I fill in the search destination with "London"
#     And I submit the search form
#     Then I should be on the search results page

#   Scenario: Search parameters are passed correctly
#     Given the database is clean
#     And a user exists with username "regularuser" and password "password123" and role "regular"
#     And I am on the login page
#     When I fill in "username" with "regularuser"
#     And I fill in "password" with "password123"
#     And I submit the login form
#     And I am on the home page
#     When I fill in the search source with "Paris"
#     And I fill in the search destination with "Tokyo"
#     And I submit the search form
#     Then the search parameters should be passed correctly
