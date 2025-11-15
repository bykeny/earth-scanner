defmodule AdminDeleteTripSteps do
  use WhiteBread.Context
  use Hound.Helpers
  alias Earthscanner.Repo
  alias Earthscanner.Accounts
  alias Earthscanner.Trips
  alias Earthscanner.Trips.Trip

  feature_starting_state fn _ ->
    Hound.start_session()
    %{user: nil, trip: nil}
  end

  scenario_starting_state fn _state ->
    Hound.start_session()
    Ecto.Adapters.SQL.Sandbox.checkout(Repo)
    Ecto.Adapters.SQL.Sandbox.mode(Repo, {:shared, self()})

    # Clean database before each scenario
    Repo.delete_all(Trip)
    Repo.delete_all(Earthscanner.Accounts.User)

    %{}
  end

  scenario_finalize fn _status, _state ->
    Hound.end_session()
  end

  given_ ~r/^I am logged in as an admin$/, fn state ->
    # Create admin user
    {:ok, admin} = Accounts.create_user(%{
      username: "admin_user",
      password: "admin_password",
      email: "admin@example.com",
      phone: "+1234567890",
      role: "admin"
    })

    # Login
    navigate_to("/login")
    fill_field({:id, "session_username"}, "admin_user")
    fill_field({:id, "session_password"}, "admin_password")
    find_element(:id, "login-form") |> submit_element()

    # Wait for login to complete
    :timer.sleep(1000)

    {:ok, Map.put(state, :user, admin)}
  end

  given_ ~r/^there is a future trip created by me$/, fn state ->
    admin = state[:user]

    # Create a future trip
    departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)
    arrival = DateTime.add(departure, 2, :hour) |> DateTime.truncate(:second)

    {:ok, trip} = Trips.create_trip(%{
      transportation_mean: "plane",
      source_city: "Madrid",
      destination_city: "Paris",
      departure_time: departure,
      arrival_time: arrival,
      price: Decimal.new("150.00"),
      co2_pollution: Decimal.new("200.00"),
      trip_dates: [Date.utc_today() |> Date.add(1)],
      available_tickets: 100,
      admin_id: admin.id
    })

    {:ok, Map.put(state, :trip, trip)}
  end

  given_ ~r/^there is a past trip created by me$/, fn state ->
    admin = state[:user]

    # Create a past trip
    departure = DateTime.utc_now() |> DateTime.add(-24, :hour) |> DateTime.truncate(:second)
    arrival = DateTime.add(departure, 2, :hour) |> DateTime.truncate(:second)

    {:ok, trip} = Trips.create_trip(%{
      transportation_mean: "plane",
      source_city: "Madrid",
      destination_city: "Paris",
      departure_time: departure,
      arrival_time: arrival,
      price: Decimal.new("150.00"),
      co2_pollution: Decimal.new("200.00"),
      trip_dates: [Date.utc_today() |> Date.add(-1)],
      available_tickets: 100,
      admin_id: admin.id
    })

    {:ok, Map.put(state, :past_trip, trip)}
  end

  given_ ~r/^there is a future trip created by another admin$/, fn state ->
    # Create another admin
    {:ok, other_admin} = Accounts.create_user(%{
      username: "other_admin",
      password: "admin_password",
      email: "other_admin@example.com",
      phone: "+1234567890",
      role: "admin"
    })

    # Create a future trip for the other admin
    departure = DateTime.utc_now() |> DateTime.add(24, :hour) |> DateTime.truncate(:second)
    arrival = DateTime.add(departure, 2, :hour) |> DateTime.truncate(:second)

    {:ok, trip} = Trips.create_trip(%{
      transportation_mean: "plane",
      source_city: "London",
      destination_city: "Berlin",
      departure_time: departure,
      arrival_time: arrival,
      price: Decimal.new("120.00"),
      co2_pollution: Decimal.new("180.00"),
      trip_dates: [Date.utc_today() |> Date.add(1)],
      available_tickets: 80,
      admin_id: other_admin.id
    })

    {:ok, Map.put(state, :other_trip, trip)}
  end

  when_ ~r/^I visit the future trips page$/, fn state ->
    navigate_to("/admin/trips/future")
    :timer.sleep(500)
    {:ok, state}
  end

  when_ ~r/^I click the "Delete" button for the future trip$/, fn state ->
    trip = state[:trip]

    # Find the delete button for this specific trip and click it
    # The button uses onclick="openDeleteModal('#{trip.id}', '#{trip.source_city} → #{trip.destination_city}')"
    # So we need to find the button and click it
    delete_button = find_element(:xpath, "//button[contains(@onclick, 'openDeleteModal(#{trip.id}')]")
    click(delete_button)

    {:ok, state}
  end

  when_ ~r/^I confirm the deletion in the modal$/, fn state ->
    # Wait for modal to appear
    :timer.sleep(500)

    # Click the confirm delete button in the modal
    confirm_button = find_element(:id, "confirm-delete")
    click(confirm_button)

    # Wait for deletion to complete
    :timer.sleep(1000)

    {:ok, state}
  end

  then_ ~r/^I should see a success message "Trip deleted successfully\."$/, fn state ->
    assert visible_page_text() =~ "Trip deleted successfully."
    {:ok, state}
  end

  then_ ~r/^the trip should no longer appear in the future trips list$/, fn state ->
    trip = state[:trip]
    refute visible_page_text() =~ trip.source_city
    refute visible_page_text() =~ trip.destination_city
    {:ok, state}
  end

  then_ ~r/^I should see a confirmation modal with the message "Are you sure you want to delete this trip\?"$/, fn state ->
    # Check if modal is visible
    modal = find_element(:id, "delete-modal")
    assert element_displayed?(modal)

    # Check modal content
    assert visible_page_text() =~ "Are you sure you want to delete this trip?"
    {:ok, state}
  end

  then_ ~r/^I should see "Cancel" and "Delete" buttons in the modal$/, fn state ->
    assert visible_page_text() =~ "Cancel"
    assert visible_page_text() =~ "Delete"
    {:ok, state}
  end

  then_ ~r/^I should not see a "Delete" button for the past trip$/, fn state ->
    past_trip = state[:past_trip]
    # Check that no delete button exists for this trip
    refute element?(:id, "delete-button-#{past_trip.id}")
    {:ok, state}
  end

  then_ ~r/^I should not see the other admin's trip in the list$/, fn state ->
    other_trip = state[:other_trip]
    refute visible_page_text() =~ other_trip.source_city
    refute visible_page_text() =~ other_trip.destination_city
    {:ok, state}
  end
end
