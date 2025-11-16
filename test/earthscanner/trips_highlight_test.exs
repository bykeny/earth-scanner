defmodule Earthscanner.TripsHighlightTest do
  use Earthscanner.DataCase, async: true

  alias Earthscanner.Trips
  alias Earthscanner.Trips.Trip

  # Simple helper that builds in-memory Trip structs (no Repo.insert!)
  defp trip(attrs \\ %{}) do
    base = %{
      id: System.unique_integer([:positive]),
      transportation_mean: "bus",
      source_city: "A",
      destination_city: "B",
      departure_time: ~U[2025-11-17 00:00:00Z],
      arrival_time: ~U[2025-11-17 01:00:00Z],
      duration_minutes: 60,
      price: Decimal.new("10"),
      co2_pollution: Decimal.new("10"),
      trip_dates: [~D[2025-11-17]],
      available_tickets: 20,
      admin_id: 1
    }

    base
    |> Map.merge(attrs)
    |> then(&struct(Trip, &1))
  end

  describe "get_highlighted_trips/1" do
    test "returns [] when empty list given" do
      assert Trips.get_highlighted_trips([]) == []
    end

    test "single trip list is returned as-is (used for all categories in UI)" do
      t =
        trip(%{
          price: Decimal.new("10"),
          co2_pollution: Decimal.new("5"),
          duration_minutes: 30
        })

      result = Trips.get_highlighted_trips([t])

      assert is_list(result)
      assert length(result) == 1
      assert hd(result).id == t.id
    end

    test "less than 3 trips — result contains all minima (price, duration, CO₂)" do
      t1 =
        trip(%{
          price: Decimal.new("10"),
          co2_pollution: Decimal.new("20"),
          duration_minutes: 100
        })

      t2 =
        trip(%{
          price: Decimal.new("5"),
          co2_pollution: Decimal.new("30"),
          duration_minutes: 60
        })

      trips = [t1, t2]

      result = Trips.get_highlighted_trips(trips)
      result_ids = Enum.map(result, & &1.id)

      cheapest = Enum.min_by(trips, & &1.price)
      fastest = Enum.min_by(trips, & &1.duration_minutes)
      greenest = Enum.min_by(trips, & &1.co2_pollution)

      for min_trip <- [cheapest, fastest, greenest] do
        assert min_trip.id in result_ids
      end
    end

    test "same trip appears for fastest and cheapest — no duplicate ids" do
      # t1 is both fastest and cheapest
      t1 =
        trip(%{
          # cheapest
          price: Decimal.new("5"),
          co2_pollution: Decimal.new("100"),
          # fastest
          duration_minutes: 30
        })

      # t2 only competes on CO₂
      t2 =
        trip(%{
          price: Decimal.new("20"),
          co2_pollution: Decimal.new("50"),
          duration_minutes: 60
        })

      trips = [t1, t2]

      result = Trips.get_highlighted_trips(trips)
      ids = Enum.map(result, & &1.id)

      # must at least include the trip that is both fastest and cheapest
      assert t1.id in ids

      # and it must not appear twice
      assert Enum.uniq(ids) == ids
    end

    test "highlighted trips list has unique ids and at most 3 entries" do
      t1 =
        trip(%{
          price: Decimal.new("10"),
          co2_pollution: Decimal.new("10"),
          duration_minutes: 10
        })

      t2 =
        trip(%{
          price: Decimal.new("20"),
          co2_pollution: Decimal.new("5"),
          duration_minutes: 20
        })

      t3 =
        trip(%{
          price: Decimal.new("5"),
          co2_pollution: Decimal.new("20"),
          duration_minutes: 30
        })

      t4 =
        trip(%{
          price: Decimal.new("15"),
          co2_pollution: Decimal.new("15"),
          duration_minutes: 40
        })

      result = Trips.get_highlighted_trips([t1, t2, t3, t4])
      ids = Enum.map(result, & &1.id)

      # no duplicates
      assert Enum.uniq(ids) == ids

      # requirement says max 3 highlighted trips
      assert length(ids) <= 3
    end
  end
end
