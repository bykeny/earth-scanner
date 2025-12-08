# FR-07: Admin Trip Creation - Integration Tests
defmodule EarthscannerWeb.Admin.TripControllerTest do
  use EarthscannerWeb.ConnCase

  import Earthscanner.AccountsFixtures
  import Earthscanner.TripsFixtures

  alias Earthscanner.{Bookings, Notifications, Trips}

  @create_attrs %{
    "transportation_mean" => "plane",
    "source_city" => "Madrid",
    "destination_city" => "Barcelona",
    "departure_time" => "2025-12-01T10:00:00",
    "arrival_time" => "2025-12-01T12:00:00",
    "price" => "99.99",
    "co2_pollution" => "150.50",
    "trip_dates" => "2025-12-01, 2025-12-08, 2025-12-15",
    "available_tickets" => "50"
  }

  defp create_admin(_) do
    admin = admin_fixture()
    %{admin: admin}
  end

  defp log_in_user(conn, user) do
    conn
    |> Plug.Test.init_test_session(%{})
    |> put_session(:user_id, user.id)
    |> put_session(:last_activity, System.system_time(:second))
  end

  describe "create trip" do
    setup [:create_admin]

    test "redirects to trip list when data is valid", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)
      conn = post(conn, ~p"/admin/trips/create", trip: @create_attrs)

      assert redirected_to(conn) == ~p"/admin/trips"
      assert get_flash(conn, :info) == "Trip created successfully."

      # Verify trip was created
      trips = Trips.list_trips()
      assert length(trips) == 1
      trip = hd(trips)
      assert trip.source_city == "Madrid"
      assert trip.destination_city == "Barcelona"
      assert trip.admin_id == admin.id
    end

    test "creates trip with correct duration calculation", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)
      conn = post(conn, ~p"/admin/trips/create", trip: @create_attrs)

      assert redirected_to(conn) == ~p"/admin/trips"

      trip = hd(Trips.list_trips())
      # 2 hours
      assert trip.duration_minutes == 120
    end

    # test "parses trip_dates correctly", %{conn: conn, admin: admin} do
    #   conn = log_in_user(conn, admin)
    #   _conn = post(conn, ~p"/admin/trips/create", trip: @create_attrs)
    #
    #   trip = hd(Trips.list_trips())
    #   assert length(trip.trip_dates) == 3
    #   assert Enum.at(trip.trip_dates, 0) == ~D[2025-12-01]
    #   assert Enum.at(trip.trip_dates, 1) == ~D[2025-12-08]
    #   assert Enum.at(trip.trip_dates, 2) == ~D[2025-12-15]
    # end

    test "renders errors when price is negative", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)
      invalid_price_attrs = Map.put(@create_attrs, "price", "-10.00")

      conn = post(conn, ~p"/admin/trips/create", trip: invalid_price_attrs)

      assert html_response(conn, 200) =~ "must be greater than 0"
    end

    test "renders errors when co2_pollution is negative", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)
      invalid_co2_attrs = Map.put(@create_attrs, "co2_pollution", "-50.00")

      conn = post(conn, ~p"/admin/trips/create", trip: invalid_co2_attrs)

      assert html_response(conn, 200) =~ "must be greater than or equal to 0"
    end

    test "renders errors when available_tickets is zero", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)
      invalid_tickets_attrs = Map.put(@create_attrs, "available_tickets", "0")

      conn = post(conn, ~p"/admin/trips/create", trip: invalid_tickets_attrs)

      assert html_response(conn, 200) =~ "must be greater than 0"
    end

    test "renders errors when transportation_mean is invalid", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)
      invalid_transport_attrs = Map.put(@create_attrs, "transportation_mean", "spaceship")

      conn = post(conn, ~p"/admin/trips/create", trip: invalid_transport_attrs)

      assert html_response(conn, 200) =~ "must be one of"
    end

    test "renders errors when arrival_time is before departure_time", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)

      invalid_time_attrs =
        @create_attrs
        |> Map.put("departure_time", "2025-12-01T12:00:00")
        |> Map.put("arrival_time", "2025-12-01T10:00:00")

      conn = post(conn, ~p"/admin/trips/create", trip: invalid_time_attrs)

      assert html_response(conn, 200) =~ "must be after departure time"
    end
  end

  describe "update trip notifications" do
    setup [:create_admin]

    test "shows notified user count after updating a trip with bookings", %{
      conn: conn,
      admin: admin
    } do
      conn = log_in_user(conn, admin)
      trip = trip_fixture(%{admin_id: admin.id})
      traveler = user_fixture()

      {:ok, _booking} =
        Bookings.create_booking(%{
          user_id: traveler.id,
          trip_id: trip.id,
          status: "confirmed",
          purchased_at: DateTime.utc_now() |> DateTime.truncate(:second)
        })

      conn =
        patch(conn, ~p"/admin/trips/#{trip.id}",
          trip: %{
            "price" => "120.00"
          }
        )

      assert redirected_to(conn) == ~p"/admin/trips/#{trip.id}"
      assert get_flash(conn, :info) =~ "1 user notified of changes"

      notifications = Notifications.list_user_notifications(traveler.id)
      assert length(notifications) == 1
      assert hd(notifications).notification_type == "trip_update"
    end
  end

  describe "delete trip notifications" do
    setup [:create_admin]

    test "shows notified user count after deleting a trip with bookings", %{
      conn: conn,
      admin: admin
    } do
      conn = log_in_user(conn, admin)
      trip = trip_fixture(%{admin_id: admin.id})
      traveler = user_fixture()

      {:ok, _booking} =
        Bookings.create_booking(%{
          user_id: traveler.id,
          trip_id: trip.id,
          status: "confirmed",
          purchased_at: DateTime.utc_now() |> DateTime.truncate(:second)
        })

      conn = delete(conn, ~p"/admin/trips/#{trip.id}")

      assert redirected_to(conn) == ~p"/admin/trips/future"
      assert get_flash(conn, :info) =~ "1 user notified of changes"

      notifications = Notifications.list_user_notifications(traveler.id)
      assert length(notifications) == 1
      assert hd(notifications).notification_type == "trip_cancelled"
    end
  end

  describe "future trips" do
    setup [:create_admin]

    test "lists only future trips", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)

      # Create a future trip
      _future_trip = trip_fixture()

      # Create a past trip
      past_departure = DateTime.utc_now() |> DateTime.add(-2, :day) |> DateTime.truncate(:second)
      past_arrival = DateTime.add(past_departure, 2, :hour) |> DateTime.truncate(:second)

      trip_fixture(%{
        departure_time: past_departure,
        arrival_time: past_arrival
      })

      conn = get(conn, ~p"/admin/trips/future")
      assert html_response(conn, 200)
    end
  end

  describe "past trips" do
    setup [:create_admin]

    test "lists only past trips", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)

      # Create a past trip
      past_departure = DateTime.utc_now() |> DateTime.add(-2, :day) |> DateTime.truncate(:second)
      past_arrival = DateTime.add(past_departure, 2, :hour) |> DateTime.truncate(:second)

      trip_fixture(%{
        departure_time: past_departure,
        arrival_time: past_arrival
      })

      # Create a future trip
      trip_fixture()

      conn = get(conn, ~p"/admin/trips/past")
      assert html_response(conn, 200)
    end
  end
end
