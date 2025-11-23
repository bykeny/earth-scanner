defmodule Earthscanner.Bookings do
  @moduledoc """
  The Bookings context.
  """

  import Ecto.Query, warn: false
  alias Earthscanner.Repo

  alias Earthscanner.Bookings.Booking
  alias Earthscanner.Trips.Trip
  alias Earthscanner.Accounts.User

  @doc """
  Returns the list of bookings for a user.

  ## Examples

      iex> list_user_bookings(123)
      [%Booking{}, ...]

  """
  def list_user_bookings(user_id) do
    Booking
    |> where([b], b.user_id == ^user_id)
    |> preload([:trip])
    |> order_by([b], desc: b.purchased_at)
    |> Repo.all()
  end

  @doc """
  Gets a single booking.

  Raises `Ecto.NoResultsError` if the Booking does not exist.

  ## Examples

      iex> get_booking!(123)
      %Booking{}

      iex> get_booking!(456)
      ** (Ecto.NoResultsError)

  """
  def get_booking!(id), do: Repo.get!(Booking, id) |> Repo.preload([:user, :trip])

  @doc """
  Gets a booking by user and trip.

  ## Examples

      iex> get_booking_by_user_and_trip(123, 456)
      %Booking{}

      iex> get_booking_by_user_and_trip(123, 456)
      nil

  """
  def get_booking_by_user_and_trip(user_id, trip_id) do
    Booking
    |> where([b], b.user_id == ^user_id and b.trip_id == ^trip_id)
    |> preload([:trip])
    |> Repo.one()
  end

  @doc """
  Checks if a user has already purchased a ticket for a trip.

  ## Examples

      iex> has_purchased_ticket?(123, 456)
      true

      iex> has_purchased_ticket?(123, 456)
      false

  """
  def has_purchased_ticket?(user_id, trip_id) do
    Booking
    |> where([b], b.user_id == ^user_id and b.trip_id == ^trip_id and b.status == "confirmed")
    |> Repo.exists?()
  end

  @doc """
  Creates a booking with the given attributes.

  Preloads the associated `:user` and `:trip` on success.
  """
  def create_booking(attrs \\ %{}) do
    %Booking{}
    |> Booking.changeset(attrs)
    |> Repo.insert()
    |> case do
      {:ok, booking} -> {:ok, Repo.preload(booking, [:user, :trip])}
      error -> error
    end
  end

  @doc """
  Purchase a ticket for a trip.

  This function handles the complete ticket purchasing process:
  - Checks if the trip has available tickets
  - Checks if the user hasn't already purchased a ticket for this trip
  - Decrements the available ticket count
  - Creates a booking record

  All operations are performed within a database transaction to ensure atomicity.

  ## Examples

      iex> purchase_ticket(%User{id: 123}, %Trip{id: 456})
      {:ok, %Booking{}}

      iex> purchase_ticket(%User{id: 123}, %Trip{id: 456})
      {:error, :sold_out}

      iex> purchase_ticket(%User{id: 123}, %Trip{id: 456})
      {:error, :duplicate_booking}

  """
  def purchase_ticket(%User{} = user, %Trip{} = trip) do
    Repo.transaction(fn ->
      # Check if trip has available tickets
      current_trip = Repo.get!(Trip, trip.id, lock: "FOR UPDATE")

      cond do
        current_trip.available_tickets <= 0 ->
          Repo.rollback(:sold_out)

        has_purchased_ticket?(user.id, trip.id) ->
          Repo.rollback(:duplicate_booking)

        true ->
          # Decrement available tickets
          case Repo.update_all(
                 from(t in Trip, where: t.id == ^trip.id),
                 inc: [available_tickets: -1]
               ) do
            {1, _} ->
              # Create booking record
              booking_attrs = %{
                user_id: user.id,
                trip_id: trip.id,
                purchased_at: DateTime.utc_now() |> DateTime.truncate(:second),
                status: "confirmed"
              }

              case %Booking{}
                   |> Booking.changeset(booking_attrs)
                   |> Repo.insert() do
                {:ok, booking} ->
                  booking |> Repo.preload([:user, :trip])

                {:error, changeset} ->
                  Repo.rollback(changeset)
              end

            _ ->
              Repo.rollback(:update_failed)
          end
      end
    end)
  end

  @doc """
  Returns a changeset for tracking booking changes.

  ## Examples

      iex> change_booking(booking)
      %Ecto.Changeset{data: %Booking{}}

  """
  def change_booking(%Booking{} = booking, attrs \\ %{}) do
    Booking.changeset(booking, attrs)
  end

  @doc """
  Gets the count of bookings for a trip.

  ## Examples

      iex> get_booking_count_for_trip(123)
      5

  """
  def get_booking_count_for_trip(trip_id) do
    Booking
    |> where([b], b.trip_id == ^trip_id and b.status == "confirmed")
    |> Repo.aggregate(:count, :id)
  end

  @doc """
  Lists future purchased trips for a user (trips that haven't departed yet).

  ## Examples

      iex> list_future_purchased_trips(123)
      [%Booking{}, ...]

  """
  def list_future_purchased_trips(user_id) do
    now = DateTime.utc_now()

    Booking
    |> join(:inner, [b], t in Trip, on: b.trip_id == t.id)
    |> where([b, t], b.user_id == ^user_id)
    |> where([b, t], t.departure_time > ^now)
    |> where([b], b.status == "confirmed")
    |> preload([:trip])
    |> order_by([b, t], asc: t.departure_time)
    |> Repo.all()
  end

  @doc """
  Lists upcoming purchased trips for a user (departure date is today or in the future).

  Accepts either a user struct or a user_id.
  Preloads the associated trip and sorts by departure_time (soonest first).
  """
  def get_user_future_bookings(%Earthscanner.Accounts.User{id: user_id}) do
    get_user_future_bookings(user_id)
  end

  def get_user_future_bookings(user_id) when is_integer(user_id) do
    today = Date.utc_today()

    Booking
    |> join(:inner, [b], t in Trip, on: t.id == b.trip_id)
    |> where(
      [b, t],
      b.user_id == ^user_id and
        b.status == "confirmed" and
        fragment("DATE(?)", t.departure_time) >= ^today
    )
    |> preload([_b, t], trip: t)
    |> order_by([_b, t], asc: t.departure_time)
    |> Repo.all()
  end

  @doc """
  Lists past purchased trips for a user (trips that have already departed).

  ## Examples

      iex> list_past_purchased_trips(123)
      [%Booking{}, ...]

  """
  def list_past_purchased_trips(user_id) do
    now = DateTime.utc_now()

    Booking
    |> join(:inner, [b], t in Trip, on: b.trip_id == t.id)
    |> where([b, t], b.user_id == ^user_id)
    |> where([b, t], t.departure_time <= ^now)
    |> where([b], b.status == "confirmed")
    |> preload([:trip])
    |> order_by([b, t], desc: t.departure_time)
    |> Repo.all()
  end

  @doc """
  Returns a list of trip IDs that a user has purchased (confirmed bookings).

  ## Examples

      iex> get_purchased_trip_ids(123)
      [1, 2, 3]

      iex> get_purchased_trip_ids(999)
      []

  """
  def get_purchased_trip_ids(user_id) do
    Booking
    |> where([b], b.user_id == ^user_id and b.status == "confirmed")
    |> select([b], b.trip_id)
    |> Repo.all()
  end

  @doc """
  Returns all confirmed bookings for the given user
  where the trip's departure date is in the past (departure_date < today).

  Accepts either a user struct or a user_id.
  Preloads the associated trip and sorts by departure_time (most recent first).
  """
  def get_user_past_bookings(%Earthscanner.Accounts.User{id: user_id}) do
    get_user_past_bookings(user_id)
  end

  def get_user_past_bookings(user_id) when is_integer(user_id) do
    today = Date.utc_today()

    Booking
    |> join(:inner, [b], t in Trip, on: t.id == b.trip_id)
    |> where(
      [b, t],
      b.user_id == ^user_id and
        b.status == "confirmed" and
        fragment("DATE(?)", t.departure_time) < ^today
    )
    |> preload([_b, t], trip: t)
    |> order_by([_b, t], desc: t.departure_time)
    |> Repo.all()
  end
end
