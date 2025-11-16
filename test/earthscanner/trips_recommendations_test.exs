defmodule Earthscanner.TripsRecommendationsTest do
  use Earthscanner.DataCase

  alias Earthscanner.Trips
  alias Earthscanner.TripsFixtures

  describe "get_recommended_trips/2" do
    setup do
      # Create a base trip using the existing fixture with future date
      future_date = DateTime.add(DateTime.utc_now(), 7, :day)
      arrival_date = DateTime.add(future_date, 2, :hour)

      base_trip =
        TripsFixtures.trip_fixture(%{
          source_city: "Paris",
          destination_city: "Berlin",
          price: Decimal.new("100.0"),
          transportation_mean: "train",
          departure_time: future_date,
          arrival_time: arrival_date
        })

      %{base_trip: base_trip, future_date: future_date}
    end

    test "returns empty list for non-existent trip" do
      assert Trips.get_recommended_trips(999_999) == []
    end

    test "returns empty list when no similar trips exist", %{base_trip: base_trip} do
      # Only one trip exists (the base trip), so no recommendations
      assert Trips.get_recommended_trips(base_trip.id) == []
    end

    test "excludes the current trip from recommendations", %{
      base_trip: base_trip,
      future_date: future_date
    } do
      # Create identical trip
      trip_departure = DateTime.add(future_date, 1, :hour)
      trip_arrival = DateTime.add(trip_departure, 2, :hour)

      _identical_trip =
        TripsFixtures.trip_fixture(%{
          source_city: "Paris",
          destination_city: "Berlin",
          price: Decimal.new("100.0"),
          transportation_mean: "train",
          departure_time: trip_departure,
          arrival_time: trip_arrival
        })

      recommendations = Trips.get_recommended_trips(base_trip.id)
      trip_ids = Enum.map(recommendations, & &1.id)

      refute base_trip.id in trip_ids
    end

    test "filters by price range (±20%)", %{base_trip: base_trip, future_date: future_date} do
      # Base price: 100, so range is 80-120

      # Create trip within range (should appear)
      trip1_departure = DateTime.add(future_date, 1, :hour)
      trip1_arrival = DateTime.add(trip1_departure, 2, :hour)

      in_range_trip =
        TripsFixtures.trip_fixture(%{
          source_city: "Paris",
          destination_city: "Berlin",
          # Within ±20%
          price: Decimal.new("90.0"),
          transportation_mean: "train",
          departure_time: trip1_departure,
          arrival_time: trip1_arrival
        })

      # Create trip outside range (should not appear)
      trip2_departure = DateTime.add(future_date, 2, :hour)
      trip2_arrival = DateTime.add(trip2_departure, 2, :hour)

      _out_of_range_trip =
        TripsFixtures.trip_fixture(%{
          source_city: "Paris",
          destination_city: "Berlin",
          # Outside ±20%
          price: Decimal.new("150.0"),
          transportation_mean: "train",
          departure_time: trip2_departure,
          arrival_time: trip2_arrival
        })

      recommendations = Trips.get_recommended_trips(base_trip.id)
      assert length(recommendations) == 1
      assert hd(recommendations).id == in_range_trip.id
    end

    test "sorts by similarity score (exact city match first)", %{
      base_trip: base_trip,
      future_date: future_date
    } do
      # Create trips with different similarity levels

      # Exact match (highest score)
      trip1_departure = DateTime.add(future_date, 1, :hour)
      trip1_arrival = DateTime.add(trip1_departure, 2, :hour)

      exact_match =
        TripsFixtures.trip_fixture(%{
          source_city: "Paris",
          destination_city: "Berlin",
          price: Decimal.new("100.0"),
          transportation_mean: "train",
          departure_time: trip1_departure,
          arrival_time: trip1_arrival
        })

      # Partial match (medium score)
      trip2_departure = DateTime.add(future_date, 2, :hour)
      trip2_arrival = DateTime.add(trip2_departure, 2, :hour)

      _partial_match =
        TripsFixtures.trip_fixture(%{
          source_city: "Paris",
          # Different destination
          destination_city: "Munich",
          price: Decimal.new("100.0"),
          transportation_mean: "train",
          departure_time: trip2_departure,
          arrival_time: trip2_arrival
        })

      recommendations = Trips.get_recommended_trips(base_trip.id)

      # Should be sorted by similarity (exact match first)
      assert length(recommendations) >= 1
      assert hd(recommendations).id == exact_match.id
    end

    test "limits results to 5 trips", %{base_trip: base_trip, future_date: future_date} do
      # Create 7 similar trips
      1..7
      |> Enum.each(fn i ->
        trip_departure = DateTime.add(future_date, i, :hour)
        trip_arrival = DateTime.add(trip_departure, 2, :hour)

        TripsFixtures.trip_fixture(%{
          source_city: "Paris",
          destination_city: "Berlin",
          price: Decimal.new("100.0"),
          transportation_mean: "train",
          departure_time: trip_departure,
          arrival_time: trip_arrival
        })
      end)

      recommendations = Trips.get_recommended_trips(base_trip.id, 5)
      assert length(recommendations) == 5
    end
  end
end
