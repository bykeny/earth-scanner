# FR-07: Admin Trip Creation - Unit Tests
defmodule Earthscanner.TripsTest do
  use Earthscanner.DataCase

  alias Earthscanner.Trips
  alias Earthscanner.Trips.Trip

  import Earthscanner.AccountsFixtures
  import Earthscanner.TripsFixtures

  describe "trips" do
    @invalid_attrs %{
      transportation_mean: nil,
      source_city: nil,
      destination_city: nil,
      departure_time: nil,
      arrival_time: nil,
      price: nil,
      co2_pollution: nil,
      trip_dates: nil,
      available_tickets: nil
    }

    test "list_trips/0 returns all trips" do
      trip = trip_fixture()
      assert Trips.list_trips() == [trip]
    end

    test "list_future_trips/0 returns only future trips" do
      # Create a past trip
      past_departure = DateTime.utc_now() |> DateTime.add(-2, :day) |> DateTime.truncate(:second)
      past_arrival = DateTime.add(past_departure, 2, :hour) |> DateTime.truncate(:second)

      trip_fixture(%{
        departure_time: past_departure,
        arrival_time: past_arrival
      })

      # Create a future trip
      future_trip = trip_fixture()

      result = Trips.list_future_trips()
      assert length(result) == 1
      assert hd(result).id == future_trip.id
    end

    test "list_past_trips/0 returns only past trips" do
      # Create a past trip
      past_departure = DateTime.utc_now() |> DateTime.add(-2, :day) |> DateTime.truncate(:second)
      past_arrival = DateTime.add(past_departure, 2, :hour) |> DateTime.truncate(:second)

      past_trip =
        trip_fixture(%{
          departure_time: past_departure,
          arrival_time: past_arrival
        })

      # Create a future trip
      trip_fixture()

      result = Trips.list_past_trips()
      assert length(result) == 1
      assert hd(result).id == past_trip.id
    end

    test "get_trip!/1 returns the trip with given id" do
      trip = trip_fixture()
      assert Trips.get_trip!(trip.id).id == trip.id
    end

    test "get_trip/1 returns the trip with given id" do
      trip = trip_fixture()
      assert Trips.get_trip(trip.id).id == trip.id
    end

    test "get_trip/1 returns nil when trip doesn't exist" do
      assert Trips.get_trip(999_999) == nil
    end

    test "create_trip/1 with valid data creates a trip" do
      admin = admin_fixture()

      departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)
      arrival = DateTime.add(departure, 3, :hour) |> DateTime.truncate(:second)

      valid_attrs = %{
        transportation_mean: "plane",
        source_city: "Madrid",
        destination_city: "Paris",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("150.00"),
        co2_pollution: Decimal.new("200.00"),
        trip_dates: [Date.utc_today() |> Date.add(1)],
        available_tickets: 100,
        admin_id: admin.id
      }

      assert {:ok, %Trip{} = trip} = Trips.create_trip(valid_attrs)
      assert trip.transportation_mean == "plane"
      assert trip.source_city == "Madrid"
      assert trip.destination_city == "Paris"
      assert trip.price == Decimal.new("150.00")
      assert trip.co2_pollution == Decimal.new("200.00")
      assert trip.available_tickets == 100
      assert trip.duration_minutes == 180
      assert trip.admin_id == admin.id
    end

    test "create_trip/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Trips.create_trip(@invalid_attrs)
    end

    test "create_trip/1 with negative price returns error changeset" do
      admin = admin_fixture()

      departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)
      arrival = DateTime.add(departure, 2, :hour) |> DateTime.truncate(:second)

      invalid_attrs = %{
        transportation_mean: "plane",
        source_city: "Madrid",
        destination_city: "Paris",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("-10.00"),
        co2_pollution: Decimal.new("200.00"),
        trip_dates: [Date.utc_today() |> Date.add(1)],
        available_tickets: 100,
        admin_id: admin.id
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Trips.create_trip(invalid_attrs)
      assert "must be greater than 0" in errors_on(changeset).price
    end

    test "create_trip/1 with negative co2_pollution returns error changeset" do
      admin = admin_fixture()

      departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)
      arrival = DateTime.add(departure, 2, :hour) |> DateTime.truncate(:second)

      invalid_attrs = %{
        transportation_mean: "plane",
        source_city: "Madrid",
        destination_city: "Paris",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("150.00"),
        co2_pollution: Decimal.new("-50.00"),
        trip_dates: [Date.utc_today() |> Date.add(1)],
        available_tickets: 100,
        admin_id: admin.id
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Trips.create_trip(invalid_attrs)
      assert "must be greater than or equal to 0" in errors_on(changeset).co2_pollution
    end

    test "create_trip/1 with zero available_tickets returns error changeset" do
      admin = admin_fixture()

      departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)
      arrival = DateTime.add(departure, 2, :hour) |> DateTime.truncate(:second)

      invalid_attrs = %{
        transportation_mean: "plane",
        source_city: "Madrid",
        destination_city: "Paris",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("150.00"),
        co2_pollution: Decimal.new("200.00"),
        trip_dates: [Date.utc_today() |> Date.add(1)],
        available_tickets: 0,
        admin_id: admin.id
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Trips.create_trip(invalid_attrs)
      assert "must be greater than 0" in errors_on(changeset).available_tickets
    end

    test "create_trip/1 with invalid transportation_mean returns error changeset" do
      admin = admin_fixture()

      departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)
      arrival = DateTime.add(departure, 2, :hour) |> DateTime.truncate(:second)

      invalid_attrs = %{
        transportation_mean: "spaceship",
        source_city: "Madrid",
        destination_city: "Paris",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("150.00"),
        co2_pollution: Decimal.new("200.00"),
        trip_dates: [Date.utc_today() |> Date.add(1)],
        available_tickets: 100,
        admin_id: admin.id
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Trips.create_trip(invalid_attrs)
      assert "must be one of: plane, bus, train" in errors_on(changeset).transportation_mean
    end

    test "create_trip/1 with arrival before departure returns error changeset" do
      admin = admin_fixture()

      departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)
      arrival = DateTime.add(departure, -2, :hour) |> DateTime.truncate(:second)

      invalid_attrs = %{
        transportation_mean: "plane",
        source_city: "Madrid",
        destination_city: "Paris",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("150.00"),
        co2_pollution: Decimal.new("200.00"),
        trip_dates: [Date.utc_today() |> Date.add(1)],
        available_tickets: 100,
        admin_id: admin.id
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Trips.create_trip(invalid_attrs)
      assert "must be after departure time" in errors_on(changeset).arrival_time
    end

    test "create_trip/1 with empty trip_dates returns error changeset" do
      admin = admin_fixture()

      departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)
      arrival = DateTime.add(departure, 2, :hour) |> DateTime.truncate(:second)

      invalid_attrs = %{
        transportation_mean: "plane",
        source_city: "Madrid",
        destination_city: "Paris",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("150.00"),
        co2_pollution: Decimal.new("200.00"),
        trip_dates: [],
        available_tickets: 100,
        admin_id: admin.id
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Trips.create_trip(invalid_attrs)
      assert "must include at least one date" in errors_on(changeset).trip_dates
    end

    test "create_trip/1 automatically calculates duration_minutes" do
      admin = admin_fixture()

      departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)

      arrival =
        DateTime.add(departure, 5, :hour)
        |> DateTime.add(30, :minute)
        |> DateTime.truncate(:second)

      valid_attrs = %{
        transportation_mean: "train",
        source_city: "Barcelona",
        destination_city: "Valencia",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("45.00"),
        co2_pollution: Decimal.new("50.00"),
        trip_dates: [Date.utc_today() |> Date.add(1)],
        available_tickets: 200,
        admin_id: admin.id
      }

      assert {:ok, %Trip{} = trip} = Trips.create_trip(valid_attrs)
      # 5 hours 30 minutes = 330 minutes
      assert trip.duration_minutes == 330
    end

    test "update_trip/2 with valid data updates the trip" do
      trip = trip_fixture()
      update_attrs = %{price: Decimal.new("200.00"), available_tickets: 75}

      assert {:ok, %Trip{} = trip} = Trips.update_trip(trip, update_attrs)
      assert trip.price == Decimal.new("200.00")
      assert trip.available_tickets == 75
    end

    test "update_trip/2 with invalid data returns error changeset" do
      trip = trip_fixture()
      assert {:error, %Ecto.Changeset{}} = Trips.update_trip(trip, @invalid_attrs)
      assert trip.id == Trips.get_trip!(trip.id).id
    end

    test "delete_trip/1 deletes the trip" do
      trip = trip_fixture()
      assert {:ok, %Trip{}} = Trips.delete_trip(trip)
      assert_raise Ecto.NoResultsError, fn -> Trips.get_trip!(trip.id) end
    end

    test "delete_trip/1 returns error when trip doesn't exist" do
      # Create a trip and delete it
      trip = trip_fixture()
      {:ok, _} = Trips.delete_trip(trip)

      # Try to delete the same trip again - this will raise Ecto.StaleEntryError
      # which indicates the trip no longer exists
      assert_raise Ecto.StaleEntryError, fn ->
        Trips.delete_trip(trip)
      end
    end

    test "delete_trip/1 handles associated data correctly" do
      # Since we chose Option B: Allow deletion and let database constraints handle associated data
      # This test verifies that deletion succeeds even if associated data exists
      # In future sprints when bookings/reviews/alerts are added, they should be deleted via CASCADE
      trip = trip_fixture()

      # For now, just verify successful deletion
      assert {:ok, %Trip{}} = Trips.delete_trip(trip)
      assert Trips.get_trip(trip.id) == nil
    end

    test "change_trip/1 returns a trip changeset" do
      trip = trip_fixture()
      assert %Ecto.Changeset{} = Trips.change_trip(trip)
    end

    # FR-08: View Past Trips

    test "list_past_trips_by_admin/1 returns only past trips for specific admin" do
      admin1 = admin_fixture()
      admin2 = admin_fixture()

      # Create past trip for admin1
      past_departure = DateTime.utc_now() |> DateTime.add(-2, :day) |> DateTime.truncate(:second)
      past_arrival = DateTime.add(past_departure, 2, :hour) |> DateTime.truncate(:second)

      past_trip_admin1 =
        trip_fixture(%{
          departure_time: past_departure,
          arrival_time: past_arrival,
          admin_id: admin1.id
        })

      # Create past trip for admin2
      _past_trip_admin2 =
        trip_fixture(%{
          departure_time: past_departure,
          arrival_time: past_arrival,
          admin_id: admin2.id
        })

      # Create future trip for admin1
      trip_fixture(%{admin_id: admin1.id})

      # Get past trips for admin1
      result = Trips.list_past_trips_by_admin(admin1.id)

      assert length(result) == 1
      assert hd(result).id == past_trip_admin1.id
      assert hd(result).admin_id == admin1.id
    end

    test "list_past_trips_by_admin/1 returns empty list when admin has no past trips" do
      admin = admin_fixture()

      # Create only future trips
      trip_fixture(%{admin_id: admin.id})

      result = Trips.list_past_trips_by_admin(admin.id)
      assert result == []
    end

    test "list_past_trips_by_admin/1 orders trips by departure time desc" do
      admin = admin_fixture()

      # Create multiple past trips
      trip1_departure = DateTime.utc_now() |> DateTime.add(-5, :day) |> DateTime.truncate(:second)
      trip2_departure = DateTime.utc_now() |> DateTime.add(-2, :day) |> DateTime.truncate(:second)

      trip3_departure =
        DateTime.utc_now() |> DateTime.add(-10, :day) |> DateTime.truncate(:second)

      trip1 =
        trip_fixture(%{
          departure_time: trip1_departure,
          arrival_time: DateTime.add(trip1_departure, 2, :hour) |> DateTime.truncate(:second),
          admin_id: admin.id
        })

      trip2 =
        trip_fixture(%{
          departure_time: trip2_departure,
          arrival_time: DateTime.add(trip2_departure, 2, :hour) |> DateTime.truncate(:second),
          admin_id: admin.id
        })

      trip3 =
        trip_fixture(%{
          departure_time: trip3_departure,
          arrival_time: DateTime.add(trip3_departure, 2, :hour) |> DateTime.truncate(:second),
          admin_id: admin.id
        })

      result = Trips.list_past_trips_by_admin(admin.id)

      assert length(result) == 3
      # Most recent first
      assert Enum.at(result, 0).id == trip2.id
      assert Enum.at(result, 1).id == trip1.id
      assert Enum.at(result, 2).id == trip3.id
    end
  end

  describe "search_trips/2" do
    test "returns only future trips matching source and destination" do
      # Past trip
      trip_fixture(%{
        source_city: "Tartu",
        destination_city: "Tallinn",
        departure_time: DateTime.add(DateTime.utc_now(), -3600)
      })

      # Future trip
      t2 =
        trip_fixture(%{
          source_city: "Tartu",
          destination_city: "Tallinn",
          departure_time: DateTime.add(DateTime.utc_now(), 3600)
        })

      results = Trips.search_trips("Tartu", "Tallinn")

      assert length(results) == 1
      assert hd(results).id == t2.id
    end

    test "is case-insensitive when matching city names" do
      t =
        trip_fixture(%{
          source_city: "TARTU",
          destination_city: "TALLINN",
          departure_time: DateTime.add(DateTime.utc_now(), 3600)
        })

      results = Trips.search_trips("tartu", "tallinn")

      assert length(results) == 1
      assert hd(results).id == t.id
    end

    test "returns empty list when no trips match" do
      trip_fixture(%{
        source_city: "Helsinki",
        destination_city: "Stockholm",
        departure_time: DateTime.add(DateTime.utc_now(), 3600)
      })

      results = Trips.search_trips("Tartu", "Tallinn")

      assert results == []
    end

    test "returns trips ordered by departure_time ascending" do
      t1 =
        trip_fixture(%{
          source_city: "Tartu",
          destination_city: "Tallinn",
          departure_time: DateTime.add(DateTime.utc_now(), 7200)
        })

      t2 =
        trip_fixture(%{
          source_city: "Tartu",
          destination_city: "Tallinn",
          departure_time: DateTime.add(DateTime.utc_now(), 3600)
        })

      results = Trips.search_trips("Tartu", "Tallinn")

      assert results == [t2, t1]
    end
  end

  describe "calculate_recommended_price/1" do
    test "returns average price when similar trips exist" do
      admin = admin_fixture()

      # Create similar trips
      departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)
      arrival = DateTime.add(departure, 2, :hour) |> DateTime.truncate(:second)

      trip_fixture(%{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("100.00"),
        admin_id: admin.id
      })

      trip_fixture(%{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("200.00"),
        admin_id: admin.id
      })

      trip_attrs = %{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        duration_minutes: 120
      }

      result = Trips.calculate_recommended_price(trip_attrs)

      assert result.recommended_price == Decimal.new("150.00")
      assert result.count == 2
    end

    test "returns nil when no similar trips found" do
      trip_attrs = %{
        transportation_mean: "bus",
        source_city: "Unknown",
        destination_city: "Nowhere",
        duration_minutes: 60
      }

      result = Trips.calculate_recommended_price(trip_attrs)

      assert result.recommended_price == nil
      assert result.count == 0
      assert result.message == "No similar trips found"
    end

    test "filters trips by transportation mean" do
      admin = admin_fixture()

      departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)
      arrival = DateTime.add(departure, 2, :hour) |> DateTime.truncate(:second)

      # Plane trip
      trip_fixture(%{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("100.00"),
        admin_id: admin.id
      })

      # Bus trip with same cities
      trip_fixture(%{
        transportation_mean: "bus",
        source_city: "Tallinn",
        destination_city: "Berlin",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("50.00"),
        admin_id: admin.id
      })

      trip_attrs = %{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        duration_minutes: 120
      }

      result = Trips.calculate_recommended_price(trip_attrs)

      assert result.recommended_price == Decimal.new("100.00")
      assert result.count == 1
    end

    test "filters trips by cities case-insensitively" do
      admin = admin_fixture()

      departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)
      arrival = DateTime.add(departure, 2, :hour) |> DateTime.truncate(:second)

      trip_fixture(%{
        transportation_mean: "plane",
        source_city: "TALLINN",
        destination_city: "BERLIN",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("150.00"),
        admin_id: admin.id
      })

      trip_attrs = %{
        transportation_mean: "plane",
        source_city: "tallinn",
        destination_city: "berlin",
        duration_minutes: 120
      }

      result = Trips.calculate_recommended_price(trip_attrs)

      assert result.recommended_price == Decimal.new("150.00")
      assert result.count == 1
    end

    test "filters trips by duration range (±2 hours)" do
      admin = admin_fixture()

      departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)

      # Trip with 120 minutes duration
      trip_fixture(%{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        departure_time: departure,
        arrival_time: DateTime.add(departure, 120, :minute) |> DateTime.truncate(:second),
        price: Decimal.new("100.00"),
        admin_id: admin.id
      })

      # Trip with 300 minutes duration (outside range)
      trip_fixture(%{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        departure_time: departure,
        arrival_time: DateTime.add(departure, 300, :minute) |> DateTime.truncate(:second),
        price: Decimal.new("200.00"),
        admin_id: admin.id
      })

      trip_attrs = %{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        duration_minutes: 120
      }

      result = Trips.calculate_recommended_price(trip_attrs)

      assert result.recommended_price == Decimal.new("100.00")
      assert result.count == 1
    end

    test "includes reverse routes (source/destination swapped)" do
      admin = admin_fixture()

      departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)
      arrival = DateTime.add(departure, 2, :hour) |> DateTime.truncate(:second)

      # Trip from Berlin to Tallinn
      trip_fixture(%{
        transportation_mean: "plane",
        source_city: "Berlin",
        destination_city: "Tallinn",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("150.00"),
        admin_id: admin.id
      })

      # Trip from Tallinn to Berlin
      trip_fixture(%{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("160.00"),
        admin_id: admin.id
      })

      trip_attrs = %{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        duration_minutes: 120
      }

      result = Trips.calculate_recommended_price(trip_attrs)

      # Should include both trips (average of 150 + 160 = 155)
      assert result.recommended_price == Decimal.new("155.00")
      assert result.count == 2
    end

    test "handles price outliers correctly by calculating average" do
      admin = admin_fixture()

      departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)
      arrival = DateTime.add(departure, 2, :hour) |> DateTime.truncate(:second)

      # Normal prices
      trip_fixture(%{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("100.00"),
        admin_id: admin.id
      })

      trip_fixture(%{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("120.00"),
        admin_id: admin.id
      })

      # Outlier price
      trip_fixture(%{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("1000.00"),
        admin_id: admin.id
      })

      trip_attrs = %{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        duration_minutes: 120
      }

      result = Trips.calculate_recommended_price(trip_attrs)

      # Average of 100 + 120 + 1000 = 1220 / 3 = 406.666... rounded to 2 decimal places = 406.67
      assert result.recommended_price == Decimal.new("406.67")
      assert result.count == 3
    end

    test "returns correct average with decimal precision" do
      admin = admin_fixture()

      departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)
      arrival = DateTime.add(departure, 2, :hour) |> DateTime.truncate(:second)

      trip_fixture(%{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("10.50"),
        admin_id: admin.id
      })

      trip_fixture(%{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("20.75"),
        admin_id: admin.id
      })

      trip_attrs = %{
        transportation_mean: "plane",
        source_city: "Tallinn",
        destination_city: "Berlin",
        duration_minutes: 120
      }

      result = Trips.calculate_recommended_price(trip_attrs)

      # Average of 10.50 + 20.75 = 15.625
      assert result.recommended_price == Decimal.new("15.63")
      assert result.count == 2
    end
  end
end
