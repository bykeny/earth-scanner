defmodule EarthscannerWeb.PastTripsController do
  use EarthscannerWeb, :controller

  alias Earthscanner.Bookings

  def index(conn, _params) do
    user = conn.assigns.current_user

    past_bookings = Bookings.get_user_past_bookings(user)

    render(conn, :index, past_bookings: past_bookings)
  end
end
