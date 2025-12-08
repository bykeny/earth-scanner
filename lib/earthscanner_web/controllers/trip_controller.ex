defmodule EarthscannerWeb.TripController do
  use EarthscannerWeb, :controller
  alias Earthscanner.Trips
  alias Earthscanner.Bookings
  alias Earthscanner.Trips.Trip

  def search(conn, params) do
    # Placeholder for search functionality - coming in Sprint 3
    render(conn, :search, params: params)
  end

  def show(conn, %{"id" => id}) do
    case Trips.get_trip(id) do
      nil ->
        conn
        |> put_flash(:error, "Trip not found")
        |> redirect(to: ~p"/")

      trip ->
        current_user = conn.assigns[:current_user]
        sold_out? = Trip.sold_out?(trip)
        trip_cancelled? = trip.status == "cancelled"

        # Check if user has purchased this trip
        has_purchased? =
          if current_user && current_user.role == "regular" do
            Earthscanner.Bookings.has_purchased_ticket?(current_user.id, trip.id)
          else
            false
          end

        # Check if current user can edit/delete this trip
        can_edit? =
          if current_user && current_user.role == "admin" do
            trip.admin_id == current_user.id
          else
            false
          end

        # Check if user can purchase (not admin, not already purchased, not sold out)
        can_purchase? =
          current_user && current_user.role == "regular" && !has_purchased? && !sold_out? &&
            !trip_cancelled?

        # Get recommendations (FR-20) - only for regular users
        recommendations =
          if current_user && current_user.role == "regular" do
            Trips.get_recommended_trips(trip.id)
          else
            []
          end

        # EXTRA-01, EXTRA-02: Load reviews for the trip
        reviews = Trips.list_reviews_for_trip(trip.id)

        # Check if current user has reviewed this trip
        user_review =
          if current_user do
            Trips.get_review(current_user.id, trip.id)
          else
            nil
          end

        # Check if trip is in the past (for review eligibility)
        trip_is_past = Trips.trip_is_past?(trip)

        render(conn, :show,
          trip: trip,
          sold_out?: sold_out?,
          trip_cancelled?: trip_cancelled?,
          has_purchased?: has_purchased?,
          can_edit?: can_edit?,
          can_purchase?: can_purchase?,
          recommendations: recommendations,
          reviews: reviews,
          user_review: user_review,
          trip_is_past: trip_is_past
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
            {:ok, booking} ->
              # Create booking notification
              Earthscanner.Notifications.create_notification(%{
                user_id: current_user.id,
                message: build_booking_message(booking),
                notification_type: "booking",
                related_entity_id: trip.id
              })

              conn
              |> put_flash(
                :info,
                "Ticket purchased successfully! A confirmation has been sent to your notifications."
              )
              |> redirect(to: ~p"/trips/#{trip_id}")

            {:error, :sold_out} ->
              conn
              |> put_flash(:error, "Sorry, this trip is sold out.")
              |> redirect(to: ~p"/trips/#{trip_id}")

            {:error, :cancelled} ->
              conn
              |> put_flash(:error, "This trip has been cancelled.")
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

  defp build_booking_message(booking) do
    trip = booking.trip
    departure_date = Calendar.strftime(trip.departure_time, "%b %d, %Y at %I:%M %p")

    "Booking confirmed! #{trip.source_city} → #{trip.destination_city} on #{departure_date}. Price: €#{trip.price}"
  end
end
