defmodule Earthscanner.Trips do
  @moduledoc """
  The Trips context for managing trips.
  """

  import Ecto.Query, warn: false
  alias Earthscanner.Repo
  alias Earthscanner.Trips.Trip
  alias Earthscanner.Trips.Review
  alias Earthscanner.Bookings
  alias Earthscanner.Notifications

  @notifiable_trip_fields [
    :departure_time,
    :arrival_time,
    :departure_location,
    :source_city,
    :destination_city,
    :transportation_mean,
    :price,
    :co2_pollution,
    :available_tickets
  ]

  # Replace the create_review/3 function in lib/earthscanner/trips.ex

  @doc """
  Creates or updates a review for a trip.

  User Story: EXTRA-01
  Validates that:
  - User has purchased the trip
  - Trip departure date is in the past
  - Rating is between 1-5
  - Review text is 20-500 characters if provided

  ## Examples

      iex> create_review(user, trip, %{rating: 5, review_text: "Great trip!"})
      {:ok, %Review{}}

      iex> create_review(user, trip, %{rating: 6})
      {:error, %Ecto.Changeset{}}

  """
  def create_review(user, trip, attrs) do
    # Check if user can review this trip
    case can_review_trip?(user, trip) do
      {:ok, _} ->
        # Check if review already exists
        case get_review(user.id, trip.id) do
          nil ->
            # Create new review - merge user_id and trip_id with attrs
            review_attrs =
              attrs
              # Convert all keys to strings
              |> Map.new(fn {k, v} -> {to_string(k), v} end)
              |> Map.put("user_id", user.id)
              |> Map.put("trip_id", trip.id)

            result =
              %Review{}
              |> Review.changeset(review_attrs)
              |> Repo.insert()

            case result do
              {:ok, review} ->
                update_trip_rating(trip.id)
                {:ok, Repo.preload(review, [:user, :trip])}

              error ->
                error
            end

          existing_review ->
            # Update existing review - only pass the attrs, not user_id/trip_id
            review_attrs = Map.new(attrs, fn {k, v} -> {to_string(k), v} end)

            result =
              existing_review
              |> Review.changeset(review_attrs)
              |> Repo.update()

            case result do
              {:ok, review} ->
                update_trip_rating(trip.id)
                {:ok, Repo.preload(review, [:user, :trip])}

              error ->
                error
            end
        end

      {:error, reason} ->
        {:error, reason}
    end
  end

  @doc """
  Gets a review for a user and trip combination.

  ## Examples

      iex> get_review(123, 456)
      %Review{}

      iex> get_review(123, 456)
      nil

  """
  def get_review(user_id, trip_id) do
    Review
    |> where([r], r.user_id == ^user_id and r.trip_id == ^trip_id)
    |> Repo.one()
    |> case do
      nil -> nil
      review -> Repo.preload(review, [:user, :trip])
    end
  end

  @doc """
  Gets a single review by ID.

  ## Examples

      iex> get_review!(123)
      %Review{}

      iex> get_review!(999)
      ** (Ecto.NoResultsError)

  """
  def get_review!(id) do
    Review
    |> Repo.get!(id)
    |> Repo.preload([:user, :trip])
  end

  @doc """
  Checks if a user can review a trip.

  Requirements (EXTRA-01):
  - User must have purchased a ticket for the trip
  - Trip departure date must be in the past

  ## Examples

      iex> can_review_trip?(user, trip)
      {:ok, :can_review}

      iex> can_review_trip?(user, trip)
      {:error, "You have not purchased this trip"}

  """
  def can_review_trip?(user, trip) do
    cond do
      !Bookings.has_purchased_ticket?(user.id, trip.id) ->
        {:error, "You have not purchased this trip"}

      !trip_is_past?(trip) ->
        {:error, "You can only review trips that have already departed"}

      true ->
        {:ok, :can_review}
    end
  end

  @doc """
  Checks if a trip's departure date is in the past.
  """
  def trip_is_past?(%Trip{departure_time: departure_time}) do
    DateTime.compare(departure_time, DateTime.utc_now()) == :lt
  end

  @doc """
  Lists all reviews for a trip, sorted by most recent first.

  User Story: EXTRA-02 (View Ratings and Reviews)

  ## Examples

      iex> list_reviews_for_trip(123)
      [%Review{}, ...]

  """
  def list_reviews_for_trip(trip_id) do
    Review
    |> where([r], r.trip_id == ^trip_id)
    |> order_by([r], desc: r.inserted_at)
    |> preload(:user)
    |> Repo.all()
  end

  @doc """
  Recalculates and updates the average rating and review count for a trip.

  User Story: EXTRA-01
  This is called automatically after creating or updating a review.

  ## Examples

      iex> update_trip_rating(123)
      {:ok, %Trip{}}

  """
  def update_trip_rating(trip_id) do
    # Calculate average rating and count from reviews
    result =
      Review
      |> where([r], r.trip_id == ^trip_id)
      |> select([r], %{
        avg_rating: avg(r.rating),
        count: count(r.id)
      })
      |> Repo.one()

    trip = get_trip!(trip_id)

    case result do
      %{avg_rating: nil, count: 0} ->
        # No reviews, set to nil
        trip
        |> Ecto.Changeset.change(%{average_rating: nil, review_count: 0})
        |> Repo.update()

      %{avg_rating: %Decimal{} = avg, count: count} ->
        # PostgreSQL avg() returns Decimal - just round it
        avg_rating = Decimal.round(avg, 2)

        trip
        |> Ecto.Changeset.change(%{average_rating: avg_rating, review_count: count})
        |> Repo.update()

      %{avg_rating: avg, count: count} when is_float(avg) ->
        # In case it returns float (SQLite or other DB)
        avg_rating = Decimal.from_float(avg) |> Decimal.round(2)

        trip
        |> Ecto.Changeset.change(%{average_rating: avg_rating, review_count: count})
        |> Repo.update()

      %{avg_rating: avg, count: count} when is_integer(avg) ->
        # In case it returns integer
        avg_rating = Decimal.new(avg)

        trip
        |> Ecto.Changeset.change(%{average_rating: avg_rating, review_count: count})
        |> Repo.update()
    end
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking review changes.

  ## Examples

      iex> change_review(review)
      %Ecto.Changeset{data: %Review{}}

  """
  def change_review(%Review{} = review, attrs \\ %{}) do
    Review.changeset(review, attrs)
  end

  @doc """
  Returns the list of trips.

  ## Examples

      iex> list_trips()
      [%Trip{}, ...]

  """
  def list_trips do
    Trip
    |> where([t], t.status != "cancelled")
    |> Repo.all()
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
    |> where([t], t.status != "cancelled")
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
    |> where([t], t.status != "cancelled")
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
    |> where([t], t.status != "cancelled")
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
    |> where([t], t.status != "cancelled")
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
  Gets a single trip with preloaded associations.

  Returns nil if the Trip does not exist.

  ## Examples

      iex> get_trip(123)
      %Trip{}

      iex> get_trip(456)
      nil

  """
  def get_trip(id) when is_integer(id) or is_binary(id) do
    try do
      Trip
      |> where([t], t.id == ^id)
      |> preload(:admin)
      |> Repo.one()
    rescue
      Ecto.Query.CastError -> nil
    end
  end

  def get_trip(_), do: nil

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
    changeset = Trip.update_changeset(trip, attrs)
    change_summary = collect_notifiable_changes(trip, changeset)

    case Repo.update(changeset) do
      {:ok, updated_trip} ->
        notified_count = maybe_notify_trip_update(updated_trip, change_summary)
        {:ok, %{updated_trip | notified_user_count: notified_count}}

      error ->
        error
    end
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

    # Notify users before deletion
    user_ids =
      trip.id
      |> Bookings.get_active_booking_user_ids()
      |> Enum.uniq()

    notify_trip_cancelled(trip, user_ids)

    # Cancel bookings before deletion
    Bookings.cancel_bookings_for_trip(trip.id)

    case Repo.delete(trip) do
      {:ok, deleted_trip} ->
        {:ok, %{deleted_trip | notified_user_count: length(user_ids)}}

      error ->
        error
    end
  end

  @doc """
  Cancels a trip without deleting it and notifies travelers with active bookings.
  Also cancels all confirmed bookings for the trip.
  """
  def cancel_trip(%Trip{} = trip) do
    user_ids =
      trip.id
      |> Bookings.get_active_booking_user_ids()
      |> Enum.uniq()

    Repo.transaction(fn ->
      Bookings.cancel_bookings_for_trip(trip.id)

      case trip |> Trip.cancel_changeset() |> Repo.update() do
        {:ok, cancelled_trip} ->
          notify_trip_cancelled(cancelled_trip, user_ids)
          %{cancelled_trip | notified_user_count: length(user_ids)}

        {:error, changeset} ->
          Repo.rollback(changeset)
      end
    end)
    |> case do
      {:ok, cancelled_trip} -> {:ok, cancelled_trip}
      {:error, %Ecto.Changeset{} = changeset} -> {:error, changeset}
      {:error, reason} -> {:error, reason}
    end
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
        where: t.departure_time >= ^now,
        where: t.status != "cancelled"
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
        "rating" -> :average_rating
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
    * "min_rating" (1-5)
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
    |> filter_min_rating(params)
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

  # --- average rating minimum ---
  defp filter_min_rating(query, %{"min_rating" => rating}) when rating not in [nil, ""] do
    case Integer.parse(rating) do
      {value, ""} when value in 1..5 ->
        min_rating = Decimal.new(value)

        from t in query,
          where: not is_nil(t.average_rating),
          where: t.average_rating >= ^min_rating

      _ ->
        query
    end
  end

  defp filter_min_rating(query, _params), do: query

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

  @doc """
  Returns up to 5 similar trips based on similarity algorithm.

  Similarity considers:
  - Source and destination cities
  - Price range (±20%)
  - Transportation means (optional preference)

  Excludes the current trip and past trips.
  Returns trips sorted by similarity score (most similar first).

  ## Examples

      iex> get_recommended_trips(trip_id, limit \\ 5)
      [%Trip{}, ...]

  """
  def get_recommended_trips(trip_id, limit \\ 5) do
    current_trip = get_trip(trip_id)

    if current_trip do
      calculate_recommendations(current_trip, limit)
    else
      []
    end
  end

  defp calculate_recommendations(%Trip{} = current_trip, limit) do
    now = DateTime.utc_now()
    # ±20%
    price_range = Decimal.mult(current_trip.price, Decimal.new("0.2"))
    min_price = Decimal.sub(current_trip.price, price_range)
    max_price = Decimal.add(current_trip.price, price_range)

    # Get candidate trips (future trips, excluding current)
    candidate_trips =
      Trip
      |> where([t], t.id != ^current_trip.id)
      |> where([t], t.departure_time > ^now)
      |> where([t], t.status != "cancelled")
      |> where([t], t.price >= ^min_price and t.price <= ^max_price)
      |> preload(:admin)
      |> Repo.all()

    # Calculate similarity scores and sort
    candidate_trips
    |> Enum.map(&{&1, calculate_similarity_score(&1, current_trip)})
    |> Enum.filter(fn {_trip, score} -> score > 0 end)
    |> Enum.sort_by(fn {_trip, score} -> score end, :desc)
    |> Enum.take(limit)
    |> Enum.map(fn {trip, _score} -> trip end)
  end

  defp calculate_similarity_score(%Trip{} = candidate, %Trip{} = current) do
    source_score = city_similarity_score(candidate.source_city, current.source_city)
    dest_score = city_similarity_score(candidate.destination_city, current.destination_city)

    transport_score =
      transportation_similarity_score(candidate.transportation_mean, current.transportation_mean)

    # Weighted scoring: cities more important than transport
    source_score * 0.4 + dest_score * 0.4 + transport_score * 0.2
  end

  defp city_similarity_score(city1, city2) do
    cond do
      # Exact match
      String.downcase(city1) == String.downcase(city2) -> 1.0
      # Nearby cities
      city_nearby?(city1, city2) -> 0.7
      # Different cities
      true -> 0.0
    end
  end

  defp transportation_similarity_score(transport1, transport2) do
    if String.downcase(transport1) == String.downcase(transport2) do
      # Same transportation
      1.0
    else
      # Different transportation (still some similarity)
      0.3
    end
  end

  # Basic nearby city logic - can be enhanced with real geographic data
  defp city_nearby?(city1, city2) do
    # Simple heuristic: cities with similar names might be nearby
    # In production, this would use geographic coordinates
    city1_down = String.downcase(city1)
    city2_down = String.downcase(city2)

    String.contains?(city1_down, city2_down) or
      String.contains?(city2_down, city1_down) or
      String.jaro_distance(city1_down, city2_down) > 0.8
  end

  defp collect_notifiable_changes(trip, %Ecto.Changeset{} = changeset) do
    changeset.changes
    |> Map.take(@notifiable_trip_fields)
    |> Enum.reduce(%{}, fn {field, new_value}, acc ->
      old_value = Map.get(trip, field)

      if values_differ?(old_value, new_value) do
        Map.put(acc, field, {old_value, new_value})
      else
        acc
      end
    end)
  end

  defp values_differ?(old_value, new_value), do: old_value != new_value

  defp maybe_notify_trip_update(_trip, changes) when map_size(changes) == 0, do: 0

  defp maybe_notify_trip_update(trip, changes) do
    user_ids =
      trip.id
      |> Bookings.get_active_booking_user_ids()
      |> Enum.uniq()

    if user_ids != [] do
      message = build_update_message(trip, changes)

      Enum.each(user_ids, fn user_id ->
        Notifications.create_notification(%{
          user_id: user_id,
          message: message,
          notification_type: "trip_update",
          related_entity_id: trip.id
        })
      end)
    end

    length(user_ids)
  end

  defp notify_trip_cancelled(trip, user_ids) do
    Enum.each(user_ids, fn user_id ->
      Notifications.create_notification(%{
        user_id: user_id,
        message:
          "Your booking for #{trip_label(trip)} was cancelled. Status: confirmed -> cancelled.",
        notification_type: "trip_cancelled",
        related_entity_id: trip.id
      })
    end)
  end

  defp build_update_message(trip, changes) do
    change_text =
      changes
      |> Enum.sort_by(fn {field, _} -> field end)
      |> Enum.map(&format_field_change/1)
      |> Enum.join("; ")

    "Your booking for #{trip_label(trip)} was updated: #{change_text}"
  end

  defp format_field_change({:departure_time, {old, new}}) do
    "Departure #{format_datetime(old)} -> #{format_datetime(new)}"
  end

  defp format_field_change({:arrival_time, {old, new}}) do
    "Arrival #{format_datetime(old)} -> #{format_datetime(new)}"
  end

  defp format_field_change({:departure_location, {old, new}}) do
    "Location #{format_value(old)} -> #{format_value(new)}"
  end

  defp format_field_change({:source_city, {old, new}}) do
    "From #{format_value(old)} -> #{format_value(new)}"
  end

  defp format_field_change({:destination_city, {old, new}}) do
    "To #{format_value(old)} -> #{format_value(new)}"
  end

  defp format_field_change({:transportation_mean, {old, new}}) do
    "Transport #{format_value(old)} -> #{format_value(new)}"
  end

  defp format_field_change({:price, {old, new}}) do
    "Price #{format_price(old)} -> #{format_price(new)}"
  end

  defp format_field_change({:co2_pollution, {old, new}}) do
    "CO2 #{format_value(old)} -> #{format_value(new)}"
  end

  defp format_field_change({:available_tickets, {old, new}}) do
    "Available tickets #{format_value(old)} -> #{format_value(new)}"
  end

  defp format_field_change({field, {old, new}}) do
    "#{field}: #{format_value(old)} -> #{format_value(new)}"
  end

  defp format_value(nil), do: "not set"
  defp format_value(value) when is_binary(value), do: value
  defp format_value(%DateTime{} = dt), do: format_datetime(dt)
  defp format_value(%NaiveDateTime{} = dt), do: format_datetime(dt)
  defp format_value(other), do: to_string(other)

  defp format_datetime(%DateTime{} = dt), do: Calendar.strftime(dt, "%Y-%m-%d %H:%M")
  defp format_datetime(%NaiveDateTime{} = dt), do: Calendar.strftime(dt, "%Y-%m-%d %H:%M")
  defp format_datetime(_), do: "n/a"

  defp format_price(%Decimal{} = price), do: "€#{Decimal.to_string(price)}"
  defp format_price(price) when is_number(price), do: "€#{price}"
  defp format_price(nil), do: "not set"
  defp format_price(_), do: "n/a"

  defp trip_label(trip) do
    cond do
      trip.code && trip.code != "" ->
        "Trip #{trip.code}"

      true ->
        "Trip #{trip.source_city} -> #{trip.destination_city}"
    end
  end
end
