defmodule Earthscanner.TripsFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `Earthscanner.Trips` context.
  """

  alias Earthscanner.Trips

  @doc """
  Generate a unique trip source and destination city.
  """
  def unique_trip_cities do
    %{
      source: "City#{System.unique_integer([:positive])}",
      destination: "City#{System.unique_integer([:positive])}"
    }
  end

  @doc """
  Generate a trip.
  """
  def trip_fixture(attrs \\ %{}) do
    admin = Earthscanner.AccountsFixtures.admin_fixture()
    cities = unique_trip_cities()

    departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)
    arrival = DateTime.add(departure, 2, :hour) |> DateTime.truncate(:second)

    attrs =
      Enum.into(attrs, %{
        transportation_mean: "plane",
        source_city: cities.source,
        destination_city: cities.destination,
        departure_time: departure,
        arrival_time: arrival,
        price: Decimal.new("99.99"),
        co2_pollution: Decimal.new("150.50"),
        trip_dates: [Date.utc_today() |> Date.add(1)],
        available_tickets: 50,
        admin_id: admin.id
      })

    {:ok, trip} = Trips.create_trip(attrs)
    trip
  end
end
