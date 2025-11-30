defmodule EarthscannerWeb.SettingsController do
  use EarthscannerWeb, :controller

  alias Earthscanner.Accounts
  import Phoenix.Component, only: [to_form: 2]

  plug :require_authenticated_user

  def show(conn, _params) do
    render(conn, :show, form: to_form(%{"password" => ""}, as: :account_delete))
  end

  def delete(conn, %{"account_delete" => %{"password" => password}}) do
    case Accounts.delete_user(conn.assigns.current_user, password) do
      {:ok, :ok} -> handle_success(conn)
      {:error, :invalid_credentials} -> handle_error(conn)
      {:error, _reason} -> handle_error(conn)
      :ok -> handle_success(conn)
    end
  end

  def delete(conn, _params), do: handle_error(conn)

  defp handle_success(conn) do
    conn
    |> configure_session(drop: true)
    |> put_flash(:info, "Your account and data have been deleted.")
    |> redirect(to: ~p"/")
  end

  defp handle_error(conn) do
    conn
    |> put_flash(:error, "Incorrect password. Account not deleted.")
    |> redirect(to: ~p"/settings")
  end

  defp require_authenticated_user(conn, _opts) do
    if conn.assigns[:current_user] do
      conn
    else
      conn
      |> put_flash(:error, "You must be logged in to manage your account.")
      |> redirect(to: ~p"/login")
      |> halt()
    end
  end
end
