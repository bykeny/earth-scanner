defmodule EarthscannerWeb.UpcomingTripsController do
  use EarthscannerWeb, :controller

  alias Earthscanner.Bookings

  def index(%{assigns: %{current_user: nil}} = conn, _params) do
    conn
    |> put_flash(:error, "You must be logged in to access this page.")
    |> redirect(to: ~p"/login")
  end

  def index(%{assigns: %{current_user: user}} = conn, _params) do
    upcoming_bookings = Bookings.get_user_future_bookings(user)

    render(conn, :index, upcoming_bookings: upcoming_bookings)
  end

  @doc """
  Processes the ticket return.
  DELETE /bookings/:id
  """
  def return_ticket(%{assigns: %{current_user: nil}} = conn, _params) do
    conn
    |> put_flash(:error, "You must be logged in to access this page.")
    |> redirect(to: ~p"/login")
  end

  def return_ticket(%{assigns: %{current_user: user}} = conn, %{"id" => booking_id}) do
    case Bookings.return_ticket(booking_id, user.id) do
      {:ok, _booking} ->
        conn
        |> put_flash(:info, "Ticket returned successfully")
        |> redirect(to: ~p"/upcoming-trips")

      {:error, "Not authorized"} ->
        conn
        |> put_flash(:error, "You are not authorized to return this ticket")
        |> redirect(to: ~p"/upcoming-trips")

      {:error, "Cannot return ticket for past trips"} ->
        conn
        |> put_flash(:error, "Cannot return ticket for past trips")
        |> redirect(to: ~p"/upcoming-trips")

      {:error, "Booking not found"} ->
        conn
        |> put_flash(:error, "Booking not found")
        |> redirect(to: ~p"/upcoming-trips")

      {:error, reason} when is_binary(reason) ->
        conn
        |> put_flash(:error, reason)
        |> redirect(to: ~p"/upcoming-trips")

      {:error, _changeset} ->
        conn
        |> put_flash(:error, "Failed to return ticket")
        |> redirect(to: ~p"/upcoming-trips")
    end
  end
end
