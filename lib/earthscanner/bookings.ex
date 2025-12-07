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
  Gets a single booking by id.
  Returns nil if not found.

  ## Examples

      iex> get_booking(123)
      %Booking{}

      iex> get_booking(456)
      nil

  """
  def get_booking(id) do
    case Repo.get(Booking, id) do
      nil -> nil
      booking -> Repo.preload(booking, [:user, :trip])
    end
  end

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
  Returns IDs of users with confirmed bookings for the given trip.

  Useful for fan-out operations like notifications without loading full booking structs.
  """
  def get_active_booking_user_ids(trip_id) do
    Booking
    |> where([b], b.trip_id == ^trip_id and b.status == "confirmed")
    |> select([b], b.user_id)
    |> Repo.all()
  end

  @doc """
  Cancels all confirmed bookings for a trip and stamps the cancellation time.
  Returns the number of updated rows.
  """
  def cancel_bookings_for_trip(trip_id) do
    cancelled_at = DateTime.utc_now() |> DateTime.truncate(:second)

    Booking
    |> where([b], b.trip_id == ^trip_id and b.status == "confirmed")
    |> Repo.update_all(
      set: [status: "cancelled", cancelled_at: cancelled_at, updated_at: cancelled_at]
    )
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
        current_trip.status == "cancelled" ->
          Repo.rollback(:cancelled)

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
  Returns a ticket for a future trip.

  This function:
  - Validates the trip is in the future
  - Validates the user owns the booking
  - Marks the booking as cancelled
  - Increments the available tickets for the trip
  - Performs all operations atomically

  ## Parameters
    - booking_id: The ID of the booking to return
    - user_id: The ID of the user returning the ticket (for authorization)

  ## Returns
    - {:ok, booking} if successful
    - {:error, reason} if validation fails or user not authorized

  ## Examples
      iex> return_ticket(123, 456)
      {:ok, %Booking{}}

      iex> return_ticket(123, 789)
      {:error, "Not authorized"}
  """
  def return_ticket(booking_id, user_id) do
    Repo.transaction(fn ->
      with {:ok, booking} <- get_and_validate_booking(booking_id, user_id),
           {:ok, _} <- validate_future_trip(booking),
           {:ok, _trip} <- increment_available_tickets(booking.trip_id),
           {:ok, cancelled_booking} <- cancel_booking(booking) do
        cancelled_booking
      else
        {:error, reason} -> Repo.rollback(reason)
      end
    end)
  end

  defp get_and_validate_booking(booking_id, user_id) do
    case get_booking(booking_id) do
      nil ->
        {:error, "Booking not found"}

      %Booking{user_id: ^user_id, status: "confirmed"} = booking ->
        {:ok, booking}

      %Booking{user_id: ^user_id, status: status} ->
        {:error, "Booking is already #{status}"}

      %Booking{} ->
        {:error, "Not authorized"}
    end
  end

  defp validate_future_trip(%Booking{trip: trip}) do
    today = Date.utc_today()
    departure_date = DateTime.to_date(trip.departure_time)

    if Date.compare(departure_date, today) == :gt do
      {:ok, trip}
    else
      {:error, "Cannot return ticket for past trips"}
    end
  end

  defp increment_available_tickets(trip_id) do
    case Repo.update_all(
           from(t in Trip, where: t.id == ^trip_id),
           inc: [available_tickets: 1]
         ) do
      {1, _} ->
        {:ok, Repo.get!(Trip, trip_id)}

      _ ->
        {:error, "Failed to update trip"}
    end
  end

  defp cancel_booking(booking) do
    booking
    |> Booking.cancel_changeset()
    |> Repo.update()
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
