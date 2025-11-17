defmodule EarthscannerWeb.ProfileController do
  use EarthscannerWeb, :controller

  alias Earthscanner.SearchHistory

  def show(conn, _params) do
    # Require authentication for profile access
    if conn.assigns[:current_user] do
      # Get user's search history
      search_history = SearchHistory.get_user_history(conn.assigns.current_user.id)

      render(conn, :show, search_history: search_history)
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
