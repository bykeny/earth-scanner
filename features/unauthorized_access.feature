# Feature: Unauthorized access protection
#   As a visitor or regular user
#   I want to be prevented from accessing restricted areas
#   So that unauthorized users cannot see or modify protected pages

#   Background:
#     Given the database has an admin user and a regular user

#   Scenario: Guest tries to access profile
#     Given I am not logged in
#     When I visit "/profile"
#     Then I should be redirected to "/login"
#     And I should see "You must be logged in to access this page."

#   Scenario: Guest tries to access admin panel
#     Given I am not logged in
#     When I visit "/admin/trips"
#     Then I should be redirected to "/login"
#     And I should see "You must be logged in to access this page."

#   Scenario: Regular user tries to access admin page
#     Given I am logged in as a regular user
#     When I visit "/admin/trips"
#     Then I should be redirected to "/"
#     And I should see "You must be an administrator to access this page."

#   Scenario: Regular user tries to access another user’s profile
#     Given I am logged in as a regular user
#     When I visit "/profile/9999"
#     Then I should be redirected to "/"
#     And I should see "Access denied"

#   Scenario: Session tampering attempt
#     Given I am logged in as a regular user
#     And I manually modify my session to impersonate admin
#     When I visit "/admin/trips"
#     Then I should still be redirected to "/"
#     And I should see "You must be an administrator to access this page."