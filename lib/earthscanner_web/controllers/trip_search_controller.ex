defmodule EarthscannerWeb.TripSearchController do
  use EarthscannerWeb, :controller

  alias Earthscanner.Trips

  # GET /search?source=...&destination=...&price_min=...
  def index(conn, params) do
    case {Map.get(params, "source"), Map.get(params, "destination")} do
      {source, destination} when is_binary(source) and is_binary(destination) ->
        filters = Map.drop(params, ["source", "destination"])
        trips = Trips.search_trips(source, destination, filters)

        render(conn, :index,
          trips: trips,
          count: length(trips),
          source: source,
          destination: destination,
          filters: filters
        )

      _ ->
        # First load or /search without query params → show empty form, no results
        render(conn, :index,
          trips: nil,
          count: 0,
          source: "",
          destination: "",
          filters: %{}
        )
    end
  end

  # POST /search from the top search form
  def search(conn, %{"search" => %{"source_city" => source, "destination_city" => dest}}) do
    trips = Trips.search_trips(source, dest, %{})
    count = length(trips)

    render(conn, :index,
      trips: trips,
      count: count,
      source: source,
      destination: dest,
      filters: %{}
    )
  end
end
