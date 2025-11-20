defmodule EarthscannerWeb.TripController do
  use EarthscannerWeb, :controller
  alias Earthscanner.Trips
  alias Earthscanner.Bookings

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

        # Check if user has already purchased this trip
        has_purchased? =
          current_user && Bookings.has_purchased_ticket?(current_user.id, trip.id)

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
          can_purchase?: can_purchase? && !has_purchased?,
          has_purchased?: has_purchased?,
          recommendations: recommendations
        )
    end
  end

  def purchase(conn, %{"id" => trip_id}) do
    current_user = conn.assigns[:current_user]

    # Ensure user is authenticated and is a regular user
    if current_user && current_user.role == "regular" do
      case Trips.get_trip(trip_id) do
        nil ->
          conn
          |> put_flash(:error, "Trip not found.")
          |> redirect(to: ~p"/")

        trip ->
          case Bookings.purchase_ticket(current_user, trip) do
            {:ok, _booking} ->
              conn
              |> put_flash(:info, "Ticket purchased successfully!")
              |> redirect(to: ~p"/trips/#{trip_id}")

            {:error, :sold_out} ->
              conn
              |> put_flash(:error, "Sorry, this trip is sold out.")
              |> redirect(to: ~p"/trips/#{trip_id}")

            {:error, :duplicate_booking} ->
              conn
              |> put_flash(:error, "You have already purchased a ticket for this trip.")
              |> redirect(to: ~p"/trips/#{trip_id}")

            {:error, _changeset} ->
              conn
              |> put_flash(:error, "There was an error purchasing your ticket. Please try again.")
              |> redirect(to: ~p"/trips/#{trip_id}")
          end
      end
    else
      conn
      |> put_flash(:error, "You must be logged in as a regular user to purchase tickets.")
      |> redirect(to: ~p"/login")
    end
  end
end
