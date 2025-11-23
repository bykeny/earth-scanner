defmodule Steps.UpcomingTripsSteps do
  @moduledoc """
  BDD steps for upcoming trips (regular user).
  """

  use WhiteBread.Context
  use Hound.Helpers

  alias Earthscanner.{Accounts, Bookings, Repo, Trips}
  alias Earthscanner.Accounts.User
  alias Earthscanner.Bookings.Booking
  alias Earthscanner.Trips.Trip

  feature_starting_state fn _state ->
    Hound.start_session()
    :ok = Ecto.Adapters.SQL.Sandbox.checkout(Repo)
    Ecto.Adapters.SQL.Sandbox.mode(Repo, {:shared, self()})
    %{}
  end

  scenario_finalize_state fn _state ->
    Hound.end_session()
    :ok
  end

  #
  # Background
  #

  given_ ~r/^the database is clean$/, fn state ->
    Repo.delete_all(Booking)
    Repo.delete_all(Trip)
    Repo.delete_all(User)
    {:ok, state}
  end

  given_ ~r/^I am logged in as a regular user$/, fn state ->
    password = "SecurePass123!"

    {:ok, user} =
      Accounts.create_user(%{
        username: "up_user_#{System.unique_integer([:positive])}",
        password: password,
        email: "up_user_#{System.unique_integer([:positive])}@example.com",
        phone: "+33333333333",
        role: "regular"
      })

    navigate_to("http://localhost:4002/login")
    fill_field({:id, "session_username"}, user.username)
    fill_field({:id, "session_password"}, password)
    submit_element({:id, "login-form"})
    :timer.sleep(300)

    {:ok, Map.put(state, :current_user, user)}
  end

  #
  # Given steps
  #

  given_ ~r/^I have a confirmed future booking from "(?<source>[^"]+)" to "(?<destination>[^"]+)" (?<days>\\d+) day[s]? from now$/,
         fn state, %{source: source, destination: destination, days: days} ->
           {:ok, state} =
             create_booking_for_current_user(state, source, destination, String.to_integer(days))

           {:ok, state}
         end

  given_ ~r/^I have no upcoming bookings$/, fn state ->
    Repo.delete_all(Booking)
    {:ok, state}
  end

  #
  # When steps
  #

  when_ ~r/^I visit the upcoming trips page$/, fn state ->
    navigate_to("http://localhost:4002/upcoming-trips")
    :timer.sleep(200)
    {:ok, state}
  end

  #
  # Then steps
  #

  then_ ~r/^I should see "(?<first>[^"]+)" before "(?<second>[^"]+)" in my upcoming trips$/, fn state,
                                                                                                %{
                                                                                                  first: first,
                                                                                                  second: second
                                                                                                } ->
    page = page_source()
    first_index = String.index(page, first)
    second_index = String.index(page, second)

    assert first_index && second_index,
           "Expected to find both '#{first}' and '#{second}' in page content"

    assert first_index < second_index,
           "Expected '#{first}' to appear before '#{second}'"

    {:ok, state}
  end

  then_ ~r/^I should see the transport types for my upcoming trips$/, fn state ->
    page = page_source()
    assert String.contains?(page, "Train") || String.contains?(page, "Bus") || String.contains?(page, "Plane")
    {:ok, state}
  end

  then_ ~r/^I should see the prices for my upcoming trips$/, fn state ->
    page = page_source()
    assert String.contains?(page, "€"), "Expected to see prices"
    {:ok, state}
  end

  then_ ~r/^I should see a return ticket button for "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/,
         fn state, %{source: source, destination: destination} ->
           page = page_source()
           assert page =~ "Return Ticket", "Expected return ticket button text"
           assert page =~ source
           assert page =~ destination
           {:ok, state}
         end

  then_ ~r/^I should see "No upcoming trips"$/, fn state ->
    assert visible_page_text() =~ "No upcoming trips"
    {:ok, state}
  end

  #
  # Helpers
  #

  defp create_booking_for_current_user(state, source, destination, day_offset) do
    user = Map.fetch!(state, :current_user)
    admin = Map.get(state, :admin) || create_admin()
    {:ok, trip} = build_trip(admin, source, destination, day_offset)

    {:ok, booking} =
      Bookings.create_booking(%{
        user_id: user.id,
        trip_id: trip.id,
        status: "confirmed",
        purchased_at: DateTime.utc_now() |> DateTime.truncate(:second)
      })

    new_state =
      state
      |> Map.put(:admin, admin)
      |> Map.put(:last_booking, booking)

    {:ok, new_state}
  end

  defp build_trip(admin, source, destination, day_offset) do
    departure =
      DateTime.utc_now()
      |> DateTime.add(day_offset * 86_400, :second)
      |> DateTime.truncate(:second)

    arrival =
      departure
      |> DateTime.add(7_200, :second)
      |> DateTime.truncate(:second)

    Trips.create_trip(%{
      picture: "/uploads/trips/test.jpg",
      transportation_mean: "train",
      source_city: source,
      destination_city: destination,
      departure_time: departure,
      arrival_time: arrival,
      price: Decimal.new("59.99"),
      co2_pollution: Decimal.new("9.5"),
      trip_dates: [departure |> DateTime.to_date()],
      available_tickets: 25,
      admin_id: admin.id
    })
  end

  defp create_admin do
    {:ok, admin} =
      Accounts.create_user(%{
        username: "up_admin_#{System.unique_integer([:positive])}",
        password: "SecurePass123!",
        email: "up_admin_#{System.unique_integer([:positive])}@example.com",
        phone: "+44444444444",
        role: "admin"
      })

    admin
  end
end
