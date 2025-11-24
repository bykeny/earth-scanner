# FR-18
defmodule Earthscanner.BookingsReturnTest do
  use Earthscanner.DataCase

  import Earthscanner.AccountsFixtures
  import Earthscanner.TripsFixtures

  alias Earthscanner.{Bookings, Repo, Trips}
  alias Earthscanner.Bookings.Booking

  describe "return_ticket/2" do
    setup do
      user = user_fixture(%{role: "regular", username: "test_user", email: "test@example.com"})

      # Create admin for trips
      admin = user_fixture(%{role: "admin", username: "admin_test", email: "admin@example.com"})

      # Create a future trip - departure and arrival times correctly ordered
      departure_time = DateTime.utc_now() |> DateTime.add(30, :day)
      arrival_time = DateTime.add(departure_time, 2, :hour)

      future_trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "Berlin",
          departure_time: departure_time,
          arrival_time: arrival_time,
          available_tickets: 5,
          price: 150,
          transportation_mean: "train",
          admin_id: admin.id
        })

      # Create a past trip - with available_tickets > 0 (required by validation)
      past_departure = DateTime.utc_now() |> DateTime.add(-30, :day)
      past_arrival = DateTime.add(past_departure, 2, :hour)

      past_trip =
        trip_fixture(%{
          source_city: "Rome",
          destination_city: "Milan",
          departure_time: past_departure,
          arrival_time: past_arrival,
          # Changed from 0 to 5 to pass validation
          available_tickets: 5,
          price: 130,
          transportation_mean: "train",
          admin_id: admin.id
        })

      %{user: user, future_trip: future_trip, past_trip: past_trip, admin: admin}
    end

    test "successfully returns a ticket for a future trip", %{user: user, future_trip: trip} do
      # Purchase a ticket
      {:ok, booking} = Bookings.purchase_ticket(user, trip)
      initial_tickets = Repo.get!(Trips.Trip, trip.id).available_tickets

      # Return the ticket
      assert {:ok, returned_booking} = Bookings.return_ticket(booking.id, user.id)

      # Verify booking is cancelled
      assert returned_booking.status == "cancelled"
      assert returned_booking.cancelled_at != nil

      # Verify tickets incremented
      updated_trip = Repo.get!(Trips.Trip, trip.id)
      assert updated_trip.available_tickets == initial_tickets + 1

      # Verify user no longer has confirmed booking
      refute Bookings.has_purchased_ticket?(user.id, trip.id)
    end

    test "cannot return ticket for past trip", %{user: user, past_trip: trip} do
      # Manually create booking for past trip (bypassing purchase validation for test)
      {:ok, booking} =
        Repo.insert(%Booking{
          user_id: user.id,
          trip_id: trip.id,
          purchased_at: DateTime.utc_now() |> DateTime.truncate(:second),
          status: "confirmed"
        })

      # Try to return the ticket
      assert {:error, "Cannot return ticket for past trips"} =
               Bookings.return_ticket(booking.id, user.id)

      # Verify booking still exists and is confirmed
      existing_booking = Repo.get(Booking, booking.id)
      assert existing_booking.status == "confirmed"
    end

    test "cannot return ticket that doesn't exist", %{user: user} do
      assert {:error, "Booking not found"} = Bookings.return_ticket(99999, user.id)
    end

    test "cannot return another user's ticket", %{user: user, future_trip: trip} do
      other_user =
        user_fixture(%{username: "other_user", email: "other@example.com", role: "regular"})

      # Other user purchases ticket
      {:ok, booking} = Bookings.purchase_ticket(other_user, trip)

      # Current user tries to return other user's ticket
      assert {:error, "Not authorized"} = Bookings.return_ticket(booking.id, user.id)

      # Verify booking still exists and is confirmed
      existing_booking = Repo.get(Booking, booking.id)
      assert existing_booking.status == "confirmed"
    end

    test "cannot return already cancelled booking", %{user: user, future_trip: trip} do
      # Purchase and return ticket
      {:ok, booking} = Bookings.purchase_ticket(user, trip)
      {:ok, _} = Bookings.return_ticket(booking.id, user.id)

      # Try to return again
      assert {:error, "Booking is already cancelled"} =
               Bookings.return_ticket(booking.id, user.id)
    end

    test "transaction is atomic - both operations succeed together", %{
      user: user,
      future_trip: trip
    } do
      {:ok, booking} = Bookings.purchase_ticket(user, trip)
      initial_tickets = Repo.get!(Trips.Trip, trip.id).available_tickets

      # Return ticket
      assert {:ok, _} = Bookings.return_ticket(booking.id, user.id)

      # Both should have succeeded
      cancelled_booking = Repo.get(Booking, booking.id)
      assert cancelled_booking.status == "cancelled"

      updated_trip = Repo.get!(Trips.Trip, trip.id)
      assert updated_trip.available_tickets == initial_tickets + 1
    end

    test "increments available tickets by exactly 1", %{user: user, future_trip: trip} do
      {:ok, booking} = Bookings.purchase_ticket(user, trip)
      tickets_before = Repo.get!(Trips.Trip, trip.id).available_tickets

      {:ok, _} = Bookings.return_ticket(booking.id, user.id)

      tickets_after = Repo.get!(Trips.Trip, trip.id).available_tickets
      assert tickets_after == tickets_before + 1
    end

    test "multiple users can return tickets for same trip", %{future_trip: trip} do
      user1 = user_fixture(%{username: "user1", email: "user1@example.com", role: "regular"})
      user2 = user_fixture(%{username: "user2", email: "user2@example.com", role: "regular"})

      {:ok, booking1} = Bookings.purchase_ticket(user1, trip)
      {:ok, booking2} = Bookings.purchase_ticket(user2, trip)

      initial_tickets = Repo.get!(Trips.Trip, trip.id).available_tickets

      # Both users return their tickets
      assert {:ok, _} = Bookings.return_ticket(booking1.id, user1.id)
      assert {:ok, _} = Bookings.return_ticket(booking2.id, user2.id)

      # Tickets should be incremented by 2
      assert Repo.get!(Trips.Trip, trip.id).available_tickets == initial_tickets + 2
    end

    test "validates trip departure date is in the future", %{user: user, admin: admin} do
      # Create trip departing today (edge case)
      today_departure = DateTime.utc_now()
      today_arrival = DateTime.add(today_departure, 2, :hour)

      today_trip =
        trip_fixture(%{
          source_city: "London",
          destination_city: "Manchester",
          departure_time: today_departure,
          arrival_time: today_arrival,
          available_tickets: 5,
          price: 100,
          transportation_mean: "train",
          admin_id: admin.id
        })

      {:ok, booking} = Bookings.purchase_ticket(user, today_trip)

      # Should not allow return for trips departing today
      assert {:error, "Cannot return ticket for past trips"} =
               Bookings.return_ticket(booking.id, user.id)
    end

    test "sets cancelled_at timestamp when returning ticket", %{user: user, future_trip: trip} do
      {:ok, booking} = Bookings.purchase_ticket(user, trip)

      # Cancelled_at should be nil initially
      assert booking.cancelled_at == nil

      {:ok, returned_booking} = Bookings.return_ticket(booking.id, user.id)

      # Cancelled_at should now be set
      assert returned_booking.cancelled_at != nil
      assert DateTime.compare(returned_booking.cancelled_at, DateTime.utc_now()) in [:lt, :eq]
    end

    test "returns preloaded booking with trip", %{user: user, future_trip: trip} do
      {:ok, booking} = Bookings.purchase_ticket(user, trip)

      {:ok, returned_booking} = Bookings.return_ticket(booking.id, user.id)

      # Should have trip preloaded
      assert returned_booking.trip != nil
      assert returned_booking.trip.id == trip.id
    end

    test "return_ticket does not affect other user's bookings", %{user: user, future_trip: trip} do
      other_user = user_fixture(%{username: "other", email: "other@example.com", role: "regular"})

      # Both users purchase tickets
      {:ok, user_booking} = Bookings.purchase_ticket(user, trip)
      {:ok, other_booking} = Bookings.purchase_ticket(other_user, trip)

      # User returns their ticket
      {:ok, _} = Bookings.return_ticket(user_booking.id, user.id)

      # Other user's booking should still be confirmed
      other_booking_updated = Repo.get(Booking, other_booking.id)
      assert other_booking_updated.status == "confirmed"
      assert other_booking_updated.cancelled_at == nil
    end

    test "get_user_future_bookings excludes cancelled bookings", %{user: user, future_trip: trip} do
      # Purchase and return ticket
      {:ok, booking} = Bookings.purchase_ticket(user, trip)
      {:ok, _} = Bookings.return_ticket(booking.id, user.id)

      # Should not appear in future bookings
      future_bookings = Bookings.get_user_future_bookings(user.id)
      assert Enum.empty?(future_bookings)
    end

    test "return ticket maintains data integrity with constraints", %{
      user: user,
      future_trip: trip
    } do
      {:ok, booking} = Bookings.purchase_ticket(user, trip)

      # Return ticket
      {:ok, returned_booking} = Bookings.return_ticket(booking.id, user.id)

      # Verify foreign keys are intact
      assert returned_booking.user_id == user.id
      assert returned_booking.trip_id == trip.id

      # Verify we can still load related records
      booking_with_assocs = Repo.get(Booking, booking.id) |> Repo.preload([:user, :trip])
      assert booking_with_assocs.user.id == user.id
      assert booking_with_assocs.trip.id == trip.id
    end
  end

  describe "get_booking/1" do
    setup do
      user = user_fixture(%{role: "regular", username: "test_user", email: "test@example.com"})
      admin = user_fixture(%{role: "admin", username: "admin_test", email: "admin@example.com"})

      departure_time = DateTime.utc_now() |> DateTime.add(30, :day)
      arrival_time = DateTime.add(departure_time, 2, :hour)

      trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "Berlin",
          departure_time: departure_time,
          arrival_time: arrival_time,
          available_tickets: 5,
          price: 150,
          transportation_mean: "train",
          admin_id: admin.id
        })

      %{user: user, trip: trip}
    end

    test "returns booking with preloaded associations", %{user: user, trip: trip} do
      {:ok, booking} = Bookings.purchase_ticket(user, trip)

      retrieved_booking = Bookings.get_booking(booking.id)

      assert retrieved_booking.id == booking.id
      assert retrieved_booking.user != nil
      assert retrieved_booking.trip != nil
    end

    test "returns nil for non-existent booking" do
      assert Bookings.get_booking(99999) == nil
    end
  end
end
