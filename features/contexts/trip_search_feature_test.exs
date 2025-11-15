defmodule EarthscannerWeb.TripSearchFeatureTest do
  use EarthscannerWeb.ConnCase, async: true

  alias Earthscanner.Trips

  # Helper fixture
  defp trip_fixture(attrs) do
    base = %{
      picture: "/uploads/trips/test.jpg",
      transportation_mean: "bus",
      source_city: "Tartu",
      destination_city: "Tallinn",
      departure_time: DateTime.add(DateTime.utc_now(), 3600),
      arrival_time: DateTime.add(DateTime.utc_now(), 7200),
      duration_minutes: 60,
      price: Decimal.new("10.00"),
      co2_pollution: Decimal.new("5"),
      trip_dates: [Date.utc_today()],
      available_tickets: 50,
      admin_id: 1
    }

    {:ok, trip} =
      base
      |> Map.merge(attrs)
      |> Trips.create_trip()

    trip
  end

  describe "Search Trips Feature (BDD)" do
    test "regular user searches and finds matching future trips", %{conn: conn} do
      # Given there is a future trip from Tartu to Tallinn
      t =
        trip_fixture(%{
          source_city: "Tartu",
          destination_city: "Tallinn",
          departure_time: DateTime.add(DateTime.utc_now(), 3600)
        })

      # When user visits search page
      conn = get(conn, ~p"/search")
      assert html_response(conn, 200) =~ "Search Trips"

      # When user submits search form
      conn =
        post(conn, ~p"/search", %{
          "search" => %{
            "source_city" => "Tartu",
            "destination_city" => "Tallinn"
          }
        })

      # Then results include the matching trip
      html = html_response(conn, 200)

      assert html =~ "1 trips found"
      assert html =~ t.source_city
      assert html =~ t.destination_city
      assert html =~ "#{t.price}"
    end

    test "search excludes past trips", %{conn: conn} do
      # Given a past trip
      trip_fixture(%{
        source_city: "Tartu",
        destination_city: "Tallinn",
        departure_time: DateTime.add(DateTime.utc_now(), -3600)
      })

      # When searching for it
      conn =
        post(conn, ~p"/search", %{
          "search" => %{
            "source_city" => "Tartu",
            "destination_city" => "Tallinn"
          }
        })

      html = html_response(conn, 200)

      # Then no results
      assert html =~ "No trips found"
    end

    test "shows no results message if nothing matches", %{conn: conn} do
      # Given a totally unrelated trip
      trip_fixture(%{
        source_city: "Paris",
        destination_city: "London"
      })

      # When searching for a nonexistent route
      conn =
        post(conn, ~p"/search", %{
          "search" => %{
            "source_city" => "Tokyo",
            "destination_city" => "Berlin"
          }
        })

      html = html_response(conn, 200)

      # Then empty results message
      assert html =~ "No trips found"
    end
  end
end
