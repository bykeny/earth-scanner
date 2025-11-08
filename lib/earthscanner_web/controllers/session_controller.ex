defmodule EarthscannerWeb.SessionController do
  use EarthscannerWeb, :controller
  alias Earthscanner.Accounts

  # FR-02 form
  def new(conn, _params), do: render(conn, :new)

  # FR-02 submit
  def create(conn, %{"session" => %{"username" => u, "password" => p}}) do
    case Accounts.authenticate_user(u, p) do
      {:ok, user} ->
        conn
        |> put_flash(:info, "Welcome back, #{user.username}!")
        |> put_session(:user_id, user.id)
        |> redirect(to: ~p"/")

      {:error, :invalid_credentials} ->
        conn
        |> put_flash(:error, "Invalid username or password")
        |> render(:new)
    end
  end

  def create(conn, _),
    do: conn |> put_flash(:error, "Username and password are required") |> render(:new)

  # FR-03 logout
  def delete(conn, _params) do
    conn
    |> configure_session(drop: true)
    |> put_flash(:info, "You have been logged out.")
    |> redirect(to: ~p"/")
  end
end
