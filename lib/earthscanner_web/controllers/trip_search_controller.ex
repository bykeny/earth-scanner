defmodule EarthscannerWeb.TripSearchController do
  use EarthscannerWeb, :controller

  alias Earthscanner.Trips
  alias Earthscanner.SearchHistory
  alias Earthscanner.Bookings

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

    # Save search to history if user is logged in and search was performed
    if search_performed && conn.assigns[:current_user] do
      save_search_to_history(conn.assigns.current_user, source, destination, filters_and_sort)
    end

    # Get purchased trip IDs for the current user
    purchased_trip_ids =
      if conn.assigns[:current_user] do
        Bookings.get_purchased_trip_ids(conn.assigns.current_user.id)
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
      search_performed: search_performed,
      purchased_trip_ids: purchased_trip_ids
    )
  end

  # POST /search from the top search form
  def search(conn, %{"search" => %{"source_city" => source, "destination_city" => dest}}) do
    redirect(conn, to: ~p"/search?source=#{source}&destination=#{dest}")
  end

  # Helper function to save search to history
  defp save_search_to_history(user, source, destination, filters) do
    search_attrs = %{
      user_id: user.id,
      source_city: source,
      destination_city: destination,
      filters: filters,
      search_date: Map.get(filters, "date"),
      transportation_mean: Map.get(filters, "transportation_mean")
    }

    case SearchHistory.save_search(search_attrs) do
      {:ok, _search} -> :ok
      # Log error in production
      {:error, _changeset} -> :error
    end
  end
end
