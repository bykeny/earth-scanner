# FR-17: Purchase a Ticket - Integration Tests
defmodule EarthscannerWeb.TripControllerPurchaseTest do
  use EarthscannerWeb.ConnCase

  import Earthscanner.AccountsFixtures
  import Earthscanner.TripsFixtures
  import Earthscanner.BookingsFixtures

  alias Earthscanner.Trips
  alias Earthscanner.Bookings

  setup do
    admin = admin_fixture()
    regular_user = user_fixture()
    trip = trip_fixture(%{admin_id: admin.id, available_tickets: 5})

    %{admin: admin, regular_user: regular_user, trip: trip}
  end

  defp log_in_user(conn, user) do
    conn
    |> Plug.Test.init_test_session(%{})
    |> put_session(:user_id, user.id)
    |> put_session(:last_activity, System.system_time(:second))
  end

  describe "GET /trips/:id - Purchase Button Display" do
    test "shows purchase button for logged in regular user with available trip", %{
      conn: conn,
      regular_user: regular_user,
      trip: trip
    } do
      conn = log_in_user(conn, regular_user)
      conn = get(conn, ~p"/trips/#{trip.id}")

      assert html_response(conn, 200) =~ "Purchase Ticket"
      assert html_response(conn, 200) =~ ~s(href="/trips/#{trip.id}/purchase")
    end

    test "shows 'Sold Out' when no tickets available", %{
      conn: conn,
      regular_user: regular_user,
      trip: trip
    } do
      {:ok, _} = Trips.update_trip(trip, %{available_tickets: 0})

      conn = log_in_user(conn, regular_user)
      conn = get(conn, ~p"/trips/#{trip.id}")

      assert html_response(conn, 200) =~ "Sold Out"
      refute html_response(conn, 200) =~ "Purchase Ticket"
    end

    test "shows 'Ticket Purchased' when user already bought ticket", %{
      conn: conn,
      regular_user: regular_user,
      trip: trip
    } do
      booking_fixture(%{user_id: regular_user.id, trip_id: trip.id})

      conn = log_in_user(conn, regular_user)
      conn = get(conn, ~p"/trips/#{trip.id}")

      assert html_response(conn, 200) =~ "Ticket Purchased"
      assert html_response(conn, 200) =~ "You have already purchased"
      refute html_response(conn, 200) =~ ~s(href="/trips/#{trip.id}/purchase")
    end

    test "shows admin message for admin users", %{conn: conn, admin: admin, trip: trip} do
      conn = log_in_user(conn, admin)
      conn = get(conn, ~p"/trips/#{trip.id}")

      assert html_response(conn, 200) =~ "Admin accounts cannot purchase tickets"
      refute html_response(conn, 200) =~ "Purchase Ticket"
    end

    test "shows login message for anonymous users", %{conn: conn, trip: trip} do
      conn = get(conn, ~p"/trips/#{trip.id}")

      assert html_response(conn, 200) =~ "Login to Purchase"
      refute html_response(conn, 200) =~ ~s(href="/trips/#{trip.id}/purchase")
    end
  end

  describe "POST /trips/:id/purchase" do
    test "successfully purchases ticket for regular user", %{
      conn: conn,
      regular_user: regular_user,
      trip: trip
    } do
      conn = log_in_user(conn, regular_user)
      conn = post(conn, ~p"/trips/#{trip.id}/purchase")

      assert redirected_to(conn) == ~p"/trips/#{trip.id}"

      assert Phoenix.Flash.get(conn.assigns.flash, :info) ==
               "Ticket purchased successfully! A confirmation has been sent to your notifications."

      # Verify booking was created
      assert Bookings.has_purchased_ticket?(regular_user.id, trip.id)

      # Verify ticket count decreased
      updated_trip = Trips.get_trip!(trip.id)
      assert updated_trip.available_tickets == 4
    end

    test "fails when trip is sold out", %{conn: conn, regular_user: regular_user, trip: trip} do
      {:ok, _} = Trips.update_trip(trip, %{available_tickets: 0})

      conn = log_in_user(conn, regular_user)
      conn = post(conn, ~p"/trips/#{trip.id}/purchase")

      assert redirected_to(conn) == ~p"/trips/#{trip.id}"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) == "Sorry, this trip is sold out."

      # Verify no booking was created
      refute Bookings.has_purchased_ticket?(regular_user.id, trip.id)
    end

    test "fails when user already purchased ticket", %{
      conn: conn,
      regular_user: regular_user,
      trip: trip
    } do
      booking_fixture(%{user_id: regular_user.id, trip_id: trip.id})

      conn = log_in_user(conn, regular_user)
      conn = post(conn, ~p"/trips/#{trip.id}/purchase")

      assert redirected_to(conn) == ~p"/trips/#{trip.id}"

      assert Phoenix.Flash.get(conn.assigns.flash, :error) ==
               "You have already purchased a ticket for this trip."

      # Verify ticket count didn't change
      updated_trip = Trips.get_trip!(trip.id)
      assert updated_trip.available_tickets == 5
    end

    test "fails for non-existent trip", %{conn: conn, regular_user: regular_user} do
      conn = log_in_user(conn, regular_user)
      conn = post(conn, ~p"/trips/999/purchase")

      assert redirected_to(conn) == ~p"/"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) == "Trip not found."
    end

    test "redirects admin users to login", %{conn: conn, admin: admin, trip: trip} do
      conn = log_in_user(conn, admin)
      conn = post(conn, ~p"/trips/#{trip.id}/purchase")

      assert redirected_to(conn) == ~p"/login"

      assert Phoenix.Flash.get(conn.assigns.flash, :error) ==
               "You must be logged in as a regular user to purchase tickets."

      # Verify no booking was created
      refute Bookings.has_purchased_ticket?(admin.id, trip.id)
    end

    test "redirects unauthenticated users to login", %{conn: conn, trip: trip} do
      conn = post(conn, ~p"/trips/#{trip.id}/purchase")

      assert redirected_to(conn) == ~p"/login"

      assert Phoenix.Flash.get(conn.assigns.flash, :error) ==
               "You must be logged in as a regular user to purchase tickets."
    end

    test "purchase confirmation appears on trip show page", %{
      conn: conn,
      regular_user: regular_user,
      trip: trip
    } do
      conn = log_in_user(conn, regular_user)
      conn = post(conn, ~p"/trips/#{trip.id}/purchase")

      # Follow redirect to trip show page
      conn = get(conn, ~p"/trips/#{trip.id}")

      assert html_response(conn, 200) =~ "Ticket Purchased"
      assert html_response(conn, 200) =~ "You have already purchased"
    end

    test "available ticket count decreases after purchase", %{
      conn: conn,
      regular_user: regular_user,
      trip: trip
    } do
      conn = log_in_user(conn, regular_user)

      # Check initial ticket count
      initial_conn = get(conn, ~p"/trips/#{trip.id}")
      assert html_response(initial_conn, 200) =~ "5 tickets available"

      # Purchase ticket
      post(conn, ~p"/trips/#{trip.id}/purchase")

      # Check updated ticket count
      final_conn = get(conn, ~p"/trips/#{trip.id}")
      assert html_response(final_conn, 200) =~ "4 tickets available"
    end
  end

  describe "Purchase Button Authorization" do
    test "regular user sees purchase button only when eligible", %{
      conn: conn,
      regular_user: regular_user,
      trip: trip
    } do
      conn = log_in_user(conn, regular_user)

      # Should see purchase button when tickets available
      conn = get(conn, ~p"/trips/#{trip.id}")
      assert html_response(conn, 200) =~ "Purchase Ticket"

      # Purchase a ticket
      post(conn, ~p"/trips/#{trip.id}/purchase")

      # Should not see purchase button after purchasing
      conn = get(conn, ~p"/trips/#{trip.id}")
      assert html_response(conn, 200) =~ "Ticket Purchased"
      refute html_response(conn, 200) =~ ~s(href="/trips/#{trip.id}/purchase")
    end

    test "button disabled when trip becomes sold out", %{
      conn: conn,
      regular_user: regular_user,
      trip: trip
    } do
      # Create 4 more users to buy all remaining tickets
      users = for _ <- 1..4, do: user_fixture()

      conn = log_in_user(conn, regular_user)

      # Purchase tickets for other users first
      for user <- users do
        booking_fixture(%{user_id: user.id, trip_id: trip.id})
      end

      # Update trip to reflect sold out status
      {:ok, _} = Trips.update_trip(trip, %{available_tickets: 1})

      # Regular user should still see purchase button with 1 ticket
      conn = get(conn, ~p"/trips/#{trip.id}")
      assert html_response(conn, 200) =~ "Purchase Ticket"

      # Another user buys the last ticket
      last_user = user_fixture()
      booking_fixture(%{user_id: last_user.id, trip_id: trip.id})
      {:ok, _} = Trips.update_trip(trip, %{available_tickets: 0})

      # Now should show sold out
      conn = get(conn, ~p"/trips/#{trip.id}")
      assert html_response(conn, 200) =~ "Sold Out"
      refute html_response(conn, 200) =~ "Purchase Ticket"
    end
  end
end
