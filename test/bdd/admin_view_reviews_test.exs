defmodule Earthscanner.BDD.AdminViewReviewsTest do
  use ExUnit.Case, async: false

  @moduledoc """
  BDD Test Suite for EXTRA-03: Admin View Trip Reviews

  This test validates that the Gherkin feature file exists and is properly structured.
  The actual feature scenarios are defined in features/admin_view_reviews.feature
  with step definitions in features/steps/admin_view_reviews_steps.exs

  To run the full BDD scenarios with browser automation:
  1. Start Selenium Server: selenium-server -port 4444
  2. Run: mix white_bread.run --feature features/admin_view_reviews.feature

  Note: The functionality is also covered by integration tests in:
  test/earthscanner_web/controllers/admin/trip_reviews_test.exs
  """

  test "admin view reviews feature file exists" do
    assert File.exists?("features/admin_view_reviews.feature")
  end

  test "admin view reviews steps file exists" do
    assert File.exists?("features/steps/admin_view_reviews_steps.exs")
  end

  test "feature file contains expected scenarios" do
    content = File.read!("features/admin_view_reviews.feature")

    assert content =~ "Feature: Admin View Trip Reviews"
    assert content =~ "Scenario: Admin views reviews on trip details page"
    assert content =~ "Scenario: Admin views rating distribution chart"
    assert content =~ "Scenario: Admin sees review summary on past trips page"
    assert content =~ "Scenario: Admin views trip with no reviews"
    assert content =~ "Scenario: Admin cannot view another admin's trip reviews"
  end
end
