defmodule EarthscannerWeb.TripSearchControllerTest do
  use EarthscannerWeb.ConnCase

  import Earthscanner.AccountsFixtures
  import Earthscanner.TripsFixtures
  import Earthscanner.BookingsFixtures

  alias Earthscanner.Bookings

  defp log_in_user(conn, user) do
    conn
    |> Plug.Test.init_test_session(%{})
    |> put_session(:user_id, user.id)
    |> put_session(:last_activity, System.system_time(:second))
  end

  describe "GET /search" do
    test "renders search form when no search is performed", %{conn: conn} do
      conn = get(conn, ~p"/search")
      assert html_response(conn, 200) =~ "Search"
    end

    test "returns empty list when no source/destination provided", %{conn: conn} do
      conn = get(conn, ~p"/search")
      assert html_response(conn, 200)
      # Should not show any trips
      assert conn.assigns.trips == []
      assert conn.assigns.search_performed == false
    end

    test "searches for trips with source and destination", %{conn: conn} do
      trip = trip_fixture(%{source_city: "Paris", destination_city: "London"})

      conn = get(conn, ~p"/search?source=Paris&destination=London")
      assert html_response(conn, 200)
      assert conn.assigns.search_performed == true
      assert length(conn.assigns.trips) >= 1
      trip_ids = Enum.map(conn.assigns.trips, & &1.id)
      assert trip.id in trip_ids
    end

    test "passes empty purchased_trip_ids when user is not logged in", %{conn: conn} do
      _trip = trip_fixture(%{source_city: "Paris", destination_city: "London"})

      conn = get(conn, ~p"/search?source=Paris&destination=London")
      assert html_response(conn, 200)
      assert conn.assigns.purchased_trip_ids == []
    end

    test "passes user's purchased trip IDs when user is logged in", %{conn: conn} do
      user = user_fixture()
      trip1 = trip_fixture(%{source_city: "Paris", destination_city: "London"})
      trip2 = trip_fixture(%{source_city: "Paris", destination_city: "London"})
      trip3 = trip_fixture(%{source_city: "Paris", destination_city: "London"})

      # User purchased trip1 and trip2
      booking_fixture(%{user_id: user.id, trip_id: trip1.id, status: "confirmed"})
      booking_fixture(%{user_id: user.id, trip_id: trip2.id, status: "confirmed"})

      conn = log_in_user(conn, user)
      conn = get(conn, ~p"/search?source=Paris&destination=London")

      assert html_response(conn, 200)
      assert length(conn.assigns.purchased_trip_ids) == 2
      assert trip1.id in conn.assigns.purchased_trip_ids
      assert trip2.id in conn.assigns.purchased_trip_ids
      assert trip3.id not in conn.assigns.purchased_trip_ids
    end

    test "does not include cancelled bookings in purchased_trip_ids", %{conn: conn} do
      user = user_fixture()
      trip1 = trip_fixture(%{source_city: "Paris", destination_city: "London"})
      trip2 = trip_fixture(%{source_city: "Paris", destination_city: "London"})

      # Confirmed booking
      booking_fixture(%{user_id: user.id, trip_id: trip1.id, status: "confirmed"})
      # Cancelled booking - should not be included
      booking_fixture(%{user_id: user.id, trip_id: trip2.id, status: "cancelled"})

      conn = log_in_user(conn, user)
      conn = get(conn, ~p"/search?source=Paris&destination=London")

      assert html_response(conn, 200)
      assert length(conn.assigns.purchased_trip_ids) == 1
      assert trip1.id in conn.assigns.purchased_trip_ids
      assert trip2.id not in conn.assigns.purchased_trip_ids
    end

    test "renders trip cards with purchased badge for logged in user", %{conn: conn} do
      user = user_fixture()
      trip = trip_fixture(%{source_city: "Paris", destination_city: "London"})
      booking_fixture(%{user_id: user.id, trip_id: trip.id, status: "confirmed"})

      conn = log_in_user(conn, user)
      conn = get(conn, ~p"/search?source=Paris&destination=London")

      html = html_response(conn, 200)
      assert html =~ "Booked"
      assert html =~ trip.source_city
    end

    test "renders trip cards with sold out badge when no tickets available", %{conn: conn} do
      trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "London"
        })

      # Manually update to sold out to bypass validation
      Earthscanner.Repo.update!(Ecto.Changeset.change(trip, available_tickets: 0))

      conn = get(conn, ~p"/search?source=Paris&destination=London")

      html = html_response(conn, 200)
      assert html =~ "Sold Out"
      assert html =~ trip.source_city
    end

    test "renders both badges when user purchased a sold out trip", %{conn: conn} do
      user = user_fixture()

      trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "London"
        })

      booking_fixture(%{user_id: user.id, trip_id: trip.id, status: "confirmed"})

      # Manually update to sold out to bypass validation
      Earthscanner.Repo.update!(Ecto.Changeset.change(trip, available_tickets: 0))

      conn = log_in_user(conn, user)
      conn = get(conn, ~p"/search?source=Paris&destination=London")

      html = html_response(conn, 200)
      assert html =~ "Booked"
      assert html =~ "Sold Out"
      assert html =~ trip.source_city
    end

    test "sorts trips by rating when requested", %{conn: conn} do
      trip_high = trip_fixture(%{source_city: "Paris", destination_city: "London"})
      trip_low = trip_fixture(%{source_city: "Paris", destination_city: "London"})

      Earthscanner.Repo.update!(
        Ecto.Changeset.change(trip_high,
          average_rating: Decimal.new("4.7"),
          review_count: 10
        )
      )

      Earthscanner.Repo.update!(
        Ecto.Changeset.change(trip_low,
          average_rating: Decimal.new("3.1"),
          review_count: 4
        )
      )

      conn = get(conn, ~p"/search?source=Paris&destination=London&sort_by=rating&sort_dir=desc")

      assert html_response(conn, 200)
      ids = Enum.map(conn.assigns.trips, & &1.id)
      assert [trip_high.id, trip_low.id] == ids
    end

    test "filters trips by minimum rating", %{conn: conn} do
      trip_high = trip_fixture(%{source_city: "Paris", destination_city: "London"})
      trip_low = trip_fixture(%{source_city: "Paris", destination_city: "London"})

      Earthscanner.Repo.update!(
        Ecto.Changeset.change(trip_high,
          average_rating: Decimal.new("4.2"),
          review_count: 8
        )
      )

      Earthscanner.Repo.update!(
        Ecto.Changeset.change(trip_low,
          average_rating: Decimal.new("3.4"),
          review_count: 5
        )
      )

      conn = get(conn, ~p"/search?source=Paris&destination=London&min_rating=4")

      assert html_response(conn, 200)
      ids = Enum.map(conn.assigns.trips, & &1.id)
      assert trip_high.id in ids
      refute trip_low.id in ids
    end
  end
end
