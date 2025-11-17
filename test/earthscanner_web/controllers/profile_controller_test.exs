defmodule EarthscannerWeb.ProfileControllerTest do
  use EarthscannerWeb.ConnCase

  import Earthscanner.AccountsFixtures
  alias Earthscanner.SearchHistory

  defp log_in_user(conn, user) do
    conn
    |> Plug.Test.init_test_session(%{})
    |> put_session(:user_id, user.id)
    |> put_session(:last_activity, System.system_time(:second))
  end

  setup %{conn: conn} do
    user = user_fixture()
    %{conn: log_in_user(conn, user), user: user}
  end

  describe "GET /profile" do
    test "shows profile page for logged in user", %{conn: conn} do
      conn = get(conn, ~p"/profile")

      assert html_response(conn, 200)
      assert conn.resp_body =~ "My Profile"
      assert conn.resp_body =~ "Account Information"
    end

    test "shows search history section for regular users", %{conn: conn, user: user} do
      # Create some search history
      SearchHistory.save_search(%{
        user_id: user.id,
        source_city: "Paris",
        destination_city: "Berlin",
        filters: %{"transportation_mean" => "train"}
      })

      SearchHistory.save_search(%{
        user_id: user.id,
        source_city: "London",
        destination_city: "Amsterdam"
      })

      conn = get(conn, ~p"/profile")

      assert html_response(conn, 200)
      assert conn.resp_body =~ "Recent Searches"
      assert conn.resp_body =~ "Paris"
      assert conn.resp_body =~ "Berlin"
      assert conn.resp_body =~ "London"
      assert conn.resp_body =~ "Amsterdam"
    end

    test "does not show search history for admin users", %{conn: conn} do
      # Create an admin user
      admin = user_fixture(%{role: "admin"})
      conn = conn |> log_in_user(admin) |> get(~p"/profile")

      assert html_response(conn, 200)
      refute conn.resp_body =~ "Recent Searches"
    end

    test "shows empty state when no search history", %{conn: conn} do
      conn = get(conn, ~p"/profile")

      assert html_response(conn, 200)
      assert conn.resp_body =~ "No recent searches found"
    end

    test "redirects to login when not authenticated" do
      conn = build_conn() |> get(~p"/profile")

      assert redirected_to(conn) == ~p"/login"

      assert Phoenix.Flash.get(conn.assigns.flash, :error) ==
               "You must be logged in to view your profile."
    end
  end

  describe "DELETE /profile/searches/:id" do
    setup %{user: user} do
      {:ok, search} =
        SearchHistory.save_search(%{
          user_id: user.id,
          source_city: "Paris",
          destination_city: "Berlin"
        })

      %{search: search}
    end

    test "deletes user's own search", %{conn: conn, search: search, user: user} do
      conn = delete(conn, ~p"/profile/searches/#{search.id}")

      assert redirected_to(conn) == ~p"/profile"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) == "Search removed from history."

      # Verify search is deleted
      assert SearchHistory.get_user_history(user.id) == []
    end

    test "cannot delete another user's search", %{conn: conn} do
      other_user = user_fixture()

      {:ok, other_search} =
        SearchHistory.save_search(%{
          user_id: other_user.id,
          source_city: "London",
          destination_city: "Madrid"
        })

      conn = delete(conn, ~p"/profile/searches/#{other_search.id}")

      assert redirected_to(conn) == ~p"/profile"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) == "Unable to remove search."

      # Verify search still exists
      assert length(SearchHistory.get_user_history(other_user.id)) == 1
    end

    test "redirects to login when not authenticated", %{search: search} do
      conn = build_conn() |> delete(~p"/profile/searches/#{search.id}")

      assert redirected_to(conn) == ~p"/login"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) == "You must be logged in."
    end
  end

  describe "DELETE /profile/searches" do
    setup %{user: user} do
      # Create multiple searches
      SearchHistory.save_search(%{
        user_id: user.id,
        source_city: "Paris",
        destination_city: "Berlin"
      })

      SearchHistory.save_search(%{
        user_id: user.id,
        source_city: "London",
        destination_city: "Amsterdam"
      })

      SearchHistory.save_search(%{
        user_id: user.id,
        source_city: "Rome",
        destination_city: "Milan"
      })

      :ok
    end

    test "clears all user's searches", %{conn: conn, user: user} do
      # Verify searches exist
      assert length(SearchHistory.get_user_history(user.id)) == 3

      conn = delete(conn, ~p"/profile/searches")

      assert redirected_to(conn) == ~p"/profile"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) == "Cleared 3 searches from history."

      # Verify all searches are deleted
      assert SearchHistory.get_user_history(user.id) == []
    end

    test "only clears current user's searches", %{conn: conn, user: user} do
      other_user = user_fixture()

      SearchHistory.save_search(%{
        user_id: other_user.id,
        source_city: "Tokyo",
        destination_city: "Osaka"
      })

      conn = delete(conn, ~p"/profile/searches")

      assert redirected_to(conn) == ~p"/profile"
      assert SearchHistory.get_user_history(user.id) == []
      assert length(SearchHistory.get_user_history(other_user.id)) == 1
    end

    test "redirects to login when not authenticated" do
      conn = build_conn() |> delete(~p"/profile/searches")

      assert redirected_to(conn) == ~p"/login"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) == "You must be logged in."
    end
  end
end
