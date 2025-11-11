defmodule EarthscannerWeb.LayoutsTest do
  use EarthscannerWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  describe "navbar/1" do
    test "renders admin navigation for admin user" do
      assigns = %{
        current_user: %{role: "admin", username: "admin_user"},
        current_path: "/admin/trips"
      }

      html = render_component(&EarthscannerWeb.Layouts.navbar/1, assigns)

      # Assert admin links are present
      assert html =~ "My Trips"
      assert html =~ "Create Trip"
      assert html =~ "Future Trips"
      assert html =~ "Past Trips"

      # Assert quick search is not present
      refute html =~ "quick-search-form"

      # Assert logout is present
      assert html =~ "Hello, admin_user!"
      assert html =~ "Logout"
    end

    test "renders quick search for regular user" do
      assigns = %{
        current_user: %{role: "regular", username: "regular_user"},
        current_path: "/"
      }

      html = render_component(&EarthscannerWeb.Layouts.navbar/1, assigns)

      # Assert quick search is present
      assert html =~ "quick-search-form"
      assert html =~ "From"
      assert html =~ "To"
      assert html =~ "🔍"

      # Assert admin links are not present
      refute html =~ "My Trips"
      refute html =~ "Create Trip"

      # Assert logout is present
      assert html =~ "Hello, regular_user!"
      assert html =~ "Logout"
    end

    test "renders login/register for no user" do
      assigns = %{
        current_user: nil,
        current_path: "/"
      }

      html = render_component(&EarthscannerWeb.Layouts.navbar/1, assigns)

      # Assert login and register links are present
      assert html =~ "Login"
      assert html =~ "Register"

      # Assert quick search is not present
      refute html =~ "quick-search-form"

      # Assert admin links are not present
      refute html =~ "My Trips"
    end

    test "highlights active link based on current_path" do
      assigns = %{
        current_user: %{role: "admin", username: "admin_user"},
        current_path: "/admin/trips/new"
      }

      html = render_component(&EarthscannerWeb.Layouts.navbar/1, assigns)

      # Assert "Create Trip" link is active
      assert html =~ "Create Trip"
      assert html =~ "nav-link active"
      assert html =~ ~r/<a[^>]*href="\/admin\/trips\/new"[^>]*class="nav-link active"[^>]*>/

      # Assert other links are not active
      refute html =~ ~r/<a[^>]*class="nav-link active"[^>]*>My Trips<\/a>/
    end
  end

  describe "quick_search/1" do
    test "renders form with correct inputs and button" do
      html = render_component(&EarthscannerWeb.Layouts.quick_search/1, %{})

      # Assert form structure
      assert html =~ ~r/<form[^>]*action="\/trips\/search"[^>]*method="get"[^>]*>/

      # Assert source input
      assert html =~
               ~r/<input[^>]*type="text"[^>]*name="source"[^>]*placeholder="From"[^>]*required[^>]*>/

      # Assert destination input
      assert html =~
               ~r/<input[^>]*type="text"[^>]*name="destination"[^>]*placeholder="To"[^>]*required[^>]*>/

      # Assert submit button
      assert html =~ ~r/<button[^>]*type="submit"[^>]*>🔍<\/button>/
    end
  end
end
