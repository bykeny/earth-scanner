defmodule PurchaseTicketSteps do
  use WhiteBread.Context
  use Hound.Helpers

  alias Earthscanner.Repo
  alias Earthscanner.Accounts
  alias Earthscanner.Trips
  alias Earthscanner.Bookings
  alias Earthscanner.Accounts.User
  alias Earthscanner.Trips.Trip
  alias Earthscanner.Bookings.Booking

  feature_starting_state fn _ ->
    Hound.start_session()
    %{user: nil, trip: nil}
  end

  scenario_starting_state fn _state ->
    Hound.start_session()
    Ecto.Adapters.SQL.Sandbox.checkout(Repo)
    Ecto.Adapters.SQL.Sandbox.mode(Repo, {:shared, self()})

    # Clean database before each scenario
    Repo.delete_all(Booking)
    Repo.delete_all(Trip)
    Repo.delete_all(User)

    %{}
  end

  scenario_finalize fn _status, _state ->
    Hound.end_session()
  end

  given_ ~r/^a trip exists with (?<tickets>\d+) available tickets owned by "(?<owner>[^"]+)"$/, fn state, %{tickets: tickets, owner: owner} ->
    admin_user = Repo.get_by(User, username: owner)

    departure = DateTime.utc_now() |> DateTime.add(7, :day) |> DateTime.truncate(:second)
    arrival = DateTime.add(departure, 5, :hour) |> DateTime.truncate(:second)

    {:ok, trip} = Trips.create_trip(%{
      transportation_mean: "plane",
      source_city: "New York",
      destination_city: "Los Angeles",
      departure_time: departure,
      arrival_time: arrival,
      price: Decimal.new("299.99"),
      co2_pollution: Decimal.new("120.5"),
      trip_dates: [Date.utc_today() |> Date.add(7), Date.utc_today() |> Date.add(8)],
      available_tickets: String.to_integer(tickets),
      admin_id: admin_user.id
    })

    {:ok, Map.put(state, :trip, trip)}
  end

  when_ ~r/^I click "Purchase Ticket"$/, fn state ->
    click({:xpath, "//a[contains(text(), 'Purchase Ticket')]"})
    {:ok, state}
  end

  then_ ~r/^I should see "Ticket purchased successfully!"$/, fn state ->
    assert visible_page_text() =~ "Ticket purchased successfully!"
    {:ok, state}
  end

  then_ ~r/^the trip should have (?<count>\d+) available tickets$/, fn state, %{count: count} ->
    expected_count = String.to_integer(count)
    trip = state[:trip]
    updated_trip = Trips.get_trip!(trip.id)
    assert updated_trip.available_tickets == expected_count
    {:ok, state}
  end

  then_ ~r/^I should see "Ticket Purchased"$/, fn state ->
    assert visible_page_text() =~ "Ticket Purchased"
    {:ok, state}
  end

  then_ ~r/^I should not see "Purchase Ticket" button$/, fn state ->
    refute visible_page_text() =~ "Purchase Ticket"
    {:ok, state}
  end

  then_ ~r/^I should see "Purchase Ticket" button$/, fn state ->
    assert visible_page_text() =~ "Purchase Ticket"
    {:ok, state}
  end

  then_ ~r/^the button should be enabled$/, fn state ->
    button = find_element(:xpath, "//a[contains(text(), 'Purchase Ticket')]")
    assert attribute_value(button, "class") != "btn-disabled"
    {:ok, state}
  end

  given_ ~r/^the trip is sold out$/, fn state ->
    trip = state[:trip]
    {:ok, updated_trip} = Trips.update_trip(trip, %{available_tickets: 0})
    {:ok, Map.put(state, :trip, updated_trip)}
  end

  then_ ~r/^I should see "Sold Out"$/, fn state ->
    assert visible_page_text() =~ "Sold Out"
    {:ok, state}
  end

  then_ ~r/^I should see "Admin accounts cannot purchase tickets"$/, fn state ->
    assert visible_page_text() =~ "Admin accounts cannot purchase tickets"
    {:ok, state}
  end

  then_ ~r/^I should see "Login to Purchase"$/, fn state ->
    assert visible_page_text() =~ "Login to Purchase"
    {:ok, state}
  end

  then_ ~r/^I should see "(?<count>\d+) tickets available"$/, fn state, %{count: count} ->
    assert visible_page_text() =~ "#{count} tickets available"
    {:ok, state}
  end

  given_ ~r/^I have already purchased a ticket for the trip$/, fn state ->
    user = Repo.get_by(User, username: "regular_user")
    trip = state[:trip]

    {:ok, _booking} = %Booking{}
    |> Booking.changeset(%{
      user_id: user.id,
      trip_id: trip.id,
      purchased_at: DateTime.utc_now() |> DateTime.truncate(:second),
      status: "confirmed"
    })
    |> Repo.insert()

    {:ok, state}
  end

  then_ ~r/^I should see "You have already purchased a ticket for this trip"$/, fn state ->
    assert visible_page_text() =~ "You have already purchased"
    {:ok, state}
  end

  then_ ~r/^the trip should be added to my future purchased trips$/, fn state ->
    user = Repo.get_by(User, username: "regular_user")
    trip = state[:trip]

    future_bookings = Bookings.list_future_purchased_trips(user.id)
    trip_ids = Enum.map(future_bookings, & &1.trip_id)
    assert trip.id in trip_ids
    {:ok, state}
  end

  given_ ~r/^the trip has (?<count>\d+) available ticket$/, fn state, %{count: count} ->
    trip = state[:trip]
    {:ok, updated_trip} = Trips.update_trip(trip, %{available_tickets: String.to_integer(count)})
    {:ok, Map.put(state, :trip, updated_trip)}
  end

  then_ ~r/^I should have a confirmed booking for the trip$/, fn state ->
    user = Repo.get_by(User, username: "regular_user")
    trip = state[:trip]

    booking = Bookings.get_booking_by_user_and_trip(user.id, trip.id)
    assert booking != nil
    assert booking.status == "confirmed"
    {:ok, state}
  end

  given_ ~r/^another user is also trying to purchase the last ticket$/, fn state ->
    # This is a setup step for concurrent purchase scenarios
    {:ok, state}
  end

  when_ ~r/^the other user purchases first$/, fn state ->
    # Simulate another user purchasing the ticket
    other_user = %User{}
    |> User.changeset(%{
      username: "other_user",
      password: "password123",
      email: "other@example.com",
      phone: "+1234567890",
      role: "regular"
    })
    |> Repo.insert!()

    trip = state[:trip]
    Bookings.purchase_ticket(other_user, trip)
    {:ok, state}
  end

  then_ ~r/^I should see "Sorry, this trip is sold out"$/, fn state ->
    assert visible_page_text() =~ "Sorry, this trip is sold out"
    {:ok, state}
  end

  then_ ~r/^I should be on the trip details page$/, fn state ->
    trip = state[:trip]
    assert current_url() =~ "/trips/#{trip.id}"
    {:ok, state}
  end

  given_ ~r/^I am not logged in$/, fn state ->
    # Ensure no user is logged in by visiting logout
    navigate_to("http://localhost:4000/logout")
    {:ok, state}
  end

  when_ ~r/^I try to purchase a ticket directly$/, fn state ->
    trip = state[:trip]
    navigate_to("http://localhost:4000/trips/#{trip.id}/purchase")
    {:ok, state}
  end

  then_ ~r/^I should be redirected to the login page$/, fn state ->
    assert current_url() =~ "/login"
    {:ok, state}
  end

  then_ ~r/^I should see "You must be logged in as a regular user to purchase tickets"$/, fn state ->
    assert visible_page_text() =~ "You must be logged in as a regular user to purchase tickets"
    {:ok, state}
  end
end
