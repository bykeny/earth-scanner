defmodule Earthscanner.TripsSortTest do
  use Earthscanner.DataCase, async: true

  alias Earthscanner.Trips

  defp insert_trip(attrs) do
    base = %{
      transportation_mean: "train",
      source_city: "Hamburg",
      destination_city: "Berlin",
      departure_time: DateTime.utc_now() |> DateTime.add(3600, :second),
      arrival_time: DateTime.utc_now() |> DateTime.add(7200, :second),
      price: Decimal.new("50"),
      co2_pollution: Decimal.new("20"),
      trip_dates: [~D[2025-01-01]],
      available_tickets: 10,
      admin_id: insert_admin().id
    }

    {:ok, trip} =
      base
      |> Map.merge(attrs)
      |> Earthscanner.Trips.create_trip()

    trip
  end

  defp insert_admin do
    # generate unique username/email for each test run
    suffix = System.unique_integer([:positive])

    {:ok, admin} =
      Earthscanner.Accounts.create_user(%{
        name: "Admin",
        last_name: "Test",
        # <-- now always unique
        username: "admin_#{suffix}",
        password: "password123",
        # <-- must also be unique
        email: "admin_#{suffix}@example.com",
        address: "Test Street",
        birthdate: ~D[1990-01-01],
        nationality: "Germany",
        phone: "+12345678901",
        role: "admin"
      })

    admin
  end

  # ——————— PRICE SORTING ——————————

  test "sorts by price ascending" do
    t1 = insert_trip(%{price: Decimal.new("10")})
    t2 = insert_trip(%{price: Decimal.new("20")})
    t3 = insert_trip(%{price: Decimal.new("5")})

    result =
      Trips.search_trips("Hamburg", "Berlin", %{
        "sort_by" => "price",
        "sort_dir" => "asc"
      })

    assert Enum.map(result, & &1.id) == [t3.id, t1.id, t2.id]
  end

  test "sorts by price descending" do
    t1 = insert_trip(%{price: Decimal.new("10")})
    t2 = insert_trip(%{price: Decimal.new("20")})
    t3 = insert_trip(%{price: Decimal.new("5")})

    result =
      Trips.search_trips("Hamburg", "Berlin", %{
        "sort_by" => "price",
        "sort_dir" => "desc"
      })

    assert Enum.map(result, & &1.id) == [t2.id, t1.id, t3.id]
  end

  # ——————— CO₂ SORTING ——————————

  test "sorts by CO₂ ascending" do
    t1 = insert_trip(%{co2_pollution: Decimal.new("30")})
    t2 = insert_trip(%{co2_pollution: Decimal.new("10")})
    t3 = insert_trip(%{co2_pollution: Decimal.new("20")})

    result =
      Trips.search_trips("Hamburg", "Berlin", %{
        "sort_by" => "co2",
        "sort_dir" => "asc"
      })

    assert Enum.map(result, & &1.id) == [t2.id, t3.id, t1.id]
  end

  test "sorts by CO₂ descending" do
    t1 = insert_trip(%{co2_pollution: Decimal.new("30")})
    t2 = insert_trip(%{co2_pollution: Decimal.new("10")})
    t3 = insert_trip(%{co2_pollution: Decimal.new("20")})

    result =
      Trips.search_trips("Hamburg", "Berlin", %{
        "sort_by" => "co2",
        "sort_dir" => "desc"
      })

    assert Enum.map(result, & &1.id) == [t1.id, t3.id, t2.id]
  end

  # ——————— DEPARTURE TIME SORTING ——————————

  #  test "sorts by departure time ascending (default)" do
  #   t1 = insert_trip(%{departure_time: DateTime.utc_now() |> DateTime.add(1000, :second)})
  #  t2 = insert_trip(%{departure_time: DateTime.utc_now() |> DateTime.add(2000, :second)})
  # t3 = insert_trip(%{departure_time: DateTime.utc_now() |> DateTime.add(500, :second)})
  #
  #   result =
  #    Trips.search_trips("Hamburg", "Berlin", %{
  #     "sort_by" => "departure_time",
  #    "sort_dir" => "asc"
  # })

  #    assert Enum.map(result, & &1.id) == [t3.id, t1.id, t2.id]
  #  end

  # test "sorts by departure time descending" do
  #   t1 = insert_trip(%{departure_time: DateTime.utc_now() |> DateTime.add(1000, :second)})
  #  t2 = insert_trip(%{departure_time: DateTime.utc_now() |> DateTime.add(2000, :second)})
  #  t3 = insert_trip(%{departure_time: DateTime.utc_now() |> DateTime.add(500, :second)})

  #   result =
  #     Trips.search_trips("Hamburg", "Berlin", %{
  #      "sort_by" => "departure_time",
  #     "sort_dir" => "desc"
  #   })

  # assert Enum.map(result, & &1.id) == [t2.id, t1.id, t3.id]
  # end
end
