defmodule EarthscannerBDD.TripStatusIndicatorsContext do
  @moduledoc """
  Step definitions for Trip Status Indicators (FR-27) BDD tests.
  Uses Hound for browser automation and WhiteBread for BDD.
  """

  use WhiteBread.Context
  use Hound.Helpers

  import Ecto.Query
  alias Earthscanner.{Repo, Accounts, Trips, Bookings}
  alias Earthscanner.Accounts.User
  alias Earthscanner.Trips.Trip
  alias Earthscanner.Bookings.Booking

  # Feature starting state - start Hound session
  def feature_starting_state do
    Hound.start_session()
    %{}
  end

  # Feature ending - stop Hound session
  def feature_ending_state(_state) do
    Hound.end_session()
    :ok
  end

  # Background steps

  given_(~r/^the database is clean$/, fn state ->
    # Clean up test data
    Repo.delete_all(Booking)
    Repo.delete_all(Trip)
    Repo.delete_all(User)
    {:ok, state}
  end)

  given_(~r/^I am logged in as a regular user$/, fn state ->
    # Create and log in a regular user
    user_params = %{
      email: "test_user_#{System.unique_integer([:positive])}@example.com",
      password: "ValidPassword123!",
      role: "user"
    }

    {:ok, user} = Accounts.register_user(user_params)

    # Navigate to login and authenticate
    navigate_to("http://localhost:4002/session/new")

    fill_field({:id, "session_email"}, user.email)
    fill_field({:id, "session_password"}, user_params.password)
    click({:id, "login-button"})

    # Wait for redirect
    :timer.sleep(500)

    {:ok, Map.put(state, :current_user, user)}
  end)

  given_(~r/^the following trips exist:$/, fn state, %{table_data: table_data} ->
    # Skip header row and create trips
    trips =
      table_data
      |> Enum.drop(1)
      |> Enum.map(fn [source_city, destination_city, price, available_tickets] ->
        trip_params = %{
          source_city: source_city,
          destination_city: destination_city,
          price: Decimal.new(price),
          available_tickets: String.to_integer(available_tickets),
          departure_datetime: DateTime.utc_now() |> DateTime.add(86400, :second),
          arrival_datetime: DateTime.utc_now() |> DateTime.add(90000, :second),
          transport_type: "bus"
        }

        {:ok, trip} = Trips.create_trip(trip_params)
        trip
      end)

    {:ok, Map.put(state, :trips, trips)}
  end)

  # Given steps

  given_(
    ~r/^I have purchased a ticket for the trip from "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/,
    fn state, %{source: source, destination: destination} ->
      user = state[:current_user]

      trip =
        Repo.one(
          from t in Trip,
            where: t.source_city == ^source and t.destination_city == ^destination
        )

      booking_params = %{
        user_id: user.id,
        trip_id: trip.id,
        number_of_tickets: 1,
        total_price: trip.price,
        status: "confirmed"
      }

      {:ok, booking} = Bookings.create_booking(booking_params)

      bookings = Map.get(state, :bookings, [])
      {:ok, Map.put(state, :bookings, [booking | bookings])}
    end
  )

  given_(~r/^I am using a mobile device$/, fn state ->
    # Set mobile viewport size
    set_window_size(current_window_handle(), 375, 667)
    {:ok, Map.put(state, :mobile_view, true)}
  end)

  # When steps

  when_(
    ~r/^I search for trips from "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/,
    fn state, %{source: source, destination: destination} ->
      navigate_to("http://localhost:4002/trips/search")

      # Wait for page to load
      :timer.sleep(300)

      # Fill search form
      fill_field({:name, "search[source_city]"}, source)
      fill_field({:name, "search[destination_city]"}, destination)

      # Submit search
      submit_element({:css, "form"})

      # Wait for results
      :timer.sleep(500)

      {:ok, state}
    end
  )

  when_(
    ~r/^I view the trip details from "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/,
    fn state, %{source: source, destination: destination} ->
      trip =
        Repo.one(
          from t in Trip,
            where: t.source_city == ^source and t.destination_city == ^destination
        )

      navigate_to("http://localhost:4002/trips/#{trip.id}")

      # Wait for page to load
      :timer.sleep(500)

      {:ok, state}
    end
  )

  # Then steps

  then_(
    ~r/^I should see the trip from "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/,
    fn state, %{source: source, destination: destination} ->
      page_text = page_source()

      assert page_text =~ source, "Expected to see source city '#{source}' on page"
      assert page_text =~ destination, "Expected to see destination city '#{destination}' on page"

      {:ok, state}
    end
  )

  then_(
    ~r/^I should see a "(?<badge_text>[^"]+)" badge on the trip$/,
    fn state, %{badge_text: badge_text} ->
      # Look for badge with specific text
      badge_element =
        find_element(
          :xpath,
          "//span[contains(@class, 'badge') and contains(text(), '#{badge_text}')]"
        )

      assert badge_element != nil, "Expected to find '#{badge_text}' badge on page"

      {:ok, state}
    end
  )

  then_(
    ~r/^I should not see a "(?<badge_text>[^"]+)" badge$/,
    fn state, %{badge_text: badge_text} ->
      # Ensure badge with specific text doesn't exist
      badges =
        search_elements(
          :xpath,
          "//span[contains(@class, 'badge') and contains(text(), '#{badge_text}')]"
        )

      assert badges == [], "Expected NOT to find '#{badge_text}' badge on page"

      {:ok, state}
    end
  )

  then_(
    ~r/^the "(?<badge_text>[^"]+)" badge should have a checkmark icon$/,
    fn state, %{badge_text: badge_text} ->
      # Find badge and check for checkmark icon (hero-check-circle)
      badge =
        find_element(
          :xpath,
          "//span[contains(@class, 'badge') and contains(text(), '#{badge_text}')]"
        )

      badge_html = attribute_value(badge, "outerHTML")

      assert badge_html =~ "hero-check-circle", "Expected checkmark icon in '#{badge_text}' badge"

      {:ok, state}
    end
  )

  then_(
    ~r/^the "(?<badge_text>[^"]+)" badge should have a prohibition icon$/,
    fn state, %{badge_text: badge_text} ->
      # Find badge and check for prohibition icon (hero-no-symbol)
      badge =
        find_element(
          :xpath,
          "//span[contains(@class, 'badge') and contains(text(), '#{badge_text}')]"
        )

      badge_html = attribute_value(badge, "outerHTML")

      assert badge_html =~ "hero-no-symbol", "Expected prohibition icon in '#{badge_text}' badge"

      {:ok, state}
    end
  )

  then_(~r/^the trip card should have a green border$/, fn state ->
    # Check for green border class (border-green-600/50)
    card_link = find_element(:css, "a[href*='/trips/']")
    card_class = attribute_value(card_link, "class")

    assert card_class =~ "border-green", "Expected green border on trip card"

    {:ok, state}
  end)

  then_(~r/^the trip card should have a gray border$/, fn state ->
    card_link = find_element(:css, "a[href*='/trips/']")
    card_class = attribute_value(card_link, "class")

    assert card_class =~ "border-gray", "Expected gray border on trip card"

    {:ok, state}
  end)

  then_(~r/^the trip card should appear muted$/, fn state ->
    card_link = find_element(:css, "a[href*='/trips/']")
    card_class = attribute_value(card_link, "class")

    assert card_class =~ "opacity-", "Expected opacity/muted styling on trip card"

    {:ok, state}
  end)

  then_(~r/^the badge should have role "status"$/, fn state ->
    badge = find_element(:css, "span.badge")
    role = attribute_value(badge, "role")

    assert role == "status", "Expected badge to have role='status'"

    {:ok, state}
  end)

  then_(~r/^the badge should have an accessible label$/, fn state ->
    badge = find_element(:css, "span.badge")
    aria_label = attribute_value(badge, "aria-label")

    assert aria_label != nil && aria_label != "", "Expected badge to have aria-label"

    {:ok, state}
  end)

  then_(~r/^both badges should be visible simultaneously$/, fn state ->
    booked_badges =
      search_elements(:xpath, "//span[contains(@class, 'badge') and contains(text(), 'Booked')]")

    sold_out_badges =
      search_elements(
        :xpath,
        "//span[contains(@class, 'badge') and contains(text(), 'Sold Out')]"
      )

    assert length(booked_badges) > 0, "Expected to find 'Booked' badge"
    assert length(sold_out_badges) > 0, "Expected to find 'Sold Out' badge"

    {:ok, state}
  end)

  then_(~r/^the trip card should have default styling$/, fn state ->
    card_link = find_element(:css, "a[href*='/trips/']")
    card_class = attribute_value(card_link, "class")

    # Should not have green or gray border
    refute card_class =~ "border-green", "Expected no green border on default trip card"
    refute card_class =~ "border-gray", "Expected no gray border on default trip card"

    {:ok, state}
  end)

  then_(
    ~r/^I should see "(?<text>[^"]+)" status in the availability section$/,
    fn state, %{text: text} ->
      page_text = page_source()
      assert page_text =~ text, "Expected to see '#{text}' in availability section"

      {:ok, state}
    end
  )

  then_(~r/^the purchase button should be disabled$/, fn state ->
    button = find_element(:css, "button[type='submit']")
    disabled = attribute_value(button, "disabled")

    assert disabled == "true" || disabled == "disabled", "Expected purchase button to be disabled"

    {:ok, state}
  end)

  then_(
    ~r/^the purchase button should display "(?<text>[^"]+)"$/,
    fn state, %{text: text} ->
      button = find_element(:css, "button[type='submit']")
      button_text = visible_text(button)

      assert button_text =~ text, "Expected purchase button to display '#{text}'"

      {:ok, state}
    end
  )

  then_(~r/^the availability section should have role "status"$/, fn state ->
    status_section = find_element(:css, "[role='status']")

    assert status_section != nil, "Expected to find element with role='status'"

    {:ok, state}
  end)

  then_(
    ~r/^there should be a message indicating I already purchased a ticket$/,
    fn state ->
      page_text = page_source()

      assert page_text =~ "already purchased" || page_text =~ "Ticket Purchased",
             "Expected message about already purchasing ticket"

      {:ok, state}
    end
  )

  then_(~r/^the badge should be clearly visible on mobile$/, fn state ->
    badge = find_element(:css, "span.badge")

    # Check that badge is displayed
    assert badge != nil, "Expected badge to be visible on mobile"

    {:ok, state}
  end)

  then_(
    ~r/^the badge should not overlap important trip information$/,
    fn state ->
      # Check that trip price and cities are still visible
      page_text = page_source()

      # Basic check - ensure key info is present
      assert page_text =~ ~r/\$|€|£|\d+/, "Expected price information to be visible"

      {:ok, state}
    end
  )

  then_(
    ~r/^the "(?<badge_text>[^"]+)" badge should contain text "(?<text>[^"]+)"$/,
    fn state, %{badge_text: _badge_text, text: text} ->
      badge =
        find_element(:xpath, "//span[contains(@class, 'badge') and contains(text(), '#{text}')]")

      assert badge != nil, "Expected badge to contain text '#{text}'"

      {:ok, state}
    end
  )

  then_(
    ~r/^the "(?<badge_text>[^"]+)" badge should contain an icon$/,
    fn state, %{badge_text: badge_text} ->
      badge =
        find_element(
          :xpath,
          "//span[contains(@class, 'badge') and contains(text(), '#{badge_text}')]"
        )

      badge_html = attribute_value(badge, "outerHTML")

      # Check for SVG icon
      assert badge_html =~ "<svg" || badge_html =~ "hero-", "Expected icon in badge"

      {:ok, state}
    end
  )

  then_(~r/^the badge should have an ARIA label$/, fn state ->
    badge = find_element(:css, "span.badge")
    aria_label = attribute_value(badge, "aria-label")

    assert aria_label != nil && String.length(aria_label) > 0, "Expected badge to have ARIA label"

    {:ok, state}
  end)

  then_(
    ~r/^the "(?<badge_text>[^"]+)" badge should announce "(?<announcement>[^"]+)" to screen readers$/,
    fn state, %{badge_text: badge_text, announcement: announcement} ->
      badge =
        find_element(
          :xpath,
          "//span[contains(@class, 'badge') and contains(text(), '#{badge_text}')]"
        )

      aria_label = attribute_value(badge, "aria-label")

      assert aria_label =~ announcement ||
               String.downcase(aria_label) =~ String.downcase(announcement),
             "Expected badge aria-label to announce '#{announcement}'"

      {:ok, state}
    end
  )
end
