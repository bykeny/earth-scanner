defmodule Earthscanner.Trips.Trip do
  use Ecto.Schema
  import Ecto.Changeset

  @transportation_means ~w(plane bus train)
  @trip_statuses ~w(scheduled cancelled)

  schema "trips" do
    field :picture, :string
    field :transportation_mean, :string
    field :source_city, :string
    field :destination_city, :string
    field :departure_time, :utc_datetime
    field :arrival_time, :utc_datetime
    field :duration_minutes, :integer
    field :price, :decimal
    field :co2_pollution, :decimal
    field :available_tickets, :integer
    field :average_rating, :decimal
    field :review_count, :integer, default: 0
    field :status, :string, default: "scheduled"
    field :departure_location, :string
    field :code, :string
    field :notified_user_count, :integer, virtual: true

    belongs_to :admin, Earthscanner.Accounts.User, foreign_key: :admin_id
    has_many :bookings, Earthscanner.Bookings.Booking
    has_many :reviews, Earthscanner.Trips.Review

    timestamps()
  end

  @doc false
  def changeset(trip, attrs) do
    trip
    |> cast(attrs, [
      :picture,
      :transportation_mean,
      :source_city,
      :destination_city,
      :departure_time,
      :arrival_time,
      :price,
      :co2_pollution,
      :available_tickets,
      :status,
      :departure_location,
      :code,
      :admin_id
    ])
    |> validate_required([
      :transportation_mean,
      :source_city,
      :destination_city,
      :departure_time,
      :arrival_time,
      :price,
      :co2_pollution,
      :available_tickets,
      :status,
      :admin_id
    ])
    |> validate_inclusion(:transportation_mean, @transportation_means,
      message: "must be one of: plane, bus, train"
    )
    |> validate_inclusion(:status, @trip_statuses, message: "must be scheduled or cancelled")
    |> validate_number(:price, greater_than: 0, message: "must be greater than 0")
    |> validate_number(:co2_pollution,
      greater_than_or_equal_to: 0,
      message: "must be greater than or equal to 0"
    )
    |> validate_number(:available_tickets,
      greater_than_or_equal_to: 0,
      message: "must be greater than or equal to 0"
    )
    |> validate_creation_tickets()
    |> validate_times()
    |> calculate_duration()
  end

  @doc false
  def update_changeset(trip, attrs) do
    trip
    |> cast(attrs, [
      :picture,
      :transportation_mean,
      :source_city,
      :destination_city,
      :departure_time,
      :arrival_time,
      :price,
      :co2_pollution,
      :available_tickets,
      :status,
      :departure_location,
      :code,
      :admin_id
    ])
    |> validate_required([
      :transportation_mean,
      :source_city,
      :destination_city,
      :departure_time,
      :arrival_time,
      :price,
      :co2_pollution,
      :available_tickets,
      :status,
      :admin_id
    ])
    |> validate_inclusion(:transportation_mean, @transportation_means,
      message: "must be one of: plane, bus, train"
    )
    |> validate_number(:price, greater_than: 0, message: "must be greater than 0")
    |> validate_number(:co2_pollution,
      greater_than_or_equal_to: 0,
      message: "must be greater than or equal to 0"
    )
    |> validate_number(:available_tickets,
      greater_than_or_equal_to: 0,
      message: "must be greater than or equal to 0"
    )
    |> validate_times()
    |> calculate_duration()
  end

  def cancel_changeset(%__MODULE__{} = trip) do
    change(trip, %{status: "cancelled", available_tickets: 0})
  end

  defp validate_creation_tickets(%{data: %{id: nil}} = changeset) do
    # For new trips, require at least 1 ticket
    validate_number(changeset, :available_tickets,
      greater_than: 0,
      message: "must be greater than 0"
    )
  end

  defp validate_creation_tickets(changeset), do: changeset

  defp validate_times(changeset) do
    departure = get_field(changeset, :departure_time)
    arrival = get_field(changeset, :arrival_time)

    cond do
      is_nil(departure) or is_nil(arrival) ->
        changeset

      DateTime.compare(departure, arrival) != :lt ->
        add_error(changeset, :arrival_time, "must be after departure time")

      true ->
        changeset
    end
  end

  defp calculate_duration(%{valid?: true} = changeset) do
    departure = get_field(changeset, :departure_time)
    arrival = get_field(changeset, :arrival_time)

    if departure && arrival do
      duration = DateTime.diff(arrival, departure, :minute)
      put_change(changeset, :duration_minutes, duration)
    else
      changeset
    end
  end

  defp calculate_duration(changeset), do: changeset

  @doc """
  Returns true if the trip is sold out (no available tickets).

  ## Examples

      iex> sold_out?(%Trip{available_tickets: 0})
      true

      iex> sold_out?(%Trip{available_tickets: 5})
      false

  """
  def sold_out?(%__MODULE__{available_tickets: tickets, status: status}) do
    status == "cancelled" or tickets == 0
  end
end
