defmodule Earthscanner.Accounts do
  import Ecto.Query, warn: false
  alias Earthscanner.Repo
  alias Earthscanner.Accounts.User
  alias Earthscanner.Trips.Trip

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

  @doc """
  Deletes the given user after verifying their password.

  Cascades:
  - Bookings, reviews, search history delete via FK `on_delete: :delete_all`
  - Trips where the user is the admin are disassociated (admin_id set to nil)

  Returns `:ok` on success or `{:error, reason}`.
  """
  def delete_user(%User{} = user, password) when is_binary(password) do
    case Pbkdf2.verify_pass(password, user.password_hash) do
      true ->
        Repo.transaction(fn ->
          disassociate_admin_trips(user.id)

          case Repo.delete(user) do
            {:ok, _} -> :ok
            {:error, reason} -> Repo.rollback(reason)
          end
        end)

      _ ->
        {:error, :invalid_credentials}
    end
  end

  def delete_user(_, _), do: {:error, :invalid_credentials}

  defp disassociate_admin_trips(user_id) do
    from(t in Trip, where: t.admin_id == ^user_id)
    |> Repo.update_all(set: [admin_id: nil])
  end
end
