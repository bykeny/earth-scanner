defmodule EarthscannerWeb.ProfileController do
  use EarthscannerWeb, :controller

  alias Earthscanner.SearchHistory
  alias Earthscanner.Bookings

  def show(conn, _params) do
    # Require authentication for profile access
    if conn.assigns[:current_user] do
      user = conn.assigns.current_user

      # Get user's search history
      search_history = SearchHistory.get_user_history(user.id)

      # Get purchased trips (only for regular users)
      {future_trips, past_trips} =
        if user.role == "regular" do
          {
            Bookings.list_future_purchased_trips(user.id),
            Bookings.list_past_purchased_trips(user.id)
          }
        else
          {[], []}
        end

      render(conn, :show,
        search_history: search_history,
        future_trips: future_trips,
        past_trips: past_trips
      )
    else
      conn
      |> put_flash(:error, "You must be logged in to view your profile.")
      |> redirect(to: ~p"/login")
    end
  end

  def clear_search(conn, %{"id" => search_id}) do
    if conn.assigns[:current_user] do
      case SearchHistory.get_search!(search_id) do
        search when search.user_id == conn.assigns.current_user.id ->
          SearchHistory.delete_search(search)

          conn
          |> put_flash(:info, "Search removed from history.")
          |> redirect(to: ~p"/profile")

        _ ->
          conn
          |> put_flash(:error, "Unable to remove search.")
          |> redirect(to: ~p"/profile")
      end
    else
      conn
      |> put_flash(:error, "You must be logged in.")
      |> redirect(to: ~p"/login")
    end
  end

  def clear_all_searches(conn, _params) do
    if conn.assigns[:current_user] do
      {count, _} = SearchHistory.clear_user_history(conn.assigns.current_user.id)

      conn
      |> put_flash(:info, "Cleared #{count} searches from history.")
      |> redirect(to: ~p"/profile")
    else
      conn
      |> put_flash(:error, "You must be logged in.")
      |> redirect(to: ~p"/login")
    end
  end
end
