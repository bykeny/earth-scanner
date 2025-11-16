defmodule EarthscannerWeb.TripControllerTest do
  use EarthscannerWeb.ConnCase, async: true

  import Earthscanner.AccountsFixtures
  import Earthscanner.TripsFixtures

  defp log_in_user(conn, user) do
    conn
    |> Plug.Test.init_test_session(%{})
    |> put_session(:user_id, user.id)
    |> put_session(:last_activity, System.system_time(:second))
  end

  describe "show/2" do
    setup do
      admin = user_fixture(%{role: "admin"})
      regular_user = user_fixture(%{role: "regular"})

      trip =
        trip_fixture(%{
          source_city: "New York",
          destination_city: "Boston",
          available_tickets: 10,
          admin_id: admin.id
        })

      # Create a trip with tickets first, then update it to be sold out
      {:ok, sold_out_trip} =
        trip_fixture(%{
          source_city: "Chicago",
          destination_city: "Detroit",
          available_tickets: 1,
          admin_id: admin.id
        })
        |> Earthscanner.Trips.update_trip(%{available_tickets: 0})

      %{
        admin: admin,
        regular_user: regular_user,
        trip: trip,
        sold_out_trip: sold_out_trip
      }
    end

    test "shows trip to anonymous user", %{conn: conn, trip: trip} do
      conn = get(conn, ~p"/trips/#{trip.id}")

      assert html_response(conn, 200)
      assert conn.resp_body =~ trip.source_city
      assert conn.resp_body =~ trip.destination_city
      assert conn.resp_body =~ "Login to Purchase"
      refute conn.resp_body =~ "Purchase Ticket"
      refute conn.resp_body =~ "Edit"
      refute conn.resp_body =~ "Delete"
    end

    test "shows trip to regular user with purchase option", %{
      conn: conn,
      regular_user: regular_user,
      trip: trip
    } do
      conn = conn |> log_in_user(regular_user) |> get(~p"/trips/#{trip.id}")

      assert html_response(conn, 200)
      assert conn.resp_body =~ trip.source_city
      assert conn.resp_body =~ trip.destination_city
      assert conn.resp_body =~ "Purchase Ticket"
      refute conn.resp_body =~ "Login to Purchase"
      refute conn.resp_body =~ "Edit"
      refute conn.resp_body =~ "Delete"
    end

    test "shows sold out message for trips with no tickets", %{
      conn: conn,
      regular_user: regular_user,
      sold_out_trip: trip
    } do
      conn = conn |> log_in_user(regular_user) |> get(~p"/trips/#{trip.id}")

      assert html_response(conn, 200)
      assert conn.resp_body =~ "Sold Out"
      refute conn.resp_body =~ "Purchase Ticket"
    end

    test "shows edit/delete buttons to trip owner admin", %{conn: conn, admin: admin, trip: trip} do
      conn = conn |> log_in_user(admin) |> get(~p"/trips/#{trip.id}")

      assert html_response(conn, 200)
      assert conn.resp_body =~ trip.source_city
      assert conn.resp_body =~ trip.destination_city
      assert conn.resp_body =~ "Edit"
      assert conn.resp_body =~ "Delete"
      refute conn.resp_body =~ "Purchase Ticket"
      assert conn.resp_body =~ "Admin accounts cannot purchase tickets"
    end

    test "does not show edit/delete buttons to non-owner admin", %{conn: conn, trip: trip} do
      other_admin =
        user_fixture(%{
          username: "other_admin",
          email: "other@example.com",
          role: "admin"
        })

      conn = conn |> log_in_user(other_admin) |> get(~p"/trips/#{trip.id}")

      assert html_response(conn, 200)
      assert conn.resp_body =~ trip.source_city
      assert conn.resp_body =~ trip.destination_city
      refute conn.resp_body =~ "Edit"
      refute conn.resp_body =~ "Delete"
      assert conn.resp_body =~ "Admin accounts cannot purchase tickets"
    end

    test "shows recommendations section to regular users", %{
      conn: conn,
      regular_user: regular_user,
      trip: trip
    } do
      conn = conn |> log_in_user(regular_user) |> get(~p"/trips/#{trip.id}")

      assert html_response(conn, 200)
      assert conn.resp_body =~ "Recommended for You"
      assert conn.resp_body =~ "Smart trip recommendations coming soon"
    end

    test "does not show recommendations section to admins", %{
      conn: conn,
      admin: admin,
      trip: trip
    } do
      conn = conn |> log_in_user(admin) |> get(~p"/trips/#{trip.id}")

      assert html_response(conn, 200)
      refute conn.resp_body =~ "Recommended for You"
    end

    test "does not show recommendations section to anonymous users", %{conn: conn, trip: trip} do
      conn = get(conn, ~p"/trips/#{trip.id}")

      assert html_response(conn, 200)
      refute conn.resp_body =~ "Recommended for You"
    end

    test "redirects with error for non-existent trip", %{conn: conn} do
      conn = get(conn, ~p"/trips/99999")

      assert redirected_to(conn) == ~p"/"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Trip not found"
    end

    test "displays all trip attributes correctly", %{conn: conn, trip: trip} do
      conn = get(conn, ~p"/trips/#{trip.id}")
      response = html_response(conn, 200)

      # Check that all major trip attributes are displayed
      assert response =~ trip.source_city
      assert response =~ trip.destination_city
      assert response =~ String.capitalize(trip.transportation_mean)
      assert response =~ to_string(trip.price)
      assert response =~ to_string(trip.co2_pollution)
      assert response =~ "#{trip.available_tickets} tickets available"
    end

    test "displays proper pollution level indicators", %{conn: conn} do
      admin = user_fixture(%{role: "admin"})

      # Low pollution trip
      low_pollution_trip =
        trip_fixture(%{
          co2_pollution: Decimal.new("30.0"),
          admin_id: admin.id
        })

      conn = get(conn, ~p"/trips/#{low_pollution_trip.id}")
      response = html_response(conn, 200)
      assert response =~ "Low Impact"

      # High pollution trip
      high_pollution_trip =
        trip_fixture(%{
          co2_pollution: Decimal.new("250.0"),
          admin_id: admin.id
        })

      conn = get(conn, ~p"/trips/#{high_pollution_trip.id}")
      response = html_response(conn, 200)
      assert response =~ "Very High Impact"
    end

    test "includes back navigation link", %{conn: conn, trip: trip} do
      conn = get(conn, ~p"/trips/#{trip.id}")
      response = html_response(conn, 200)

      assert response =~ "Back to Home"
      assert response =~ ~p"/"
    end
  end

  describe "show/2 with different user types" do
    setup do
      admin = user_fixture(%{role: "admin"})
      trip = trip_fixture(%{admin_id: admin.id})

      %{admin: admin, trip: trip}
    end

    test "assigns correct permissions for anonymous user", %{conn: conn, trip: trip} do
      conn = get(conn, ~p"/trips/#{trip.id}")

      # Check template variables are set correctly
      assert html_response(conn, 200)
      assert conn.resp_body =~ "Login to Purchase"
      refute conn.resp_body =~ "Purchase Ticket"
    end

    test "assigns correct permissions for regular user", %{conn: conn, trip: trip} do
      regular_user = user_fixture(%{role: "regular"})
      conn = conn |> log_in_user(regular_user) |> get(~p"/trips/#{trip.id}")

      assert html_response(conn, 200)
      assert conn.resp_body =~ "Purchase Ticket"
    end

    test "assigns correct permissions for trip owner", %{conn: conn, admin: admin, trip: trip} do
      conn = conn |> log_in_user(admin) |> get(~p"/trips/#{trip.id}")

      assert html_response(conn, 200)
      assert conn.resp_body =~ "Edit"
      assert conn.resp_body =~ "Delete"
    end

    test "assigns correct permissions for non-owner admin", %{conn: conn, trip: trip} do
      other_admin =
        user_fixture(%{
          username: "other_admin",
          email: "other@example.com",
          role: "admin"
        })

      conn = conn |> log_in_user(other_admin) |> get(~p"/trips/#{trip.id}")

      assert html_response(conn, 200)
      refute conn.resp_body =~ "Edit"
      refute conn.resp_body =~ "Delete"
    end
  end
end
