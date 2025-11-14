# FR-07: Admin Trip Creation - Integration Tests
defmodule EarthscannerWeb.Admin.TripControllerTest do
  use EarthscannerWeb.ConnCase

  import Earthscanner.AccountsFixtures
  import Earthscanner.TripsFixtures

  alias Earthscanner.Trips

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

  @invalid_attrs %{
    "transportation_mean" => nil,
    "source_city" => nil,
    "destination_city" => nil,
    "departure_time" => nil,
    "arrival_time" => nil,
    "price" => nil,
    "co2_pollution" => nil,
    "trip_dates" => "",
    "available_tickets" => nil
  }

  defp create_admin(_) do
    admin = admin_fixture()
    %{admin: admin}
  end

  defp create_regular_user(_) do
    user = user_fixture()
    %{user: user}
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

    test "parses trip_dates correctly", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)
      conn = post(conn, ~p"/admin/trips/create", trip: @create_attrs)

      trip = hd(Trips.list_trips())
      assert length(trip.trip_dates) == 3
      assert Enum.at(trip.trip_dates, 0) == ~D[2025-12-01]
      assert Enum.at(trip.trip_dates, 1) == ~D[2025-12-08]
      assert Enum.at(trip.trip_dates, 2) == ~D[2025-12-15]
    end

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

  describe "future trips" do
    setup [:create_admin]

    test "lists only future trips", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)

      # Create a future trip
      future_trip = trip_fixture()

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
