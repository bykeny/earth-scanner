# FR-17: Purchase a Ticket - Unit Tests
defmodule Earthscanner.BookingsTest do
  use Earthscanner.DataCase

  import Earthscanner.AccountsFixtures
  import Earthscanner.TripsFixtures
  import Earthscanner.BookingsFixtures

  alias Earthscanner.Bookings
  alias Earthscanner.Bookings.Booking
  alias Earthscanner.Trips

  describe "bookings" do
    test "list_user_bookings/1 returns all bookings for a user" do
      user1 = user_fixture()
      user2 = user_fixture()
      booking1 = booking_fixture(%{user_id: user1.id})
      booking2 = booking_fixture(%{user_id: user1.id})
      _booking3 = booking_fixture(%{user_id: user2.id})

      bookings = Bookings.list_user_bookings(user1.id)
      booking_ids = Enum.map(bookings, & &1.id)

      assert length(bookings) == 2
      assert booking1.id in booking_ids
      assert booking2.id in booking_ids
    end

    test "get_booking!/1 returns the booking with given id" do
      booking = booking_fixture()
      result = Bookings.get_booking!(booking.id)

      assert result.id == booking.id
      assert result.user_id == booking.user_id
      assert result.trip_id == booking.trip_id
    end

    test "get_booking_by_user_and_trip/2 returns booking for user and trip" do
      user = user_fixture()
      trip = trip_fixture()
      booking = booking_fixture(%{user_id: user.id, trip_id: trip.id})

      result = Bookings.get_booking_by_user_and_trip(user.id, trip.id)

      assert result.id == booking.id
    end

    test "get_booking_by_user_and_trip/2 returns nil when no booking exists" do
      user = user_fixture()
      trip = trip_fixture()

      result = Bookings.get_booking_by_user_and_trip(user.id, trip.id)

      assert result == nil
    end

    test "has_purchased_ticket?/2 returns true when user has purchased ticket" do
      user = user_fixture()
      trip = trip_fixture()
      booking_fixture(%{user_id: user.id, trip_id: trip.id, status: "confirmed"})

      assert Bookings.has_purchased_ticket?(user.id, trip.id) == true
    end

    test "has_purchased_ticket?/2 returns false when user has not purchased ticket" do
      user = user_fixture()
      trip = trip_fixture()

      assert Bookings.has_purchased_ticket?(user.id, trip.id) == false
    end

    test "has_purchased_ticket?/2 returns false when booking is cancelled" do
      user = user_fixture()
      trip = trip_fixture()
      booking_fixture(%{user_id: user.id, trip_id: trip.id, status: "cancelled"})

      assert Bookings.has_purchased_ticket?(user.id, trip.id) == false
    end

    test "change_booking/1 returns a booking changeset" do
      booking = booking_fixture()
      assert %Ecto.Changeset{} = Bookings.change_booking(booking)
    end

    test "get_booking_count_for_trip/1 returns correct count" do
      trip = trip_fixture()
      user1 = user_fixture()
      user2 = user_fixture()

      booking_fixture(%{user_id: user1.id, trip_id: trip.id, status: "confirmed"})
      booking_fixture(%{user_id: user2.id, trip_id: trip.id, status: "confirmed"})
      # Should not be counted
      booking_fixture(%{trip_id: trip.id, status: "cancelled"})

      assert Bookings.get_booking_count_for_trip(trip.id) == 2
    end
  end

  describe "purchase_ticket/2" do
    test "successfully purchases a ticket" do
      admin = admin_fixture()
      user = user_fixture()
      trip = trip_fixture(%{admin_id: admin.id, available_tickets: 5})

      assert {:ok, booking} = Bookings.purchase_ticket(user, trip)
      assert booking.user_id == user.id
      assert booking.trip_id == trip.id
      assert booking.status == "confirmed"
      assert booking.purchased_at

      # Verify ticket count decreased
      updated_trip = Trips.get_trip!(trip.id)
      assert updated_trip.available_tickets == 4
    end

    test "fails when trip is sold out" do
      admin = admin_fixture()
      user = user_fixture()
      trip = trip_fixture(%{admin_id: admin.id, available_tickets: 1})

      # Update trip to sold out status bypassing validation
      {:ok, sold_out_trip} = Trips.update_trip(trip, %{available_tickets: 0})

      assert {:error, :sold_out} = Bookings.purchase_ticket(user, sold_out_trip)
    end

    test "fails when user tries to purchase same trip twice" do
      admin = admin_fixture()
      user = user_fixture()
      trip = trip_fixture(%{admin_id: admin.id, available_tickets: 5})

      # First purchase should succeed
      assert {:ok, _booking} = Bookings.purchase_ticket(user, trip)

      # Second purchase should fail
      assert {:error, :duplicate_booking} = Bookings.purchase_ticket(user, trip)

      # Ticket count should only decrease once
      updated_trip = Trips.get_trip!(trip.id)
      assert updated_trip.available_tickets == 4
    end

    test "atomic transaction - if booking fails, ticket count is not decremented" do
      admin = admin_fixture()
      user = user_fixture()
      trip = trip_fixture(%{admin_id: admin.id, available_tickets: 5})

      # Create a booking with the same user and trip to violate unique constraint
      booking_fixture(%{user_id: user.id, trip_id: trip.id})

      # This purchase should fail due to duplicate booking
      assert {:error, :duplicate_booking} = Bookings.purchase_ticket(user, trip)

      # Verify ticket count remained the same
      updated_trip = Trips.get_trip!(trip.id)
      assert updated_trip.available_tickets == 5
    end

    test "multiple users can purchase tickets for the same trip" do
      admin = admin_fixture()
      user1 = user_fixture()
      user2 = user_fixture()
      trip = trip_fixture(%{admin_id: admin.id, available_tickets: 10})

      assert {:ok, _booking1} = Bookings.purchase_ticket(user1, trip)
      assert {:ok, _booking2} = Bookings.purchase_ticket(user2, trip)

      updated_trip = Trips.get_trip!(trip.id)
      assert updated_trip.available_tickets == 8
    end

    test "concurrent purchases are handled correctly" do
      admin = admin_fixture()
      user1 = user_fixture()
      user2 = user_fixture()
      trip = trip_fixture(%{admin_id: admin.id, available_tickets: 1})

      # Use Task.async to simulate concurrent requests
      task1 = Task.async(fn -> Bookings.purchase_ticket(user1, trip) end)
      task2 = Task.async(fn -> Bookings.purchase_ticket(user2, trip) end)

      results = [Task.await(task1), Task.await(task2)]

      # One should succeed, one should fail
      success_count = Enum.count(results, fn result -> match?({:ok, _}, result) end)
      failure_count = Enum.count(results, fn result -> match?({:error, _}, result) end)

      assert success_count == 1
      assert failure_count == 1

      # Final ticket count should be 0
      updated_trip = Trips.get_trip!(trip.id)
      assert updated_trip.available_tickets == 0
    end
  end

  describe "future and past purchased trips" do
    test "list_future_purchased_trips/1 returns only future trips" do
      user = user_fixture()

      # Create past trip
      past_departure = DateTime.utc_now() |> DateTime.add(-1, :day)
      past_arrival = DateTime.add(past_departure, 2, :hour)

      past_trip =
        trip_fixture(%{
          departure_time: past_departure,
          arrival_time: past_arrival
        })

      # Create future trip
      future_departure = DateTime.utc_now() |> DateTime.add(1, :day)
      future_arrival = DateTime.add(future_departure, 2, :hour)

      future_trip =
        trip_fixture(%{
          departure_time: future_departure,
          arrival_time: future_arrival
        })

      booking_fixture(%{user_id: user.id, trip_id: past_trip.id})
      booking_fixture(%{user_id: user.id, trip_id: future_trip.id})

      future_bookings = Bookings.list_future_purchased_trips(user.id)

      assert length(future_bookings) == 1
      assert hd(future_bookings).trip_id == future_trip.id
    end

    test "list_past_purchased_trips/1 returns only past trips" do
      user = user_fixture()

      # Create past trip
      past_departure = DateTime.utc_now() |> DateTime.add(-1, :day)
      past_arrival = DateTime.add(past_departure, 2, :hour)

      past_trip =
        trip_fixture(%{
          departure_time: past_departure,
          arrival_time: past_arrival
        })

      # Create future trip
      future_departure = DateTime.utc_now() |> DateTime.add(1, :day)
      future_arrival = DateTime.add(future_departure, 2, :hour)

      future_trip =
        trip_fixture(%{
          departure_time: future_departure,
          arrival_time: future_arrival
        })

      booking_fixture(%{user_id: user.id, trip_id: past_trip.id})
      booking_fixture(%{user_id: user.id, trip_id: future_trip.id})

      past_bookings = Bookings.list_past_purchased_trips(user.id)

      assert length(past_bookings) == 1
      assert hd(past_bookings).trip_id == past_trip.id
    end

    test "only returns confirmed bookings" do
      user = user_fixture()

      future_departure = DateTime.utc_now() |> DateTime.add(1, :day)
      future_arrival = DateTime.add(future_departure, 2, :hour)

      future_trip1 =
        trip_fixture(%{
          departure_time: future_departure,
          arrival_time: future_arrival
        })

      future_trip2 =
        trip_fixture(%{
          departure_time: future_departure,
          arrival_time: future_arrival
        })

      booking_fixture(%{user_id: user.id, trip_id: future_trip1.id, status: "confirmed"})
      booking_fixture(%{user_id: user.id, trip_id: future_trip2.id, status: "cancelled"})

      future_bookings = Bookings.list_future_purchased_trips(user.id)
      past_bookings = Bookings.list_past_purchased_trips(user.id)

      assert length(future_bookings) == 1
      assert hd(future_bookings).trip_id == future_trip1.id
      assert length(past_bookings) == 0
    end
  end

  describe "get_purchased_trip_ids/1" do
    test "returns trip IDs for confirmed bookings only" do
      user = user_fixture()
      trip1 = trip_fixture()
      trip2 = trip_fixture()
      trip3 = trip_fixture()

      # Confirmed bookings
      booking_fixture(%{user_id: user.id, trip_id: trip1.id, status: "confirmed"})
      booking_fixture(%{user_id: user.id, trip_id: trip2.id, status: "confirmed"})

      # Cancelled booking - should not be included
      booking_fixture(%{user_id: user.id, trip_id: trip3.id, status: "cancelled"})

      trip_ids = Bookings.get_purchased_trip_ids(user.id)

      assert length(trip_ids) == 2
      assert trip1.id in trip_ids
      assert trip2.id in trip_ids
      assert trip3.id not in trip_ids
    end

    test "returns empty list when user has no confirmed bookings" do
      user = user_fixture()

      trip_ids = Bookings.get_purchased_trip_ids(user.id)

      assert trip_ids == []
    end

    test "returns empty list for non-existent user" do
      trip_ids = Bookings.get_purchased_trip_ids(999_999)

      assert trip_ids == []
    end

    test "only returns trip IDs for the specified user" do
      user1 = user_fixture()
      user2 = user_fixture()
      trip1 = trip_fixture()
      trip2 = trip_fixture()

      booking_fixture(%{user_id: user1.id, trip_id: trip1.id, status: "confirmed"})
      booking_fixture(%{user_id: user2.id, trip_id: trip2.id, status: "confirmed"})

      user1_trip_ids = Bookings.get_purchased_trip_ids(user1.id)
      user2_trip_ids = Bookings.get_purchased_trip_ids(user2.id)

      assert length(user1_trip_ids) == 1
      assert trip1.id in user1_trip_ids
      assert trip2.id not in user1_trip_ids

      assert length(user2_trip_ids) == 1
      assert trip2.id in user2_trip_ids
      assert trip1.id not in user2_trip_ids
    end
  end
end
