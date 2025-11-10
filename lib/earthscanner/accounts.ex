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

  @doc """
  Authenticates a user by username and password.
  Returns {:ok, user} if credentials are valid, {:error, :invalid_credentials} otherwise.
  """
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

  def owns_trip?(user, trip_id) do
    import Ecto.Query
    alias Earthscanner.Repo
    alias Earthscanner.Trips.Trip

    case Repo.get(Trip, trip_id) do
      %Trip{user_id: ^user.id} -> true
      _ -> false
    end
  end

  def owns_booking?(user, booking_id) do
    import Ecto.Query
    alias Earthscanner.Repo
    alias Earthscanner.Bookings.Booking

    case Repo.get(Booking, booking_id) do
      %Booking{user_id: ^user.id} -> true
      _ -> false
    end
  end
end
