defmodule Earthscanner.TripsSearchTest do
  use Earthscanner.DataCase, async: true

  alias Earthscanner.Trips
  alias Earthscanner.Trips.Trip
  alias Earthscanner.Repo

  @base_attrs %{
    # required fields for Trip schema
    transportation_mean: "bus",
    source_city: "a",
    destination_city: "b",
    departure_time: ~U[2099-01-01 10:00:00Z],
    arrival_time: ~U[2099-01-01 12:00:00Z],
    price_eur: 50,
    duration_hours: 2,
    co2_kg: 20,
    available_seats: 10
  }

  # helper to insert a trip with overrides
  defp insert_trip(overrides \\ %{}) do
    admin =
      case Earthscanner.Repo.one(from u in Earthscanner.Accounts.User, where: u.role == "admin") do
        nil ->
          {:ok, admin} =
            Earthscanner.Accounts.create_user(%{
              name: "Admin",
              last_name: "User",
              address: "Somewhere",
              username: "admin_test",
              password: "pass12345",
              email: "admin_test@example.com",
              nationality: "test",
              phone: "+00000000",
              role: "admin",
              birthdate: ~D[1990-01-01]
            })

          admin

        admin ->
          admin
      end

    # Default valid trip
    base = %{
      source_city: "a",
      destination_city: "b",
      transportation_mean: "bus",
      departure_time: ~U[2099-01-01 10:00:00Z],
      arrival_time: ~U[2099-01-01 12:00:00Z],
      price: Decimal.new(50),
      co2_pollution: Decimal.new(20),
      trip_dates: [~D[2099-01-01]],
      available_tickets: 10,
      admin_id: admin.id
    }

    # Apply overrides correctly converting special keys:
    attrs =
      base
      |> Map.merge(convert_test_overrides(overrides))

    {:ok, trip} =
      Earthscanner.Repo.insert(
        Earthscanner.Trips.Trip.changeset(%Earthscanner.Trips.Trip{}, attrs)
      )

    trip
  end

  defp convert_test_overrides(overrides) do
    overrides
    |> Enum.map(fn
      {:price_eur, val} -> {:price, Decimal.new(val)}
      {:co2_kg, val} -> {:co2_pollution, Decimal.new(val)}
      {:duration_hours, val} -> {:duration_minutes, val * 60}
      other -> other
    end)
    |> Enum.into(%{})
  end

  describe "search_trips/3 basic search" do
    test "returns trips between source and destination only" do
      t1 = insert_trip(%{source_city: "Hamburg", destination_city: "Berlin"})
      _t2 = insert_trip(%{source_city: "Hamburg", destination_city: "Munich"})

      filters = %{}

      result =
        Trips.search_trips("Hamburg", "Berlin", filters)

      assert [trip] = result
      assert trip.id == t1.id
    end
  end

  describe "search_trips/3 filtering" do
    test "filters by price range" do
      cheap = insert_trip(%{price_eur: 20})
      expensive = insert_trip(%{price_eur: 200})

      filters = %{"price_min" => "0", "price_max" => "50"}

      result_ids =
        Trips.search_trips("a", "b", filters)
        |> Enum.map(& &1.id)

      assert cheap.id in result_ids
      refute expensive.id in result_ids
    end

    test "filters by duration range" do
      short = insert_trip(%{duration_hours: 1})

      long =
        insert_trip(%{
          departure_time: ~U[2099-01-01 10:00:00Z],
          # 6 hours
          arrival_time: ~U[2099-01-01 16:00:00Z]
        })

      filters = %{"duration_min" => "0", "duration_max" => "2"}

      result_ids =
        Trips.search_trips("a", "b", filters)
        |> Enum.map(& &1.id)

      assert short.id in result_ids
      refute long.id in result_ids
    end

    test "filters by maximum CO₂" do
      low = insert_trip(%{co2_kg: 15})
      high = insert_trip(%{co2_kg: 100})

      filters = %{"co2_max" => "30"}

      result_ids =
        Trips.search_trips("a", "b", filters)
        |> Enum.map(& &1.id)

      assert low.id in result_ids
      refute high.id in result_ids
    end

    test "combines price and CO₂ filters" do
      bad_price_ok_co2 = insert_trip(%{price_eur: 100, co2_kg: 10})
      ok_price_bad_co2 = insert_trip(%{price_eur: 10, co2_kg: 100})
      good = insert_trip(%{price_eur: 40, co2_kg: 30})

      filters = %{"price_max" => "50", "co2_max" => "40"}

      result_ids =
        Trips.search_trips("a", "b", filters)
        |> Enum.map(& &1.id)

      assert good.id in result_ids
      refute bad_price_ok_co2.id in result_ids
      refute ok_price_bad_co2.id in result_ids
    end

    test "filters by departure time window (depart_after / depart_before)" do
      morning =
        insert_trip(%{
          departure_time: ~U[2099-01-01 06:00:00Z],
          arrival_time: ~U[2099-01-01 08:00:00Z]
        })

      midday =
        insert_trip(%{
          departure_time: ~U[2099-01-01 12:00:00Z],
          arrival_time: ~U[2099-01-01 14:00:00Z]
        })

      evening =
        insert_trip(%{
          departure_time: ~U[2099-01-01 20:00:00Z],
          arrival_time: ~U[2099-01-01 22:00:00Z]
        })

      filters = %{"depart_after" => "08:00", "depart_before" => "18:00"}

      result_ids =
        Trips.search_trips("a", "b", filters)
        |> Enum.map(& &1.id)

      assert midday.id in result_ids
      refute morning.id in result_ids
      refute evening.id in result_ids
    end
  end
end
