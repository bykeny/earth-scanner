defmodule Earthscanner.Repo.Migrations.CreateSearchHistory do
  use Ecto.Migration

  def change do
    create table(:search_history) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :source_city, :string, null: false
      add :destination_city, :string, null: false
      add :filters, :map, default: %{}
      add :search_date, :date
      add :transportation_mean, :string

      timestamps(type: :utc_datetime)
    end

    create index(:search_history, [:user_id])
    create index(:search_history, [:user_id, :inserted_at])
  end
end
