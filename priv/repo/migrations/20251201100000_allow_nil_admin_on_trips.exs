defmodule Earthscanner.Repo.Migrations.AllowNilAdminOnTrips do
  use Ecto.Migration

  def change do
    drop constraint(:trips, :trips_admin_id_fkey)

    alter table(:trips) do
      modify :admin_id, references(:users, on_delete: :nilify_all), null: true
    end
  end
end
