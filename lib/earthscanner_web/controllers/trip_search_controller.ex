defmodule EarthscannerWeb.TripSearchController do
  use EarthscannerWeb, :controller

  alias Earthscanner.Trips

  # GET /search
  def index(conn, params) do
    source = Map.get(params, "source", "")
    destination = Map.get(params, "destination", "")

    # everything except source/destination is treated as filters + sort
    filters_and_sort =
      params
      |> Map.drop(["source", "destination"])

    sort_by = Map.get(filters_and_sort, "sort_by", "departure_time")
    sort_dir = Map.get(filters_and_sort, "sort_dir", "asc")

    search_performed = source != "" and destination != ""

    trips =
      if search_performed do
        Trips.search_trips(source, destination, filters_and_sort)
      else
        []
      end

    count = length(trips)

    highlighted =
      if search_performed and count > 0 do
        Trips.get_highlighted_trips(trips)
      else
        []
      end

    render(conn, :index,
      source: source,
      destination: destination,
      filters: filters_and_sort,
      sort_by: sort_by,
      sort_dir: sort_dir,
      trips: trips,
      highlighted: highlighted,
      count: count,
      search_performed: search_performed
    )
  end

  # POST /search from the top search form
  def search(conn, %{"search" => %{"source_city" => source, "destination_city" => dest}}) do
    redirect(conn, to: ~p"/search?source=#{source}&destination=#{dest}")
  end
end
