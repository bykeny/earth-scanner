defmodule Earthscanner.SearchHistory.Search do
  @moduledoc """
  Search history schema
  """
  use Ecto.Schema
  import Ecto.Changeset

  alias Earthscanner.Accounts.User

  schema "search_history" do
    field :source_city, :string
    field :destination_city, :string
    field :filters, :map, default: %{}
    field :search_date, :date
    field :transportation_mean, :string

    belongs_to :user, User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(search, attrs) do
    search
    |> cast(attrs, [
      :user_id,
      :source_city,
      :destination_city,
      :filters,
      :search_date,
      :transportation_mean
    ])
    |> validate_required([:user_id, :source_city, :destination_city])
    |> validate_length(:source_city, min: 1, max: 100)
    |> validate_length(:destination_city, min: 1, max: 100)
    |> validate_length(:transportation_mean, max: 50)
    |> foreign_key_constraint(:user_id)
    |> maybe_limit_user_searches()
  end

  # Ensure user only has 5 searches max, delete oldest when inserting 6th
  defp maybe_limit_user_searches(changeset) do
    case get_change(changeset, :user_id) do
      nil ->
        changeset

      _user_id ->
        # This will be handled in the context layer after insert
        changeset
    end
  end
end
