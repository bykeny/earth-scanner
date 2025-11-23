defmodule Earthscanner.BookingsPastTest do
  use Earthscanner.DataCase, async: true

  alias Earthscanner.{Bookings, Trips}
  alias Earthscanner.Bookings.Booking
  alias Earthscanner.AccountsFixtures

  #
  # --- Helpers ---------------------------------------------------------
  #

  defp create_user() do
    AccountsFixtures.user_fixture()
  end

  defp create_trip(attrs \\ %{}) do
    admin = AccountsFixtures.user_fixture(%{role: "admin"})

    defaults = %{
      source_city: "A",
      destination_city: "B",
      transportation_mean: "bus",
      departure_time: DateTime.utc_now() |> DateTime.add(-3600, :second),
      arrival_time: DateTime.utc_now(),
      price: Decimal.new("20.00"),
      co2_pollution: Decimal.new("10.00"),
      available_tickets: 20,
      trip_dates: [Date.utc_today()],
      admin_id: admin.id
    }

    {:ok, trip} = Trips.create_trip(Map.merge(defaults, attrs))
    trip
  end

  defp create_booking(user, trip, status \\ "confirmed") do
    {:ok, booking} =
      Bookings.create_booking(%{
        user_id: user.id,
        trip_id: trip.id,
        status: status,
        purchased_at: DateTime.utc_now()
      })

    booking
  end

  #
  # === TESTS ============================================================
  #

  test "get_user_past_bookings/1 returns empty when user has no past trips" do
    user = create_user()
    assert Bookings.get_user_past_bookings(user.id) == []
  end

  test "get_user_past_bookings/1 returns only past trips sorted by most recent first" do
    user = create_user()

    # older past trip (2 days ago)
    older_past_trip =
      create_trip(%{
        departure_time: DateTime.utc_now() |> DateTime.add(-48 * 3600, :second),
        arrival_time: DateTime.utc_now() |> DateTime.add(-47 * 3600, :second)
      })

    # newer past trip (1 day ago)
    newer_past_trip =
      create_trip(%{
        departure_time: DateTime.utc_now() |> DateTime.add(-24 * 3600, :second),
        arrival_time: DateTime.utc_now() |> DateTime.add(-23 * 3600, :second)
      })

    create_booking(user, older_past_trip)
    create_booking(user, newer_past_trip)

    result = Bookings.get_user_past_bookings(user.id)

    # Compare using trip IDs from the results
    assert Enum.map(result, & &1.trip.id) ==
             [newer_past_trip.id, older_past_trip.id]
  end

  test "get_user_past_bookings/1 ignores bookings with status != confirmed" do
    user = create_user()

    past_trip =
      create_trip(%{
        departure_time: DateTime.utc_now() |> DateTime.add(-24 * 3600, :second),
        arrival_time: DateTime.utc_now() |> DateTime.add(-23 * 3600, :second)
      })

    # Should NOT be included
    create_booking(user, past_trip, "cancelled")

    assert Bookings.get_user_past_bookings(user.id) == []
  end

  test "get_user_past_bookings/1 handles multiple users independently" do
    user1 = create_user()
    user2 = create_user()

    user1_trip_older =
      create_trip(%{
        departure_time: DateTime.utc_now() |> DateTime.add(-72 * 3600, :second),
        arrival_time: DateTime.utc_now() |> DateTime.add(-71 * 3600, :second)
      })

    user1_trip_newer =
      create_trip(%{
        departure_time: DateTime.utc_now() |> DateTime.add(-24 * 3600, :second),
        arrival_time: DateTime.utc_now() |> DateTime.add(-23 * 3600, :second)
      })

    user2_trip =
      create_trip(%{
        departure_time: DateTime.utc_now() |> DateTime.add(-24 * 3600, :second),
        arrival_time: DateTime.utc_now() |> DateTime.add(-23 * 3600, :second)
      })

    create_booking(user1, user1_trip_older)
    create_booking(user1, user1_trip_newer)
    create_booking(user2, user2_trip)

    result1 = Bookings.get_user_past_bookings(user1.id)
    result2 = Bookings.get_user_past_bookings(user2.id)

    # Compare based on trip IDs returned from DB
    assert Enum.map(result1, & &1.trip.id) ==
             [user1_trip_newer.id, user1_trip_older.id]

    assert Enum.map(result2, & &1.trip.id) == [user2_trip.id]
  end
end
