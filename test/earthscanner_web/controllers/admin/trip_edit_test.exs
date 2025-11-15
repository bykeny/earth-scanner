defmodule EarthscannerWeb.Admin.TripEditTest do
  use EarthscannerWeb.ConnCase

  import Earthscanner.AccountsFixtures
  import Earthscanner.TripsFixtures

  alias Earthscanner.Trips

  @update_attrs %{
    "transportation_mean" => "bus",
    "source_city" => "Updated Madrid",
    "destination_city" => "Updated Barcelona",
    "departure_time" => "2025-12-02T11:00:00",
    "arrival_time" => "2025-12-02T13:00:00",
    "price" => "149.99",
    "co2_pollution" => "75.25",
    "trip_dates" => "2025-12-02, 2025-12-09",
    "available_tickets" => "30"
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

  setup [:create_admin]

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

  describe "edit trip" do
    test "renders edit form with pre-populated data", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)
      trip = trip_fixture(%{admin_id: admin.id})

      conn = get(conn, ~p"/admin/trips/#{trip.id}/edit")

      assert html_response(conn, 200) =~ "Edit Trip"
      assert html_response(conn, 200) =~ trip.source_city
      assert html_response(conn, 200) =~ trip.destination_city
      assert html_response(conn, 200) =~ to_string(trip.price)
    end

    test "redirects when trying to edit another admin's trip", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)

      # Create trip for different admin
      other_admin = admin_fixture()
      trip = trip_fixture(%{admin_id: other_admin.id})

      conn = get(conn, ~p"/admin/trips/#{trip.id}/edit")

      assert redirected_to(conn) == ~p"/admin/trips/future"
      assert get_flash(conn, :error) == "You can only edit your own trips."
    end
  end

  describe "update trip" do
    test "redirects to trip show when data is valid", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)
      trip = trip_fixture(%{admin_id: admin.id})

      conn = patch(conn, ~p"/admin/trips/#{trip.id}", trip: @update_attrs)

      assert redirected_to(conn) == ~p"/admin/trips/#{trip.id}"
      assert get_flash(conn, :info) == "Trip updated successfully."

      # Verify trip was updated
      updated_trip = Trips.get_trip!(trip.id)
      assert updated_trip.source_city == "Updated Madrid"
      assert updated_trip.transportation_mean == "bus"
      assert updated_trip.price == Decimal.new("149.99")
      # 2 hours
      assert updated_trip.duration_minutes == 120
    end

    test "renders errors when data is invalid", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)
      trip = trip_fixture(%{admin_id: admin.id})

      invalid_attrs = Map.put(@invalid_attrs, "price", "-50.00")

      conn = patch(conn, ~p"/admin/trips/#{trip.id}", trip: invalid_attrs)

      assert html_response(conn, 200) =~ "Edit Trip"
      assert html_response(conn, 200) =~ "must be greater than 0"
    end

    test "redirects when trying to update another admin's trip", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)

      # Create trip for different admin
      other_admin = admin_fixture()
      trip = trip_fixture(%{admin_id: other_admin.id})

      update_attrs = Map.put(@update_attrs, "source_city", "Hacked City")

      conn = patch(conn, ~p"/admin/trips/#{trip.id}", trip: update_attrs)

      assert redirected_to(conn) == ~p"/admin/trips/future"
      assert get_flash(conn, :error) == "You can only update your own trips."
    end

    test "updates trip duration when times change", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)
      trip = trip_fixture(%{admin_id: admin.id})

      # Original duration should be 120 minutes (2 hours)
      assert trip.duration_minutes == 120

      # Update with different times (3 hours)
      update_attrs = Map.put(@update_attrs, "departure_time", "2025-12-01T10:00:00")
      update_attrs = Map.put(update_attrs, "arrival_time", "2025-12-01T13:00:00")

      conn = patch(conn, ~p"/admin/trips/#{trip.id}", trip: update_attrs)

      assert redirected_to(conn) == ~p"/admin/trips/#{trip.id}"

      updated_trip = Trips.get_trip!(trip.id)
      # 3 hours
      assert updated_trip.duration_minutes == 180
    end

    test "handles picture upload during update", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)
      trip = trip_fixture(%{admin_id: admin.id})

      # Create a temporary file for upload
      {:ok, temp_path} = Plug.Upload.random_file("test")
      File.write!(temp_path, "fake image content")

      upload = %Plug.Upload{
        path: temp_path,
        filename: "test.jpg",
        content_type: "image/jpeg"
      }

      update_attrs = Map.put(@update_attrs, "picture", upload)

      conn = patch(conn, ~p"/admin/trips/#{trip.id}", trip: update_attrs)

      assert redirected_to(conn) == ~p"/admin/trips/#{trip.id}"

      updated_trip = Trips.get_trip!(trip.id)
      assert updated_trip.picture =~ "/uploads/trips/"
      assert updated_trip.picture =~ ".jpg"

      # Cleanup
      File.rm(temp_path)
    end
  end
end
