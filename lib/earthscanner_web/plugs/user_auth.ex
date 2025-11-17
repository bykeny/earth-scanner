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
    # If there's no current user but there's a last_activity from a previous session,
    # clear the session but don't redirect - let them access public pages
    if last_activity do
      conn
      |> clear_session()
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
    IO.inspect(current_user, label: "ADMIN CHECK - Current User")
    IO.inspect(current_user && current_user.role, label: "ADMIN CHECK - Role")

    if current_user && current_user.role == "admin" do
      conn
    else
      conn
      |> put_flash(:error, "You must be an administrator to access this page.")
      |> redirect(to: "/")
      |> halt()
    end
  end

  def require_owner(conn, resource_owner_id) do
    current_user = conn.assigns[:current_user]

    cond do
      is_nil(current_user) ->
        conn
        |> put_flash(:error, "You must be logged in to access this page.")
        |> redirect(to: "/login")
        |> halt()

      current_user.role == "admin" ->
        if resource_owner_id == current_user.id do
          conn
        else
          conn
          |> put_flash(:error, "You are not authorized to access this trip.")
          |> redirect(to: "/admin/trips")
          |> halt()
        end

      true ->
        if resource_owner_id == current_user.id do
          conn
        else
          conn
          |> put_flash(:error, "You are not authorized to access this booking.")
          |> redirect(to: "/")
          |> halt()
        end
    end
  end

  def require_regular_user(conn, _opts) do
    current_user = conn.assigns[:current_user]

    cond do
      is_nil(current_user) ->
        conn
        |> put_flash(:error, "You must be logged in to access this page.")
        |> redirect(to: "/login")
        |> halt()

      current_user.role == "admin" ->
        conn
        |> put_flash(
          :error,
          "Administrators cannot book trips. Please use the admin panel instead."
        )
        |> redirect(to: "/admin/trips")
        |> halt()

      true ->
        conn
    end
  end
end
