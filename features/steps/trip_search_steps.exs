defmodule TripSearchSteps do
  use WhiteBread.Context
  use Phoenix.ConnTest

  alias Earthscanner.Repo
  alias Earthscanner.Trips
  alias Earthscanner.Trips.Trip

  @endpoint EarthscannerWeb.Endpoint

  given_ ~r/^the following trips exist:$/ do
    fn state, %{table: rows} ->
      Enum.each(rows, fn row ->
        {:ok, _trip} =
          Trips.create_trip(%{
            source_city: row["source_city"],
            destination_city: row["destination_city"],
            transportation_mean: row["mode"],
            price: Decimal.new(row["price"]),
            co2_pollution: Decimal.new(row["co2"]),
            departure_time: DateTime.from_iso8601!(row["departure_time"]),
            arrival_time: DateTime.from_iso8601!(row["arrival_time"]),
            available_tickets: 10,
            trip_dates: [~D[2099-01-01]],
            admin_id: 1,
            average_rating:
              case Map.get(row, "rating") do
                nil -> nil
                "" -> nil
                value -> Decimal.new(value)
              end
          })
      end)

      {:ok, state}
    end
  end

  when_ ~r/^I search trips from "(?<source>[^"]+)" to "(?<dest>[^"]+)"$/ do
    fn state, %{source: source, dest: dest} ->
      results = Trips.search_trips(source, dest)
      {:ok, Map.put(state, :results, results)}
    end
  end

  when_ ~r/^I search trips from "(?<source>[^"]+)" to "(?<dest>[^"]+)" with:$/ do
    fn state, %{source: source, dest: dest, table: params} ->
      filters =
        Enum.map(params, fn row -> {row["column"], row["value"]} end)
        |> Enum.into(%{})

      results = Trips.search_trips(source, dest, filters)
      {:ok, Map.put(state, :results, results)}
    end
  end

  then_ ~r/^I should see (?<count>\d+) trips$/ do
    fn state, %{count: count} ->
      assert length(state.results) == String.to_integer(count)
      {:ok, state}
    end
  end

  then_ ~r/^all returned trips should have source "(?<city>[^"]+)"$/ do
    fn state, %{city: city} ->
      assert Enum.all?(state.results, &(&1.source_city == city))
      {:ok, state}
    end
  end

  then_ ~r/^all returned trips should have destination "(?<city>[^"]+)"$/ do
    fn state, %{city: city} ->
      assert Enum.all?(state.results, &(&1.destination_city == city))
      {:ok, state}
    end
  end

  then_ ~r/^the result prices should be <= (?<value>\d+)$/ do
    fn state, %{value: v} ->
      max = Decimal.new(v)
      assert Enum.all?(state.results, &(Decimal.cmp(&1.price, max) in [:lt, :eq]))
      {:ok, state}
    end
  end

  then_ ~r/^the result CO₂ should be <= (?<value>\d+)$/ do
    fn state, %{value: v} ->
      max = Decimal.new(v)
      assert Enum.all?(state.results, &(Decimal.cmp(&1.co2_pollution, max) in [:lt, :eq]))
      {:ok, state}
    end
  end

  then_ ~r/^the result durations should be <= (?<value>\d+)$/ do
    fn state, %{value: v} ->
      max_minutes = String.to_integer(v)
      assert Enum.all?(state.results, &(&1.duration_minutes <= max_minutes))
      {:ok, state}
    end
  end

  then_ ~r/^all trips should depart between "(?<after>[^"]+)" and "(?<before>[^"]+)"$/ do
    fn state, %{after: after_str, before: before_str} ->
      {:ok, t_after} = Time.from_iso8601(after_str <> ":00")
      {:ok, t_before} = Time.from_iso8601(before_str <> ":00")

      assert Enum.all?(state.results, fn trip ->
               time_only =
                 Time.from_iso8601!(
                   trip.departure_time
                   |> DateTime.to_time()
                   |> Time.to_iso8601()
                 )

               time_only >= t_after and time_only <= t_before
             end)

      {:ok, state}
    end
  end

  then_ ~r/^the result ratings should be >= (?<value>\\d+\\.\\d+)$/ do
    fn state, %{value: v} ->
      min_rating = Decimal.new(v)

      assert Enum.all?(state.results, fn trip ->
               trip.average_rating &&
                 Decimal.cmp(trip.average_rating, min_rating) in [:gt, :eq]
             end)

      {:ok, state}
    end
  end
end
