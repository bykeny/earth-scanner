defmodule Earthscanner.Trips.Review do
  @moduledoc """
  Review schema for trip reviews and ratings.
  User Story: EXTRA-01 - Rate and Review Completed Trip
  """
  use Ecto.Schema
  import Ecto.Changeset

  schema "reviews" do
    field :rating, :integer
    field :review_text, :string

    belongs_to :user, Earthscanner.Accounts.User
    belongs_to :trip, Earthscanner.Trips.Trip

    timestamps()
  end

  @doc false
  def changeset(review, attrs) do
    review
    |> cast(attrs, [:rating, :review_text, :user_id, :trip_id])
    |> validate_required([:rating, :user_id, :trip_id])
    |> validate_number(:rating, greater_than_or_equal_to: 1, less_than_or_equal_to: 5)
    |> validate_review_text()
    |> unique_constraint([:user_id, :trip_id],
      name: :reviews_user_trip_unique,
      message: "You have already reviewed this trip"
    )
    |> foreign_key_constraint(:user_id)
    |> foreign_key_constraint(:trip_id)
  end

  defp validate_review_text(changeset) do
    case get_change(changeset, :review_text) do
      nil ->
        changeset

      "" ->
        changeset

      text when is_binary(text) ->
        changeset
        |> validate_length(:review_text, min: 20, max: 500)

      _ ->
        changeset
    end
  end
end
