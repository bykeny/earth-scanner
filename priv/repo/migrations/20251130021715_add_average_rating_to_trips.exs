defmodule Earthscanner.Repo.Migrations.AddAverageRatingToTrips do
  use Ecto.Migration

  def change do
    alter table(:trips) do
      add :average_rating, :decimal, precision: 3, scale: 2
      add :review_count, :integer, default: 0, null: false
    end

    create index(:trips, [:average_rating])
  end
end
