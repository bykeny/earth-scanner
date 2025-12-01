defmodule WhiteBreadContext do
  use WhiteBread.Context
  use Hound.Helpers

  alias Earthscanner.Repo
  alias Earthscanner.Accounts
  alias Earthscanner.Accounts.User
  alias Earthscanner.Trips
  alias Earthscanner.Trips.Trip
  import Ecto.Query

  import_steps_from AdminCreateTripSteps
  import_steps_from Steps.AccountDeletionSteps
  import_steps_from AdminViewReviewsSteps

  feature_starting_state fn _state ->
    Hound.start_session()
    %{}
  end

  scenario_finalize_state fn _state ->
    Hound.end_session()
    :ok
  end

  # Trip Details Feature Steps
  given_ ~r/^a trip exists with all details owned by "(?<owner>[^"]+)"$/, fn state, %{owner: owner} ->
    user = Repo.get_by(User, username: owner)

    {:ok, trip} = Trips.create_trip(%{
      picture: "/uploads/test_trip.jpg",
      transportation_mean: "plane",
      source_city: "New York",
      destination_city: "Los Angeles",
      departure_time: DateTime.utc_now() |> DateTime.add(7, :day) |> DateTime.truncate(:second),
      arrival_time: DateTime.utc_now() |> DateTime.add(7, :day) |> DateTime.add(5, :hour) |> DateTime.truncate(:second),
      price: Decimal.new("299.99"),
      co2_pollution: Decimal.new("120.5"),
      trip_dates: [Date.utc_today() |> Date.add(7), Date.utc_today() |> Date.add(8)],
      available_tickets: 50,
      admin_id: user.id
    })

    {:ok, Map.put(state, :trip, trip)}
  end

  given_ ~r/^I am on the trip details page$/, fn state ->
    trip = state[:trip]
    navigate_to("http://localhost:4000/trips/#{trip.id}")
    {:ok, state}
  end

  given_ ~r/^the trip is sold out$/, fn state ->
    trip = state[:trip]
    Trips.update_trip(trip, %{available_tickets: 0})
    {:ok, Map.put(state, :trip, Trips.get_trip!(trip.id))}
  end

  given_ ~r/^I visit a non-existent trip page$/, fn state ->
    navigate_to("http://localhost:4000/trips/99999")
    {:ok, state}
  end

  then_ ~r/^I should see the trip source city "(?<city>[^"]+)"$/, fn state, %{city: city} ->
    page_text = visible_page_text()
    assert page_text =~ city, "Expected to see source city '#{city}' on page"
    {:ok, state}
  end

  then_ ~r/^I should see the trip destination city "(?<city>[^"]+)"$/, fn state, %{city: city} ->
    page_text = visible_page_text()
    assert page_text =~ city, "Expected to see destination city '#{city}' on page"
    {:ok, state}
  end

  then_ ~r/^I should see the transportation means "(?<means>[^"]+)"$/, fn state, %{means: means} ->
    page_text = visible_page_text()
    assert page_text =~ String.capitalize(means), "Expected to see transportation means '#{means}' on page"
    {:ok, state}
  end

  then_ ~r/^I should see the trip price "(?<price>[^"]+)"$/, fn state, %{price: price} ->
    page_text = visible_page_text()
    assert page_text =~ price, "Expected to see price '#{price}' on page"
    {:ok, state}
  end

  then_ ~r/^I should see the CO2 pollution level$/, fn state ->
    page_text = visible_page_text()
    assert page_text =~ "CO₂ Pollution" or page_text =~ "Environmental Impact", "Expected to see CO2 pollution information"
    {:ok, state}
  end

  then_ ~r/^I should see the available tickets count$/, fn state ->
    page_text = visible_page_text()
    assert page_text =~ "tickets available" or page_text =~ "Sold Out", "Expected to see ticket availability"
    {:ok, state}
  end

  then_ ~r/^I should see the trip schedule$/, fn state ->
    page_text = visible_page_text()
    assert page_text =~ "Trip Schedule" or page_text =~ "Operating Days", "Expected to see trip schedule"
    {:ok, state}
  end

  then_ ~r/^I should see the recommendations section$/, fn state ->
    page_text = visible_page_text()
    assert page_text =~ "Recommended for You", "Expected to see recommendations section"
    {:ok, state}
  end

  then_ ~r/^I should not see the recommendations section$/, fn state ->
    page_text = visible_page_text()
    refute page_text =~ "Recommended for You", "Expected not to see recommendations section"
    {:ok, state}
  end

  then_ ~r/^I should see the trip picture$/, fn state ->
    # Check if image element exists
    images = find_all_elements(:tag, "img")
    assert length(images) > 0, "Expected to see trip picture"
    {:ok, state}
  end

  then_ ~r/^I should see the departure time$/, fn state ->
    page_text = visible_page_text()
    assert page_text =~ "Departure", "Expected to see departure information"
    {:ok, state}
  end

  then_ ~r/^I should see the arrival time$/, fn state ->
    page_text = visible_page_text()
    assert page_text =~ "Arrival", "Expected to see arrival information"
    {:ok, state}
  end

  then_ ~r/^I should see the trip duration$/, fn state ->
    page_text = visible_page_text()
    assert page_text =~ "minutes", "Expected to see trip duration"
    {:ok, state}
  end

  then_ ~r/^I should see the CO2 pollution "(?<pollution>[^"]+)"$/, fn state, %{pollution: pollution} ->
    page_text = visible_page_text()
    assert page_text =~ pollution, "Expected to see CO2 pollution '#{pollution}'"
    {:ok, state}
  end

  then_ ~r/^I should see the pollution level indicator$/, fn state ->
    page_text = visible_page_text()
    pollution_levels = ["Low Impact", "Medium Impact", "High Impact", "Very High Impact"]
    has_indicator = Enum.any?(pollution_levels, &(page_text =~ &1))
    assert has_indicator, "Expected to see pollution level indicator"
    {:ok, state}
  end

  then_ ~r/^I should see the available tickets "(?<text>[^"]+)"$/, fn state, %{text: text} ->
    page_text = visible_page_text()
    assert page_text =~ text, "Expected to see '#{text}'"
    {:ok, state}
  end

  then_ ~r/^I should see the trip dates$/, fn state ->
    page_text = visible_page_text()
    assert page_text =~ "Operating Days" or page_text =~ "Trip Schedule", "Expected to see trip dates"
    {:ok, state}
  end

  when_ ~r/^I click on "Back to Home"$/, fn state ->
    click_element_by_text("Back to Home")
    {:ok, state}
  end

  then_ ~r/^I should be on the trip edit page$/, fn state ->
    current_url = current_url()
    assert current_url =~ ~r/\/admin\/trips\/\d+\/edit$/, "Expected to be on trip edit page"
    {:ok, state}
  end

  when_ ~r/^I confirm the deletion$/, fn state ->
    # Handle JavaScript confirmation dialog
    accept_dialog()
    {:ok, state}
  end

  then_ ~r/^the trip should be deleted$/, fn state ->
    trip = state[:trip]
    deleted_trip = Trips.get_trip(trip.id)
    assert is_nil(deleted_trip), "Expected trip to be deleted"
    {:ok, state}
  end

  then_ ~r/^I should be redirected to the admin trips page$/, fn state ->
    current_url = current_url()
    assert current_url =~ ~r/\/admin\/trips/, "Expected to be on admin trips page"
    {:ok, state}
  end

  then_ ~r/^I should be redirected to the booking page$/, fn state ->
    current_url = current_url()
    assert current_url =~ ~r/\/bookings\/new/, "Expected to be on booking page"
    {:ok, state}
  end

  # Helper function to click elements by text
  defp click_element_by_text(text) do
    try do
      find_element(:link_text, text) |> click()
    rescue
      _ ->
        # If link_text doesn't work, try partial_link_text or xpath
        try do
          find_element(:partial_link_text, text) |> click()
        rescue
          _ ->
            find_element(:xpath, "//*[contains(text(), '#{text}')]") |> click()
        end
    end
  end

  defp accept_dialog do
    try do
      :driver_info
      |> Hound.Session.session_info()
      |> Map.get(:javascript_enabled, false)
      |> case do
        true -> execute_script("window.confirm = function(){ return true; }")
        false -> :ok
      end
    rescue
      _ -> :ok
    end
  end
end
