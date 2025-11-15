defmodule Earthscanner.Trips do
  @moduledoc """
  The Trips context for managing trips.
  """

  import Ecto.Query, warn: false
  alias Earthscanner.Repo
  alias Earthscanner.Trips.Trip

  @doc """
  Returns the list of trips.

  ## Examples

      iex> list_trips()
      [%Trip{}, ...]

  """
  def list_trips do
    Repo.all(Trip)
  end

  @doc """
  Returns the list of future trips.

  ## Examples

      iex> list_future_trips()
      [%Trip{}, ...]

  """
  def list_future_trips do
    now = DateTime.utc_now()

    Trip
    |> where([t], t.departure_time > ^now)
    |> order_by([t], asc: t.departure_time)
    |> Repo.all()
  end

  @doc """
  Returns the list of past trips.

  ## Examples

      iex> list_past_trips()
      [%Trip{}, ...]

  """
  def list_past_trips do
    now = DateTime.utc_now()

    Trip
    |> where([t], t.departure_time <= ^now)
    |> order_by([t], desc: t.departure_time)
    |> Repo.all()
  end

  @doc """
  Returns the list of future trips for a specific admin.

  ## Examples

      iex> list_future_trips_by_admin(1)
      [%Trip{}, ...]

  """
  def list_future_trips_by_admin(admin_id) do
    now = DateTime.utc_now()

    Trip
    |> where([t], t.departure_time >= ^now)
    |> where([t], t.admin_id == ^admin_id)
    |> order_by([t], asc: t.departure_time)
    |> Repo.all()
  end

  @doc """
  Returns the list of past trips for a specific admin.
  """
  def list_past_trips_by_admin(admin_id) do
    now = DateTime.utc_now()

    Trip
    |> where([t], t.departure_time <= ^now)
    |> where([t], t.admin_id == ^admin_id)
    |> order_by([t], desc: t.departure_time)
    |> Repo.all()
  end

  @doc """
  Gets a single trip.

  Raises `Ecto.NoResultsError` if the Trip does not exist.

  ## Examples

      iex> get_trip!(123)
      %Trip{}

      iex> get_trip!(456)
      ** (Ecto.NoResultsError)

  """
  def get_trip!(id), do: Repo.get!(Trip, id)

  @doc """
  Gets a single trip.

  Returns nil if the Trip does not exist.

  ## Examples

      iex> get_trip(123)
      %Trip{}

      iex> get_trip(456)
      nil

  """
  def get_trip(id), do: Repo.get(Trip, id)

  @doc """
  Creates a trip.

  ## Examples

      iex> create_trip(%{field: value})
      {:ok, %Trip{}}

      iex> create_trip(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_trip(attrs \\ %{}) do
    %Trip{}
    |> Trip.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a trip.

  ## Examples

      iex> update_trip(trip, %{field: new_value})
      {:ok, %Trip{}}

      iex> update_trip(trip, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_trip(%Trip{} = trip, attrs) do
    trip
    |> Trip.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a trip.

  ## Examples

      iex> delete_trip(trip)
      {:ok, %Trip{}}

      iex> delete_trip(trip)
      {:error, %Ecto.Changeset{}}

  """
  def delete_trip(%Trip{} = trip) do
    # For MVP: Prevent deletion if tickets have been sold
    # Check if available_tickets is less than some initial value
    # Since we don't have total_tickets, we'll assume initial available_tickets represents total capacity
    # and prevent deletion if any tickets have been sold (available_tickets < initial value)
    # For now, we'll allow deletion but this can be enhanced in future sprints

    Repo.delete(trip)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking trip changes.

  ## Examples

      iex> change_trip(trip)
      %Ecto.Changeset{data: %Trip{}}

  """
  def change_trip(%Trip{} = trip, attrs \\ %{}) do
    Trip.changeset(trip, attrs)
  end

  def search_trips(source, destination) do
    now = DateTime.utc_now()

    from(t in Trip,
      where: ilike(t.source_city, ^"%#{source}%"),
      where: ilike(t.destination_city, ^"%#{destination}%"),
      where: t.departure_time >= ^now,
      order_by: [asc: t.departure_time]
    )
    |> Repo.all()
  end
end
