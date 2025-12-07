defmodule Earthscanner.Repo.Migrations.AddTripNotificationsFields do
  use Ecto.Migration

  def change do
    alter table(:trips) do
      add :status, :string, default: "scheduled", null: false
      add :departure_location, :string
      add :code, :string
    end

    create index(:trips, [:status])
    create unique_index(:trips, [:code])
  end
end
