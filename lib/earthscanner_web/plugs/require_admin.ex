defmodule EarthscannerWeb.Plugs.RequireAdmin do
  import Plug.Conn
  import Phoenix.Controller
  alias EarthscannerWeb.Router.Helpers, as: Routes

  def init(opts), do: opts

  def call(conn, _opts) do
    current_user = conn.assigns[:current_user]

    cond do
      current_user && current_user.role == "admin" ->
        conn

      current_user ->
        conn
        |> put_flash(:error, "Access denied. Admins only.")
        |> redirect(to: Routes.page_path(conn, :home))
        |> halt()

      true ->
        conn
        |> put_flash(:error, "You must log in as admin to access this page.")
        |> redirect(to: Routes.session_path(conn, :new))
        |> halt()
    end
  end
end
