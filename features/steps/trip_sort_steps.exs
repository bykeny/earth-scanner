defmodule TripSortSteps do
  use WhiteBread.Context
  use ExUnit.Assertions
  alias Earthscanner.Repo
  alias Earthscanner.Trips.Trip
  alias Earthscanner.Trips

  # Parses ISO timestamps
  defp parse_dt(str), do: DateTime.from_iso8601!(str)

  # Convert list of numbers like "10, 20, 30" into real integers
  defp to_int_list(str) do
    str
    |> String.split(",", trim: true)
    |> Enum.map(&String.trim/1)
    |> Enum.map(&String.to_integer/1)
  end

  given_ ~r/^the following trips exist:$/ do
    fn state, %{table: rows} ->
      for row <- rows do
        Trip.changeset(%Trip{}, %{
          price: Decimal.new(row["price"]),
          co2_pollution: Decimal.new(row["co2_pollution"]),
          duration_minutes: String.to_integer(row["duration_minutes"]),
          departure_time: parse_dt(row["departure_time"]),
          source_city: "Test A",
          destination_city: "Test B",
          average_rating:
            case Map.get(row, "average_rating") do
              nil -> nil
              "" -> nil
              value -> Decimal.new(value)
            end
        })
        |> Repo.insert!()
      end

      {:ok, state}
    end
  end

  given_ ~r/^the following rated trips exist:$/ do
    fn state, %{table: rows} ->
      for row <- rows do
        Trip.changeset(%Trip{}, %{
          price: Decimal.new(row["price"]),
          co2_pollution: Decimal.new(row["co2_pollution"]),
          duration_minutes: String.to_integer(row["duration_minutes"]),
          departure_time: parse_dt(row["departure_time"]),
          source_city: "Test A",
          destination_city: "Test B",
          average_rating: Decimal.new(row["average_rating"])
        })
        |> Repo.insert!()
      end

      {:ok, state}
    end
  end

  when_ ~r/^I sort trips by "([^"]*)" "([^"]*)"$/ do
    fn state, [field, dir] ->
      params = %{"sort" => field, "dir" => dir}

      results =
        Trips.sort_trips(Trip, params)
        |> Repo.all()

      {:ok, Map.put(state, :results, results)}
    end
  end

  then_ ~r/^the result order should be: (.*)$/ do
    fn %{results: results}, expected_str ->
      expected = to_int_list(expected_str)
      actual = Enum.map(results, &Decimal.to_integer(&1.price))
      assert actual == expected
      :ok
    end
  end

  then_ ~r/^the CO2 order should be: (.*)$/ do
    fn %{results: results}, expected_str ->
      expected = to_int_list(expected_str)
      actual = Enum.map(results, &Decimal.to_integer(&1.co2_pollution))
      assert actual == expected
      :ok
    end
  end

  then_ ~r/^the departure order should be: (.*)$/ do
    fn %{results: results}, expected_str ->
      expected =
        expected_str
        |> String.split(",", trim: true)
        |> Enum.map(&String.trim/1)

      actual =
        results
        |> Enum.map(&DateTime.to_time/1)
        |> Enum.map(&Time.to_iso8601/1)
        |> Enum.map(&String.slice(&1, 0, 5)) # HH:MM

      assert actual == expected
      :ok
    end
  end

  then_ ~r/^the rating order should be: (.*)$/ do
    fn %{results: results}, expected_str ->
      expected =
        expected_str
        |> String.split(",", trim: true)
        |> Enum.map(&String.trim/1)

      actual =
        results
        |> Enum.map(& &1.average_rating)
        |> Enum.map(&Decimal.to_string(&1, :normal))

      assert actual == expected
      :ok
    end
  end
end
