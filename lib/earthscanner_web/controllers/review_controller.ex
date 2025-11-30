defmodule EarthscannerWeb.ReviewController do
  @moduledoc """
  Controller for handling trip reviews.
  User Story: EXTRA-01 - Rate and Review Completed Trip
  """
  use EarthscannerWeb, :controller

  alias Earthscanner.Trips
  alias Earthscanner.Trips.Review

  @doc """
  Shows the review form for a trip.
  EXTRA-01: Only allows review if user has purchased trip and it's in the past.
  """
  def new(conn, %{"trip_id" => trip_id}) do
    current_user = conn.assigns[:current_user]

    # This should be handled by the pipeline, but adding defensive check
    unless current_user do
      conn
      |> put_flash(:error, "You must be logged in to access this page.")
      |> redirect(to: ~p"/login")
      |> halt()
    else
      case Trips.get_trip(trip_id) do
        nil ->
          conn
          |> put_flash(:error, "Trip not found")
          |> redirect(to: ~p"/")

        trip ->
          # Check if user can review this trip
          case Trips.can_review_trip?(current_user, trip) do
            {:ok, _} ->
              # Check if review already exists
              existing_review = Trips.get_review(current_user.id, trip.id)

              changeset =
                if existing_review do
                  Trips.change_review(existing_review)
                else
                  Trips.change_review(%Review{user_id: current_user.id, trip_id: trip.id})
                end

              render(conn, :new,
                trip: trip,
                changeset: changeset,
                existing_review: existing_review
              )

            {:error, reason} ->
              conn
              |> put_flash(:error, reason)
              |> redirect(to: ~p"/trips/#{trip_id}")
          end
      end
    end
  end

  @doc """
  Creates or updates a review for a trip.
  EXTRA-01: Validates review and updates trip's average rating.
  """
  def create(conn, %{"trip_id" => trip_id, "review" => review_params}) do
    current_user = conn.assigns.current_user

    case Trips.get_trip(trip_id) do
      nil ->
        conn
        |> put_flash(:error, "Trip not found")
        |> redirect(to: ~p"/")

      trip ->
        case Trips.create_review(current_user, trip, review_params) do
          {:ok, _review} ->
            conn
            |> put_flash(:info, "Review submitted successfully!")
            |> redirect(to: ~p"/trips/#{trip_id}")

          {:error, %Ecto.Changeset{} = changeset} ->
            existing_review = Trips.get_review(current_user.id, trip.id)

            render(conn, :new,
              trip: trip,
              changeset: changeset,
              existing_review: existing_review
            )

          {:error, reason} when is_binary(reason) ->
            conn
            |> put_flash(:error, reason)
            |> redirect(to: ~p"/trips/#{trip_id}")
        end
    end
  end

  @doc """
  Shows the edit form for an existing review.
  EXTRA-01: Only allows editing own reviews.
  """
  def edit(conn, %{"id" => review_id}) do
    current_user = conn.assigns[:current_user]

    # This should be handled by the pipeline, but adding defensive check
    unless current_user do
      conn
      |> put_flash(:error, "You must be logged in to access this page.")
      |> redirect(to: ~p"/login")
      |> halt()
    else
      case Trips.get_review!(review_id) do
        %Review{user_id: user_id} = review when user_id == current_user.id ->
          changeset = Trips.change_review(review)
          trip = review.trip

          render(conn, :edit,
            review: review,
            trip: trip,
            changeset: changeset
          )

        _ ->
          conn
          |> put_flash(:error, "You can only edit your own reviews")
          |> redirect(to: ~p"/past-trips")
      end
    end
  rescue
    Ecto.NoResultsError ->
      conn
      |> put_flash(:error, "Review not found")
      |> redirect(to: ~p"/past-trips")
  end

  @doc """
  Updates an existing review.
  EXTRA-01: Recalculates trip average rating after update.
  """
  def update(conn, %{"id" => review_id, "review" => review_params}) do
    current_user = conn.assigns.current_user

    case Trips.get_review!(review_id) do
      %Review{user_id: user_id, trip_id: trip_id} = review when user_id == current_user.id ->
        trip = Trips.get_trip!(trip_id)

        case Trips.create_review(current_user, trip, review_params) do
          {:ok, _updated_review} ->
            conn
            |> put_flash(:info, "Review updated successfully!")
            |> redirect(to: ~p"/trips/#{trip_id}")

          {:error, %Ecto.Changeset{} = changeset} ->
            render(conn, :edit,
              review: review,
              trip: trip,
              changeset: changeset
            )
        end

      _ ->
        conn
        |> put_flash(:error, "You can only edit your own reviews")
        |> redirect(to: ~p"/past-trips")
    end
  rescue
    Ecto.NoResultsError ->
      conn
      |> put_flash(:error, "Review not found")
      |> redirect(to: ~p"/past-trips")
  end
end
