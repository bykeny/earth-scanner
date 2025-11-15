defmodule EarthscannerWeb.TripSearchController do
  use EarthscannerWeb, :controller

  alias Earthscanner.Trips

  def index(conn, _params) do
    # show empty form on GET
    render(conn, :index, results: nil, count: nil)
  end

  def search(conn, %{"search" => %{"source_city" => source, "destination_city" => dest}}) do
    results = Trips.search_trips(source, dest)
    count = length(results)

    render(conn, :index,
      results: results,
      count: count,
      source_city: source,
      destination_city: dest
    )
  end
end
