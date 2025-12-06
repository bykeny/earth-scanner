defmodule Earthscanner.Notifications.Notification do
  use Ecto.Schema
  import Ecto.Changeset

  @valid_types ~w(booking trip_update trip_cancelled system)

  schema "notifications" do
    field :message, :string
    field :read, :boolean, default: false
    field :notification_type, :string
    field :related_entity_id, :integer

    belongs_to :user, Earthscanner.Accounts.User

    timestamps()
  end

  @doc false
  def changeset(notification, attrs) do
    notification
    |> cast(attrs, [:user_id, :message, :read, :notification_type, :related_entity_id])
    |> validate_required([:user_id, :message, :notification_type])
    |> validate_inclusion(:notification_type, @valid_types)
    |> foreign_key_constraint(:user_id)
  end
end
