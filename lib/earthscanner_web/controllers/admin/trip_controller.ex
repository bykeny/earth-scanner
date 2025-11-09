defmodule EarthscannerWeb.Admin.TripController do
  use EarthscannerWeb, :controller

  alias Earthscanner.Trips

  def index(conn, _params) do
    trips = Trips.list_trips()
    render(conn, :index, trips: trips)
  end

  def new(conn, _params) do
    render(conn, :new)
  end

  def future(conn, _params) do
    trips = Trips.list_future_trips()
    render(conn, :future, trips: trips)
  end

  def past(conn, _params) do
    trips = Trips.list_past_trips()
    render(conn, :past, trips: trips)
  end
end
