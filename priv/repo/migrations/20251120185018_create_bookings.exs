defmodule Earthscanner.Repo.Migrations.CreateBookings do
  use Ecto.Migration

  def change do
    create table(:bookings) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :trip_id, references(:trips, on_delete: :delete_all), null: false
      add :purchased_at, :utc_datetime, null: false
      add :status, :string, default: "confirmed", null: false

      timestamps()
    end

    create index(:bookings, [:user_id])
    create index(:bookings, [:trip_id])
    create unique_index(:bookings, [:user_id, :trip_id], name: :bookings_user_trip_unique)
  end
end
