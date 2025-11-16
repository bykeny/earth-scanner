defmodule EarthscannerWeb.ProfileController do
  use EarthscannerWeb, :controller

  def show(conn, _params) do
    # Require authentication for profile access
    if conn.assigns[:current_user] do
      render(conn, :show)
    else
      conn
      |> put_flash(:error, "You must be logged in to view your profile.")
      |> redirect(to: ~p"/login")
    end
  end
end
