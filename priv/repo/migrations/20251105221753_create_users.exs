defmodule Earthscanner.Repo.Migrations.CreateUsers do
  use Ecto.Migration

  def change do
    create table(:users) do
      add :username, :string, null: false
      add :password_hash, :string, null: false
      add :name, :string
      add :last_name, :string
      add :email, :string, null: false
      add :birthdate, :date
      add :nationality, :string
      add :address, :string
      add :phone, :string, null: false
      add :role, :string, null: false, default: "regular"

      timestamps()
    end

    create unique_index(:users, [:username])
    create unique_index(:users, [:email])
  end
end
