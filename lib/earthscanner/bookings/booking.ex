defmodule Earthscanner.Bookings.Booking do
  use Ecto.Schema
  import Ecto.Changeset

  @valid_statuses ~w(confirmed cancelled)

  schema "bookings" do
    field :purchased_at, :utc_datetime
    field :status, :string, default: "confirmed"

    belongs_to :user, Earthscanner.Accounts.User
    belongs_to :trip, Earthscanner.Trips.Trip

    timestamps()
  end

  @doc false
  def changeset(booking, attrs) do
    booking
    |> cast(attrs, [:user_id, :trip_id, :purchased_at, :status])
    |> validate_required([:user_id, :trip_id, :purchased_at, :status])
    |> validate_inclusion(:status, @valid_statuses)
    |> unique_constraint([:user_id, :trip_id],
      name: :bookings_user_trip_unique,
      message: "You have already purchased a ticket for this trip"
    )
    |> foreign_key_constraint(:user_id)
    |> foreign_key_constraint(:trip_id)
  end
end
