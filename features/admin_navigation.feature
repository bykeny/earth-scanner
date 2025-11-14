# Feature: Admin navigation visibility and functionality
#   As a site user
#   I want to see the correct navigation items based on my role
#   So that only admins can access admin pages

#   Background:
#     Given the database is seeded with a regular user and an admin user

#   Scenario: Admin sees admin navigation links
#     Given I am logged in as an admin
#     When I visit the homepage
#     Then I should see "My Trips"
#     And I should see "Create Trip"
#     And I should see "Future Trips"
#     And I should see "Past Trips"

#   Scenario: Regular user does not see admin links
#     Given I am logged in as a regular user
#     When I visit the homepage
#     Then I should not see "My Trips"
#     And I should not see "Create Trip"

#   Scenario: Admin links navigate correctly
#     Given I am logged in as an admin
#     When I visit "/admin/trips"
#     Then the page should contain "My Trips"
#     When I click "Create Trip"
#     Then I should be on "/admin/trips/new"

#   Scenario: Active link is highlighted
#     Given I am logged in as an admin
#     When I visit "/admin/trips/new"
#     Then the link "Create Trip" should have class "active"

#   Scenario: Admin nav appears on all pages
#     Given I am logged in as an admin
#     When I visit each admin page
#     Then I should see all admin navigation links
