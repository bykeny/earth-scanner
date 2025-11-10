defmodule EarthscannerWeb.TripController do
  use EarthscannerWeb, :controller

  def search(conn, params) do
    # Placeholder for search functionality - coming in Sprint 3
    render(conn, :search, params: params)
  end

  def show(conn, %{"id" => id}) do
    trip = Trips.get_trip!(id)

    # Protect: only the owner admin can view their own trip
    conn = EarthscannerWeb.Plugs.UserAuth.require_owner(conn, trip.user_id)

    render(conn, :show, trip: trip)
  end
end
