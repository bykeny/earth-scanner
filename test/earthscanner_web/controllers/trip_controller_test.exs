defmodule EarthscannerWeb.TripControllerTest do
  use EarthscannerWeb.ConnCase, async: true

  import Earthscanner.AccountsFixtures
  import Earthscanner.TripsFixtures
  import Ecto.Query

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
      assert conn.resp_body =~ "Similar Trips You Might Like"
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

  describe "show/2 recommendations (FR-20)" do
    setup do
      admin = user_fixture(%{role: "admin"})
      regular_user = user_fixture(%{role: "regular"})

      # Create base trip with future dates
      future_base = DateTime.add(DateTime.utc_now(), 7, :day)
      future_arrival_base = DateTime.add(future_base, 2, :hour)

      base_trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "Berlin",
          price: Decimal.new("100.0"),
          transportation_mean: "train",
          departure_time: future_base,
          arrival_time: future_arrival_base,
          admin_id: admin.id
        })

      # Create similar trip for recommendations with future dates
      future_similar = DateTime.add(DateTime.utc_now(), 8, :day)
      future_arrival_similar = DateTime.add(future_similar, 2, :hour)

      similar_trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "Berlin",
          price: Decimal.new("90.0"),
          transportation_mean: "train",
          departure_time: future_similar,
          arrival_time: future_arrival_similar,
          admin_id: admin.id
        })

      %{
        admin: admin,
        regular_user: regular_user,
        base_trip: base_trip,
        similar_trip: similar_trip
      }
    end

    test "shows recommendations to regular users", %{
      conn: conn,
      regular_user: regular_user,
      base_trip: base_trip
    } do
      conn = conn |> log_in_user(regular_user) |> get(~p"/trips/#{base_trip.id}")

      assert html_response(conn, 200)
      assert conn.resp_body =~ "Similar Trips You Might Like"
    end

    test "does not show recommendations to anonymous users", %{conn: conn, base_trip: base_trip} do
      conn = get(conn, ~p"/trips/#{base_trip.id}")

      assert html_response(conn, 200)
      refute conn.resp_body =~ "Similar Trips You Might Like"
    end

    test "does not show recommendations to admin users", %{
      conn: conn,
      admin: admin,
      base_trip: base_trip
    } do
      conn = conn |> log_in_user(admin) |> get(~p"/trips/#{base_trip.id}")

      assert html_response(conn, 200)
      refute conn.resp_body =~ "Similar Trips You Might Like"
    end

    test "displays similar trips in recommendations", %{
      conn: conn,
      regular_user: regular_user,
      base_trip: base_trip,
      similar_trip: similar_trip
    } do
      conn = conn |> log_in_user(regular_user) |> get(~p"/trips/#{base_trip.id}")

      assert html_response(conn, 200)
      assert conn.resp_body =~ "Similar Trips You Might Like"
      # Should contain similar trip details
      assert conn.resp_body =~ similar_trip.source_city
      assert conn.resp_body =~ similar_trip.destination_city
    end

    test "shows 'No similar trips found' when no recommendations exist", %{
      conn: conn,
      regular_user: regular_user
    } do
      # Create isolated trip with no similar trips
      admin = user_fixture(%{role: "admin"})
      future_isolated = DateTime.add(DateTime.utc_now(), 10, :day)
      future_arrival_isolated = DateTime.add(future_isolated, 12, :hour)

      isolated_trip =
        trip_fixture(%{
          source_city: "Tokyo",
          destination_city: "Sydney",
          price: Decimal.new("999.0"),
          transportation_mean: "plane",
          departure_time: future_isolated,
          arrival_time: future_arrival_isolated,
          admin_id: admin.id
        })

      conn = conn |> log_in_user(regular_user) |> get(~p"/trips/#{isolated_trip.id}")

      assert html_response(conn, 200)
      assert conn.resp_body =~ "Similar Trips You Might Like"
      assert conn.resp_body =~ "No similar trips found"
    end

    test "recommendations are clickable and link to trip details", %{
      conn: conn,
      regular_user: regular_user,
      base_trip: base_trip,
      similar_trip: similar_trip
    } do
      conn = conn |> log_in_user(regular_user) |> get(~p"/trips/#{base_trip.id}")

      assert html_response(conn, 200)
      # Should contain link to similar trip
      assert conn.resp_body =~ "href=\"/trips/#{similar_trip.id}\""
    end
  end

  describe "purchase with notifications" do
    setup [:create_admin, :create_user, :create_trip]

    test "creates notification on successful booking", %{conn: conn, user: user, trip: trip} do
      conn =
        conn
        |> log_in_user(user)
        |> post(~p"/trips/#{trip.id}/purchase")

      # Check notification was created
      notifications = Earthscanner.Notifications.list_user_notifications(user.id)
      assert length(notifications) == 1

      notification = List.first(notifications)
      assert notification.notification_type == "booking"
      assert notification.user_id == user.id
      assert notification.related_entity_id == trip.id
      assert String.contains?(notification.message, "Booking confirmed!")
      assert String.contains?(notification.message, trip.source_city)
      assert String.contains?(notification.message, trip.destination_city)
      assert String.contains?(notification.message, "€")
    end

    test "notification message includes trip details", %{conn: conn, user: user, trip: trip} do
      # FIXED: Removed unused conn assignment
      conn
      |> log_in_user(user)
      |> post(~p"/trips/#{trip.id}/purchase")

      notifications = Earthscanner.Notifications.list_user_notifications(user.id)
      notification = List.first(notifications)

      # Verify all required details are in message
      assert String.contains?(notification.message, trip.source_city)
      assert String.contains?(notification.message, trip.destination_city)
      # Contains year
      assert notification.message =~ ~r/\d{4}/
      # Contains price with euro symbol
      assert notification.message =~ ~r/€\d+/
    end

    test "no notification created on booking failure", %{conn: conn, user: user, trip: trip} do
      # FIXED: Use pin operator ^ to interpolate trip.id variable
      Earthscanner.Repo.update_all(
        from(t in Earthscanner.Trips.Trip, where: t.id == ^trip.id),
        set: [available_tickets: 0]
      )

      conn
      |> log_in_user(user)
      |> post(~p"/trips/#{trip.id}/purchase")

      # Verify no notification was created
      notifications = Earthscanner.Notifications.list_user_notifications(user.id)
      assert length(notifications) == 0
    end

    test "flash message includes notification confirmation", %{conn: conn, user: user, trip: trip} do
      conn =
        conn
        |> log_in_user(user)
        |> post(~p"/trips/#{trip.id}/purchase")

      assert get_flash(conn, :info) =~ "Ticket purchased successfully!"
      assert get_flash(conn, :info) =~ "confirmation has been sent to your notifications"
    end

    test "multiple bookings create multiple notifications", %{
      conn: conn,
      user: user,
      admin: admin
    } do
      # Create two trips
      {:ok, trip1} =
        Earthscanner.Trips.create_trip(%{
          admin_id: admin.id,
          source_city: "Tallinn",
          destination_city: "Helsinki",
          transportation_mean: "plane",
          departure_time: ~U[2025-12-15 10:00:00Z],
          arrival_time: ~U[2025-12-15 11:30:00Z],
          price: 100,
          co2_pollution: 50,
          available_tickets: 10
        })

      {:ok, trip2} =
        Earthscanner.Trips.create_trip(%{
          admin_id: admin.id,
          source_city: "Tallinn",
          destination_city: "Riga",
          transportation_mean: "bus",
          departure_time: ~U[2025-12-20 14:00:00Z],
          arrival_time: ~U[2025-12-20 18:00:00Z],
          price: 50,
          co2_pollution: 30,
          available_tickets: 20
        })

      conn = log_in_user(conn, user)

      post(conn, ~p"/trips/#{trip1.id}/purchase")
      post(conn, ~p"/trips/#{trip2.id}/purchase")

      notifications = Earthscanner.Notifications.list_user_notifications(user.id)
      assert length(notifications) == 2

      messages = Enum.map(notifications, & &1.message)
      assert Enum.any?(messages, &String.contains?(&1, "Helsinki"))
      assert Enum.any?(messages, &String.contains?(&1, "Riga"))
    end
  end

  defp create_admin(_) do
    admin =
      Earthscanner.AccountsFixtures.admin_fixture(%{
        username: "testadmin",
        email: "testadmin@example.com"
      })

    %{admin: admin}
  end

  defp create_user(_) do
    user =
      Earthscanner.AccountsFixtures.user_fixture(%{
        username: "testuser",
        email: "testuser@example.com"
      })

    %{user: user}
  end

  defp create_trip(%{admin: admin}) do
    {:ok, trip} =
      Earthscanner.Trips.create_trip(%{
        admin_id: admin.id,
        source_city: "Tallinn",
        destination_city: "Helsinki",
        transportation_mean: "plane",
        departure_time: ~U[2025-12-15 10:00:00Z],
        arrival_time: ~U[2025-12-15 11:30:00Z],
        price: 100,
        co2_pollution: 50,
        available_tickets: 10
      })

    %{trip: trip}
  end
end
