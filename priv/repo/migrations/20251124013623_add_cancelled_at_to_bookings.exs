defmodule Earthscanner.Repo.Migrations.AddCancelledAtToBookings do
  use Ecto.Migration

  def change do
    alter table(:bookings) do
      add :cancelled_at, :utc_datetime
    end

    create index(:bookings, [:cancelled_at])
  end
end
