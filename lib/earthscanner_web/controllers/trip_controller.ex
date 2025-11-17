defmodule EarthscannerWeb.TripController do
  use EarthscannerWeb, :controller
  alias Earthscanner.Trips

  def search(conn, params) do
    # Placeholder for search functionality - coming in Sprint 3
    render(conn, :search, params: params)
  end

  def show(conn, %{"id" => id}) do
    case Trips.get_trip(id) do
      nil ->
        conn
        |> put_flash(:error, "Trip not found.")
        |> redirect(to: ~p"/")

      trip ->
        current_user = conn.assigns[:current_user]

        # Check if trip is sold out
        sold_out? = trip.available_tickets <= 0

        # Check user permissions for edit/delete buttons
        can_edit? =
          current_user && current_user.role == "admin" && trip.admin_id == current_user.id

        # Check if user can purchase (logged in, regular user, tickets available)
        can_purchase? = current_user && current_user.role == "regular" && !sold_out?

        # Get recommendations for regular users
        recommendations =
          if current_user && current_user.role == "regular" do
            Trips.get_recommended_trips(trip.id)
          else
            []
          end

        render(conn, :show,
          trip: trip,
          sold_out?: sold_out?,
          can_edit?: can_edit?,
          can_purchase?: can_purchase?,
          recommendations: recommendations
        )
    end
  end
end
