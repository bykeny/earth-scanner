defmodule EarthscannerWeb.UpcomingTripsController do
  use EarthscannerWeb, :controller

  alias Earthscanner.Bookings

  def index(%{assigns: %{current_user: nil}} = conn, _params) do
    conn
    |> put_flash(:error, "You must be logged in to access this page.")
    |> redirect(to: ~p"/login")
  end

  def index(%{assigns: %{current_user: user}} = conn, _params) do
    upcoming_bookings = Bookings.get_user_future_bookings(user)

    render(conn, :index, upcoming_bookings: upcoming_bookings)
  end
end
