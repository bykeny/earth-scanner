defmodule EarthscannerWeb.TripComponentsTest do
  use EarthscannerWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Earthscanner.TripsFixtures

  alias EarthscannerWeb.TripComponents

  describe "trip_card/1" do
    setup do
      trip = trip_fixture()
      %{trip: trip}
    end

    test "renders trip card without badges when not purchased and has tickets", %{trip: trip} do
      html =
        render_component(&TripComponents.trip_card/1,
          trip: trip,
          purchased_trip_ids: []
        )

      assert html =~ trip.source_city
      assert html =~ trip.destination_city
      assert html =~ "€#{Decimal.to_string(trip.price, :normal)}"
      refute html =~ "Booked"
      refute html =~ "Sold Out"
    end

    test "renders booked badge when trip is in purchased_trip_ids", %{trip: trip} do
      html =
        render_component(&TripComponents.trip_card/1,
          trip: trip,
          purchased_trip_ids: [trip.id]
        )

      assert html =~ trip.source_city
      assert html =~ "Booked"
      refute html =~ "Sold Out"
    end

    test "renders sold out badge when available_tickets is 0", %{trip: trip} do
      sold_out_trip = %{trip | available_tickets: 0}

      html =
        render_component(&TripComponents.trip_card/1,
          trip: sold_out_trip,
          purchased_trip_ids: []
        )

      assert html =~ trip.source_city
      assert html =~ "Sold Out"
      refute html =~ "Booked"
    end

    test "renders both badges when trip is purchased and sold out", %{trip: trip} do
      sold_out_trip = %{trip | available_tickets: 0}

      html =
        render_component(&TripComponents.trip_card/1,
          trip: sold_out_trip,
          purchased_trip_ids: [trip.id]
        )

      assert html =~ trip.source_city
      assert html =~ "Booked"
      assert html =~ "Sold Out"
    end

    test "does not show booked badge when trip is not in purchased_trip_ids", %{trip: trip} do
      other_trip_id = trip.id + 1

      html =
        render_component(&TripComponents.trip_card/1,
          trip: trip,
          purchased_trip_ids: [other_trip_id]
        )

      refute html =~ "Booked"
    end

    test "renders trip details correctly", %{trip: trip} do
      html =
        render_component(&TripComponents.trip_card/1,
          trip: trip,
          purchased_trip_ids: []
        )

      assert html =~ trip.source_city
      assert html =~ trip.destination_city
      assert html =~ "€#{Decimal.to_string(trip.price, :normal)}"
      assert html =~ trip.transportation_mean
      assert html =~ "#{trip.co2_pollution}"
    end

    test "defaults purchased_trip_ids to empty list when not provided", %{trip: trip} do
      html =
        render_component(&TripComponents.trip_card/1,
          trip: trip
        )

      assert html =~ trip.source_city
      refute html =~ "Booked"
    end

    test "shows available tickets count when tickets are available", %{trip: trip} do
      html =
        render_component(&TripComponents.trip_card/1,
          trip: trip,
          purchased_trip_ids: []
        )

      assert html =~ "#{trip.available_tickets} available"
    end

    test "positions badges over image when trip has picture", %{trip: trip} do
      trip_with_picture = %{trip | picture: "https://example.com/image.jpg"}

      html =
        render_component(&TripComponents.trip_card/1,
          trip: trip_with_picture,
          purchased_trip_ids: [trip.id]
        )

      assert html =~ trip_with_picture.picture
      assert html =~ "absolute top-2 right-2"
      assert html =~ "Booked"
    end

    test "positions badges at top when trip has no picture", %{trip: trip} do
      trip_without_picture = %{trip | picture: nil}

      html =
        render_component(&TripComponents.trip_card/1,
          trip: trip_without_picture,
          purchased_trip_ids: [trip.id]
        )

      assert html =~ "flex justify-end mb-2"
      assert html =~ "Booked"
    end

    test "applies green border styling to purchased trips", %{trip: trip} do
      html =
        render_component(&TripComponents.trip_card/1,
          trip: trip,
          purchased_trip_ids: [trip.id]
        )

      assert html =~ "bg-white hover:shadow-lg"
      refute html =~ "opacity-80"
    end

    test "applies gray border and reduced opacity to sold out trips", %{trip: trip} do
      sold_out_trip = %{trip | available_tickets: 0}

      html =
        render_component(&TripComponents.trip_card/1,
          trip: sold_out_trip,
          purchased_trip_ids: []
        )

      assert html =~ "bg-white opacity-80"
    end

    test "applies green border to trips that are both purchased and sold out", %{trip: trip} do
      sold_out_trip = %{trip | available_tickets: 0}

      html =
        render_component(&TripComponents.trip_card/1,
          trip: sold_out_trip,
          purchased_trip_ids: [trip.id]
        )

      # Should prioritize purchased state
      assert html =~ "bg-white hover:shadow-lg"
      refute html =~ "opacity-80"
    end

    test "applies default styling to regular trips", %{trip: trip} do
      html =
        render_component(&TripComponents.trip_card/1,
          trip: trip,
          purchased_trip_ids: []
        )

      # Should not have special border styling
      refute html =~ "opacity-80"
      assert html =~ "hover:shadow-md"
    end

    test "includes accessibility attributes for badges", %{trip: trip} do
      sold_out_trip = %{trip | available_tickets: 0}

      html =
        render_component(&TripComponents.trip_card/1,
          trip: sold_out_trip,
          purchased_trip_ids: [trip.id]
        )

      # Both badges should have role="status"
      assert html =~ ~s(role="status")
      # Should have aria-label for booked state
      assert html =~ ~s(aria-label="This trip has been booked")
      # Should have aria-label for sold out state
      assert html =~ ~s(aria-label="This trip is sold out")
    end

    test "includes accessibility attributes for seat availability", %{trip: trip} do
      html =
        render_component(&TripComponents.trip_card/1,
          trip: trip,
          purchased_trip_ids: []
        )

      # Should have role and aria-label for available tickets
      assert html =~ ~s(role="status")
      assert html =~ "aria-label"
    end

    test "includes accessibility for sold out seat indicator", %{trip: trip} do
      sold_out_trip = %{trip | available_tickets: 0}

      html =
        render_component(&TripComponents.trip_card/1,
          trip: sold_out_trip,
          purchased_trip_ids: []
        )

      # Should have aria-label indicating sold out status
      assert html =~ ~s(aria-label="This trip is sold out")
      assert html =~ "Sold out"
    end

    test "provides text and icon for status (not color only)", %{trip: trip} do
      html =
        render_component(&TripComponents.trip_card/1,
          trip: trip,
          purchased_trip_ids: [trip.id]
        )

      # Should have both text "Booked" and icon
      assert html =~ "Booked"
      assert html =~ "hero-check-circle"
    end

    test "provides text and icon for sold out status (not color only)", %{trip: trip} do
      sold_out_trip = %{trip | available_tickets: 0}

      html =
        render_component(&TripComponents.trip_card/1,
          trip: sold_out_trip,
          purchased_trip_ids: []
        )

      # Should have both text "Sold Out" and icon
      assert html =~ "Sold Out"
      assert html =~ "hero-no-symbol"
    end
  end
end
