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

  @doc """
  Generate a review fixture.
  User Story: EXTRA-01
  """
  def review_fixture(attrs \\ %{}) do
    user =
      if attrs[:user] do
        attrs[:user]
      else
        Earthscanner.AccountsFixtures.user_fixture(%{role: "regular"})
      end

    # Create a past trip for the review
    past_departure = DateTime.utc_now() |> DateTime.add(-7, :day) |> DateTime.truncate(:second)
    past_arrival = DateTime.add(past_departure, 2, :hour) |> DateTime.truncate(:second)

    trip =
      if attrs[:trip] do
        attrs[:trip]
      else
        trip_fixture(%{
          departure_time: past_departure,
          arrival_time: past_arrival,
          trip_dates: [Date.utc_today() |> Date.add(-7)]
        })
      end

    # Create a booking for the user
    unless attrs[:skip_booking] do
      Earthscanner.BookingsFixtures.booking_fixture(%{
        user_id: user.id,
        trip_id: trip.id
      })
    end

    review_attrs =
      Enum.into(attrs, %{
        rating: 5,
        review_text:
          "This was an excellent trip! Highly recommended for anyone looking for a comfortable journey.",
        user_id: user.id,
        trip_id: trip.id
      })

    {:ok, review} =
      %Earthscanner.Trips.Review{}
      |> Earthscanner.Trips.Review.changeset(review_attrs)
      |> Earthscanner.Repo.insert()

    # Update trip rating
    Earthscanner.Trips.update_trip_rating(trip.id)

    review |> Earthscanner.Repo.preload([:user, :trip])
  end
end
