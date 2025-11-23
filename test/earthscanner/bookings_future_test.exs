defmodule Earthscanner.BookingsFutureTest do
  use Earthscanner.DataCase, async: true

  alias Earthscanner.{Bookings, Trips}
  alias Earthscanner.AccountsFixtures

  defp create_user, do: AccountsFixtures.user_fixture()

  defp create_trip(attrs \\ %{}) do
    admin = AccountsFixtures.user_fixture(%{role: "admin"})

    defaults = %{
      source_city: "A",
      destination_city: "B",
      transportation_mean: "train",
      departure_time: DateTime.utc_now() |> DateTime.add(3600, :second),
      arrival_time: DateTime.utc_now() |> DateTime.add(7200, :second),
      price: Decimal.new("20.00"),
      co2_pollution: Decimal.new("10.00"),
      available_tickets: 20,
      trip_dates: [Date.utc_today() |> Date.add(1)],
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

  test "get_user_future_bookings/1 returns empty when user has no upcoming trips" do
    user = create_user()
    assert Bookings.get_user_future_bookings(user.id) == []
  end

  test "get_user_future_bookings/1 returns only future trips sorted by soonest first" do
    user = create_user()

    trip_soon =
      create_trip(%{
        departure_time: DateTime.utc_now() |> DateTime.add(24 * 3600, :second),
        arrival_time: DateTime.utc_now() |> DateTime.add(26 * 3600, :second),
        trip_dates: [Date.utc_today() |> Date.add(1)]
      })

    trip_later =
      create_trip(%{
        departure_time: DateTime.utc_now() |> DateTime.add(72 * 3600, :second),
        arrival_time: DateTime.utc_now() |> DateTime.add(74 * 3600, :second),
        trip_dates: [Date.utc_today() |> Date.add(3)]
      })

    create_booking(user, trip_later)
    create_booking(user, trip_soon)

    result = Bookings.get_user_future_bookings(user.id)

    assert Enum.map(result, & &1.trip.id) == [trip_soon.id, trip_later.id]
  end

  test "get_user_future_bookings/1 ignores past or cancelled bookings" do
    user = create_user()

    future_trip = create_trip()
    cancelled_trip = create_trip(%{source_city: "Cancel City"})

    past_trip =
      create_trip(%{
        departure_time: DateTime.utc_now() |> DateTime.add(-24 * 3600, :second),
        arrival_time: DateTime.utc_now() |> DateTime.add(-23 * 3600, :second),
        trip_dates: [Date.utc_today() |> Date.add(-1)]
      })

    create_booking(user, future_trip)
    create_booking(user, past_trip)
    create_booking(user, cancelled_trip, "cancelled")

    result = Bookings.get_user_future_bookings(user.id)

    assert Enum.map(result, & &1.trip.id) == [future_trip.id]
  end

  test "get_user_future_bookings/1 handles multiple users independently" do
    user1 = create_user()
    user2 = create_user()

    user1_trip = create_trip(%{source_city: "Alpha"})
    user2_trip = create_trip(%{source_city: "Beta"})

    create_booking(user1, user1_trip)
    create_booking(user2, user2_trip)

    assert Enum.map(Bookings.get_user_future_bookings(user1.id), & &1.trip.source_city) == [
             "Alpha"
           ]

    assert Enum.map(Bookings.get_user_future_bookings(user2.id), & &1.trip.source_city) == [
             "Beta"
           ]
  end
end
