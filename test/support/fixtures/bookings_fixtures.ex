defmodule Earthscanner.BookingsFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `Earthscanner.Bookings` context.
  """

  alias Earthscanner.Bookings

  @doc """
  Generate a booking.
  """
  def booking_fixture(attrs \\ %{}) do
    user = Earthscanner.AccountsFixtures.user_fixture()
    trip = Earthscanner.TripsFixtures.trip_fixture()

    attrs =
      %{
        user_id: user.id,
        trip_id: trip.id,
        purchased_at: DateTime.utc_now() |> DateTime.truncate(:second),
        status: "confirmed"
      }
      |> Map.merge(attrs)

    {:ok, booking} =
      %Earthscanner.Bookings.Booking{}
      |> Earthscanner.Bookings.Booking.changeset(attrs)
      |> Earthscanner.Repo.insert()

    booking |> Earthscanner.Repo.preload([:user, :trip])
  end
end
