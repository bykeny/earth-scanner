defmodule Earthscanner.Accounts do
  import Ecto.Query, warn: false
  alias Earthscanner.Repo
  alias Earthscanner.Accounts.User

  def create_user(attrs \\ %{}) do
    %User{}
    |> User.changeset(attrs)
    |> Repo.insert()
  end

  def get_user(id), do: Repo.get(User, id)
  def get_user!(id), do: Repo.get!(User, id)
  def get_user_by_username(username), do: Repo.get_by(User, username: username)
  def change_user(%User{} = user, attrs \\ %{}), do: User.changeset(user, attrs)

  def update_user(%User{} = user, attrs) do
    user
    |> User.update_changeset(attrs)
    |> Repo.update()
  end

  def authenticate_user(username, password) when is_binary(username) and is_binary(password) do
    user = get_user_by_username(username)

    cond do
      user && Pbkdf2.verify_pass(password, user.password_hash) ->
        {:ok, user}

      user ->
        Pbkdf2.no_user_verify()
        {:error, :invalid_credentials}

      true ->
        Pbkdf2.no_user_verify()
        {:error, :invalid_credentials}
    end
  end

  def owns_trip?(%User{id: user_id}, trip_id) do
    trip = Repo.get(Earthscanner.Trips.Trip, trip_id)
    trip && trip.admin_id == user_id
  end

  def owns_booking?(%User{id: user_id}, booking_id) do
    booking = Repo.get(Earthscanner.Bookings.Booking, booking_id)
    booking && booking.user_id == user_id
  end
end
