defmodule Earthscanner.Repo.Migrations.CreateNotifications do
  use Ecto.Migration

  def change do
    create table(:notifications) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :message, :text, null: false
      add :read, :boolean, default: false, null: false
      add :notification_type, :string, null: false
      add :related_entity_id, :integer

      timestamps()
    end

    create index(:notifications, [:user_id])
    create index(:notifications, [:user_id, :read])
  end
end
