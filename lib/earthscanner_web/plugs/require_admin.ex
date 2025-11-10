defmodule EarthscannerWeb.Plugs.RequireAdmin do
  import Plug.Conn
  import Phoenix.Controller

  def init(opts), do: opts

  def call(conn, _opts) do
    current_user = conn.assigns[:current_user]

    cond do
      current_user && current_user.role == "admin" ->
        conn

      current_user ->
        conn
        |> put_flash(:error, "Access denied. Admins only.")
        |> redirect(to: "/")
        |> halt()

      true ->
        conn
        |> put_flash(:error, "You must log in as admin to access this page.")
        |> redirect(to: "/login")
        |> halt()
    end
  end
end
