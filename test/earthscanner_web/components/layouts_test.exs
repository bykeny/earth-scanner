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

      # Assert admin links are not present
      refute html =~ "My Trips"
      refute html =~ "Create Trip"

      assert html =~ "Upcoming Trips"
      assert html =~ "Past Trips"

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

    test "highlights regular user nav based on current_path" do
      user = %Earthscanner.Accounts.User{username: "regular_user", role: "regular"}
      conn = Phoenix.ConnTest.build_conn()

      html =
        render_component(&EarthscannerWeb.Layouts.navbar/1,
          current_user: user,
          conn: conn,
          current_path: "/upcoming-trips"
        )

      assert html =~ ~r/<a[^>]*class="nav-link active"[^>]*>\s*Upcoming Trips\s*<\/a>/
      refute html =~ ~r/<a[^>]*class="nav-link active"[^>]*>\s*Search Trips\s*<\/a>/
      refute html =~ ~r/<a[^>]*class="nav-link active"[^>]*>\s*Past Trips\s*<\/a>/
    end
  end

  # describe "quick_search/1" do
  #   test "renders form with correct inputs and button" do
  #     html = render_component(&EarthscannerWeb.Layouts.quick_search/1, %{})
  #
  #     # Assert form structure
  #     assert html =~ ~r/<form[^>]*action="\/trips\/search"[^>]*method="get"[^>]*>/
  #
  #     # Assert source input
  #     assert html =~
  #              ~r/<input[^>]*type="text"[^>]*name="source"[^>]*placeholder="From"[^>]*required[^>]*>/
  #
  #     # Assert destination input
  #     assert html =~
  #              ~r/<input[^>]*type="text"[^>]*name="destination"[^>]*placeholder="To"[^>]*required[^>]*>/
  #
  #     # Assert submit button
  #     assert html =~ ~r/<button[^>]*type="submit"[^>]*>🔍<\/button>/
  #   end
  # end

  describe "FR-26: Admin Navigation" do
    test "renders admin links when current_user is admin" do
      admin = %Earthscanner.Accounts.User{username: "admin_user", role: "admin"}
      conn = Phoenix.ConnTest.build_conn()

      html =
        render_component(&EarthscannerWeb.Layouts.navbar/1,
          current_user: admin,
          conn: conn,
          current_path: "/admin/trips"
        )

      # Admin-specific links should appear
      assert html =~ "My Trips"
      assert html =~ "Create Trip"
      assert html =~ "Future Trips"
      assert html =~ "Past Trips"

      # Non-admin links should not be duplicated
      refute html =~ "quick-search-form"
    end

    test "does not render admin links when current_user is regular user" do
      user = %Earthscanner.Accounts.User{username: "regular_user", role: "regular"}
      conn = Phoenix.ConnTest.build_conn()

      html =
        render_component(&EarthscannerWeb.Layouts.navbar/1,
          current_user: user,
          conn: conn,
          current_path: "/"
        )

      # Regular users should not see admin nav
      refute html =~ "My Trips"
      refute html =~ "Create Trip"
      refute html =~ "Future Trips"

      assert html =~ "Upcoming Trips"

      # But they should still see their profile/logout links
      assert html =~ "My Account"
      assert html =~ "Logout"
    end
  end
end
