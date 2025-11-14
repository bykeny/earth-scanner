defmodule Earthscanner.Repo.Migrations.CreateTrips do
  use Ecto.Migration

  def change do
    create table(:trips) do
      add :picture, :string
      add :transportation_mean, :string, null: false
      add :source_city, :string, null: false
      add :destination_city, :string, null: false
      add :departure_time, :utc_datetime, null: false
      add :arrival_time, :utc_datetime, null: false
      add :duration_minutes, :integer, null: false
      add :price, :decimal, precision: 10, scale: 2, null: false
      add :co2_pollution, :decimal, precision: 10, scale: 2, null: false
      add :trip_dates, {:array, :date}, null: false, default: []
      add :available_tickets, :integer, null: false
      add :admin_id, references(:users, on_delete: :nothing), null: false

      timestamps()
    end

    create index(:trips, [:admin_id])
    create index(:trips, [:departure_time])
    create index(:trips, [:source_city, :destination_city])
  end
end
