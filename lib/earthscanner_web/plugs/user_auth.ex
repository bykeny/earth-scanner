defmodule EarthscannerWeb.Plugs.UserAuth do
  @behaviour Plug

  import Plug.Conn
  import Phoenix.Controller
  alias Earthscanner.Accounts

  def init(opts), do: opts

  def call(conn, _opts) do
    user_id = get_session(conn, :user_id)
    last_activity = get_session(conn, :last_activity)
    current_user = if user_id, do: Accounts.get_user(user_id), else: nil

    conn
    |> assign(:current_user, current_user)
    |> check_and_update_activity(current_user, last_activity)
  end

  defp check_and_update_activity(conn, nil, last_activity) do
    if last_activity do
      conn
      |> clear_session()
      |> put_flash(:error, "Your session has expired due to inactivity. Please log in again.")
      |> redirect(to: "/login")
      |> halt()
    else
      conn
    end
  end

  defp check_and_update_activity(conn, _current_user, _last_activity) do
    conn
    |> put_session(:last_activity, System.system_time(:second))
  end

  def require_authentication(conn, _opts) do
    if conn.assigns[:current_user] do
      conn
    else
      conn
      |> put_flash(:error, "You must be logged in to access this page.")
      |> redirect(to: "/login")
      |> halt()
    end
  end

  def require_admin(conn, _opts) do
    current_user = conn.assigns[:current_user]

    if current_user && current_user.role == "admin" do
      conn
    else
      conn
      |> put_flash(:error, "You must be an administrator to access this page.")
      |> redirect(to: "/")
      |> halt()
    end
  end
end
