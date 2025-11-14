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

    test "change_trip/1 returns a trip changeset" do
      trip = trip_fixture()
      assert %Ecto.Changeset{} = Trips.change_trip(trip)
    end
  end
end
