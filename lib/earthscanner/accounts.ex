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
end
