defmodule Earthscanner.Trips do
  @moduledoc """
  The Trips context for managing trips.
  """

  import Ecto.Query, warn: false
  alias Earthscanner.Repo
  alias Earthscanner.Trips.Trip

  @doc """
  Returns the list of trips.

  ## Examples

      iex> list_trips()
      [%Trip{}, ...]

  """
  def list_trips do
    Repo.all(Trip)
  end

  @doc """
  Returns the list of future trips.

  ## Examples

      iex> list_future_trips()
      [%Trip{}, ...]

  """
  def list_future_trips do
    now = DateTime.utc_now()

    Trip
    |> where([t], t.departure_time > ^now)
    |> order_by([t], asc: t.departure_time)
    |> Repo.all()
  end

  @doc """
  Returns the list of past trips.

  ## Examples

      iex> list_past_trips()
      [%Trip{}, ...]

  """
  def list_past_trips do
    now = DateTime.utc_now()

    Trip
    |> where([t], t.departure_time <= ^now)
    |> order_by([t], desc: t.departure_time)
    |> Repo.all()
  end

  @doc """
  Returns the list of future trips for a specific admin.

  ## Examples

      iex> list_future_trips_by_admin(1)
      [%Trip{}, ...]

  """
  def list_future_trips_by_admin(admin_id) do
    now = DateTime.utc_now()

    Trip
    |> where([t], t.departure_time >= ^now)
    |> where([t], t.admin_id == ^admin_id)
    |> order_by([t], asc: t.departure_time)
    |> Repo.all()
  end

  @doc """
  Returns the list of past trips for a specific admin.
  """
  def list_past_trips_by_admin(admin_id) do
    now = DateTime.utc_now()

    Trip
    |> where([t], t.departure_time <= ^now)
    |> where([t], t.admin_id == ^admin_id)
    |> order_by([t], desc: t.departure_time)
    |> Repo.all()
  end

  @doc """
  Gets a single trip.

  Raises `Ecto.NoResultsError` if the Trip does not exist.

  ## Examples

      iex> get_trip!(123)
      %Trip{}

      iex> get_trip!(456)
      ** (Ecto.NoResultsError)

  """
  def get_trip!(id), do: Repo.get!(Trip, id)

  @doc """
  Gets a single trip.

  Returns nil if the Trip does not exist.

  ## Examples

      iex> get_trip(123)
      %Trip{}

      iex> get_trip(456)
      nil

  """
  def get_trip(id), do: Repo.get(Trip, id)

  @doc """
  Creates a trip.

  ## Examples

      iex> create_trip(%{field: value})
      {:ok, %Trip{}}

      iex> create_trip(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_trip(attrs \\ %{}) do
    %Trip{}
    |> Trip.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a trip.

  ## Examples

      iex> update_trip(trip, %{field: new_value})
      {:ok, %Trip{}}

      iex> update_trip(trip, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_trip(%Trip{} = trip, attrs) do
    trip
    |> Trip.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a trip.

  ## Examples

      iex> delete_trip(trip)
      {:ok, %Trip{}}

      iex> delete_trip(trip)
      {:error, %Ecto.Changeset{}}

  """
  def delete_trip(%Trip{} = trip) do
    # For MVP: Prevent deletion if tickets have been sold
    # Check if available_tickets is less than some initial value
    # Since we don't have total_tickets, we'll assume initial available_tickets represents total capacity
    # and prevent deletion if any tickets have been sold (available_tickets < initial value)
    # For now, we'll allow deletion but this can be enhanced in future sprints

    Repo.delete(trip)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking trip changes.

  ## Examples

      iex> change_trip(trip)
      %Ecto.Changeset{data: %Trip{}}

  """
  def change_trip(%Trip{} = trip, attrs \\ %{}) do
    Trip.changeset(trip, attrs)
  end

  def search_trips(source, destination, params \\ %{}) do
    now = DateTime.utc_now()

    base_query =
      from(t in Trip,
        where: ilike(t.source_city, ^"%#{source}%"),
        where: ilike(t.destination_city, ^"%#{destination}%"),
        where: t.departure_time >= ^now
      )

    base_query
    # already implemented
    |> filter_trips(params)
    # NEW
    |> sort_trips(params)
    |> Repo.all()
  end

  @doc """
  Sort trips based on params.

  Supported params (string values, e.g. from query params):

    * "sort_by"  - "price" | "co2" | "duration" | "departure_time"
    * "sort_dir" - "asc" | "desc"

  Defaults:
    * sort_by  = "departure_time"
    * sort_dir = "asc"
  """
  def sort_trips(query, params) when is_map(params) do
    sort_by = Map.get(params, "sort_by", "departure_time")
    sort_dir = Map.get(params, "sort_dir", "asc")

    field =
      case sort_by do
        "price" -> :price
        "co2" -> :co2_pollution
        "duration" -> :duration_minutes
        "departure_time" -> :departure_time
        _ -> :departure_time
      end

    dir =
      case sort_dir do
        "desc" -> :desc
        _ -> :asc
      end

    apply_sort(query, field, dir)
  end

  defp apply_sort(query, field, :asc) do
    from t in query,
      order_by: [asc: field(t, ^field)]
  end

  defp apply_sort(query, field, :desc) do
    from t in query,
      order_by: [desc: field(t, ^field)]
  end

  @doc """
  Calculates the recommended price for a trip based on similar trips.

  ## Examples

      iex> calculate_recommended_price(%{transportation_mean: "plane", source_city: "Tallinn", destination_city: "Berlin", duration_minutes: 120})
      %{recommended_price: 150.0, count: 5}

      iex> calculate_recommended_price(%{transportation_mean: "bus", source_city: "Unknown", destination_city: "Nowhere", duration_minutes: 60})
      %{recommended_price: nil, count: 0, message: "No similar trips found"}

  """
  def calculate_recommended_price(trip_attrs) do
    similar_trips = find_similar_trips(trip_attrs)

    case similar_trips do
      [] ->
        %{recommended_price: nil, count: 0, message: "No similar trips found"}

      trips ->
        prices = Enum.map(trips, &Decimal.to_float/1)
        average_price = Enum.sum(prices) / length(prices)

        %{
          recommended_price: Decimal.from_float(average_price) |> Decimal.round(2),
          count: length(trips)
        }
    end
  end

  @doc """
  Builds a query to find similar trips based on transportation mean, cities, and duration range.

  Similar trips are defined as:
  - Same transportation mean
  - Same source and destination cities (case-insensitive, allowing reverse routes)
  - Duration within ±2 hours of the given duration
  - Selects only the price field for efficiency
  """
  def build_similar_trips_query(%{
        transportation_mean: transport,
        source_city: source,
        destination_city: dest,
        duration_minutes: duration
      }) do
    # ±2 hours
    duration_min = duration - 120
    duration_max = duration + 120

    from(t in Trip,
      where: t.transportation_mean == ^transport,
      where:
        (ilike(t.source_city, ^source) and ilike(t.destination_city, ^dest)) or
          (ilike(t.source_city, ^dest) and ilike(t.destination_city, ^source)),
      where: t.duration_minutes >= ^duration_min,
      where: t.duration_minutes <= ^duration_max,
      select: t.price
    )
  end

  @doc """
  Finds similar trips based on the given trip attributes.
  Returns a list of price decimals.
  """
  def find_similar_trips(trip_attrs) do
    trip_attrs
    |> build_similar_trips_query()
    |> Repo.all()
  end

  @doc """
  Applies filter conditions on top of the given base query.

  Expected params (strings, e.g. from query params):

    * "price_min"
    * "price_max"
    * "duration_min" (hours)
    * "duration_max" (hours)
    * "co2_max"
    * "depart_after"  (HH:MM)
    * "depart_before" (HH:MM)
    * "arrive_after"  (HH:MM)
    * "arrive_before" (HH:MM)

  Returns an `Ecto.Query`.
  """
  def filter_trips(base_query \\ Trip, params) when is_map(params) do
    base_query
    |> filter_price(params)
    |> filter_duration(params)
    |> filter_co2(params)
    |> filter_departure_time(params)
    |> filter_arrival_time(params)
  end

  # --- price range ---
  defp filter_price(query, %{"price_min" => min} = params) when min not in [nil, ""] do
    case Decimal.cast(min) do
      {:ok, min_dec} -> from t in query, where: t.price >= ^min_dec
      :error -> query
    end
    |> filter_price(Map.delete(params, "price_min"))
  end

  defp filter_price(query, %{"price_max" => max} = params) when max not in [nil, ""] do
    case Decimal.cast(max) do
      {:ok, max_dec} -> from t in query, where: t.price <= ^max_dec
      :error -> query
    end
    |> filter_price(Map.delete(params, "price_max"))
  end

  defp filter_price(query, _params), do: query

  # --- duration range (hours -> minutes) ---
  defp filter_duration(query, %{"duration_min" => min} = params) when min not in [nil, ""] do
    with {hours, ""} <- Integer.parse(min) do
      minutes = hours * 60
      query = from t in query, where: t.duration_minutes >= ^minutes
      filter_duration(query, Map.delete(params, "duration_min"))
    else
      _ -> filter_duration(query, Map.delete(params, "duration_min"))
    end
  end

  defp filter_duration(query, %{"duration_max" => max} = params) when max not in [nil, ""] do
    with {hours, ""} <- Integer.parse(max) do
      minutes = hours * 60
      query = from t in query, where: t.duration_minutes <= ^minutes
      filter_duration(query, Map.delete(params, "duration_max"))
    else
      _ -> filter_duration(query, Map.delete(params, "duration_max"))
    end
  end

  defp filter_duration(query, _params), do: query

  # --- CO₂ max ---
  defp filter_co2(query, %{"co2_max" => max}) when max not in [nil, ""] do
    case Decimal.cast(max) do
      {:ok, max_dec} -> from t in query, where: t.co2_pollution <= ^max_dec
      :error -> query
    end
  end

  defp filter_co2(query, _params), do: query

  # --- departure time range (by time of day) ---
  # Here we only compare the TIME part of departure_time.
  # This uses fragment("CAST(? AS time)") which works on Postgres.
  defp filter_departure_time(query, params) do
    query
    |> maybe_depart_after(params["depart_after"])
    |> maybe_depart_before(params["depart_before"])
  end

  defp maybe_depart_after(query, time_str) when time_str in [nil, ""], do: query

  defp maybe_depart_after(query, time_str) do
    case Time.from_iso8601(time_str <> ":00") do
      {:ok, time} ->
        from t in query,
          where: fragment("CAST(? AS time)", t.departure_time) >= ^time

      _ ->
        query
    end
  end

  defp maybe_depart_before(query, time_str) when time_str in [nil, ""], do: query

  defp maybe_depart_before(query, time_str) do
    case Time.from_iso8601(time_str <> ":00") do
      {:ok, time} ->
        from t in query,
          where: fragment("CAST(? AS time)", t.departure_time) <= ^time

      _ ->
        query
    end
  end

  # --- arrival time range (by time of day) ---
  defp filter_arrival_time(query, params) do
    query
    |> maybe_arrive_after(params["arrive_after"])
    |> maybe_arrive_before(params["arrive_before"])
  end

  defp maybe_arrive_after(query, time_str) when time_str in [nil, ""], do: query

  defp maybe_arrive_after(query, time_str) do
    case Time.from_iso8601(time_str <> ":00") do
      {:ok, time} ->
        from t in query,
          where: fragment("CAST(? AS time)", t.arrival_time) >= ^time

      _ ->
        query
    end
  end

  defp maybe_arrive_before(query, time_str) when time_str in [nil, ""], do: query

  defp maybe_arrive_before(query, time_str) do
    case Time.from_iso8601(time_str <> ":00") do
      {:ok, time} ->
        from t in query,
          where: fragment("CAST(? AS time)", t.arrival_time) <= ^time

      _ ->
        query
    end
  end

  def get_highlighted_trips(trips) do
    cheapest =
      Enum.min_by(trips, & &1.price, fn -> nil end)

    fastest =
      Enum.min_by(trips, & &1.duration_minutes, fn -> nil end)

    greenest =
      Enum.min_by(trips, & &1.co2_pollution, fn -> nil end)

    # Deduplicate while keeping order: cheapest → fastest → greenest
    [cheapest, fastest, greenest]
    |> Enum.reject(&is_nil/1)
    |> Enum.uniq_by(& &1.id)
  end
end
