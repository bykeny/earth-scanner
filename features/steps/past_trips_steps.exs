defmodule Steps.PastTripsSteps do
  @moduledoc """
  BDD steps for viewing past trips (FR-08).
  """

  use WhiteBread.Context
  use Hound.Helpers

  alias Earthscanner.{Accounts, Bookings, Repo, Trips}
  alias Earthscanner.Accounts.User
  alias Earthscanner.Trips.Trip
  alias Earthscanner.Bookings.Booking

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
        username: "user_#{System.unique_integer([:positive])}",
        password: password,
        email: "user_#{System.unique_integer([:positive])}@example.com",
        phone: "+1234567890",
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

  given_ ~r/^I have a confirmed past booking from "(?<source>[^"]+)" to "(?<destination>[^"]+)" (?<days>\\d+) days ago$/,
         fn state, %{source: source, destination: destination, days: days} ->
           {:ok, state} =
             create_booking_for_current_user(state, source, destination, -String.to_integer(days))

           {:ok, state}
         end

  given_ ~r/^I have a confirmed future booking from "(?<source>[^"]+)" to "(?<destination>[^"]+)" (?<days>\\d+) day[s]? from now$/,
         fn state, %{source: source, destination: destination, days: days} ->
           {:ok, state} =
             create_booking_for_current_user(state, source, destination, String.to_integer(days))

           {:ok, state}
         end

  given_ ~r/^another user has a confirmed past booking from "(?<source>[^"]+)" to "(?<destination>[^"]+)" (?<days>\\d+) days ago$/,
         fn state, %{source: source, destination: destination, days: days} ->
           {:ok, other_user} =
             Accounts.create_user(%{
               username: "other_user_#{System.unique_integer([:positive])}",
               password: "SecurePass123!",
               email: "other_#{System.unique_integer([:positive])}@example.com",
               phone: "+10987654321",
               role: "regular"
             })

           {:ok, _state} =
             create_booking_for_user(
               state,
               other_user,
               source,
               destination,
               -String.to_integer(days)
             )

           {:ok, state}
         end

  given_ ~r/^I have no past bookings$/, fn state ->
    Repo.delete_all(Booking)
    {:ok, state}
  end

  #
  # When steps
  #

  when_ ~r/^I visit the past trips page$/, fn state ->
    navigate_to("http://localhost:4002/past-trips")
    :timer.sleep(200)
    {:ok, state}
  end

  #
  # Then steps
  #

  then_ ~r/^I should see "(?<first>[^"]+)" before "(?<second>[^"]+)" in my past trips$/, fn state,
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
           "Expected '#{first}' to appear before '#{second}', but order was reversed"

    {:ok, state}
  end

  then_ ~r/^I should see the departure dates for my past trips$/, fn state ->
    page = page_source()
    assert String.contains?(page, "Date:"), "Expected to see a departure date for past trips"
    {:ok, state}
  end

  then_ ~r/^I should see the transport types for my past trips$/, fn state ->
    page = page_source()
    assert String.contains?(page, "Transport:"), "Expected to see transport types listed"
    {:ok, state}
  end

  then_ ~r/^I should see "No past trips"$/, fn state ->
    assert visible_page_text() =~ "No past trips"
    {:ok, state}
  end

  then_ ~r/^I should see the trip "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state,
                                                                                      %{
                                                                                        source: source,
                                                                                        destination: destination
                                                                                      } ->
    page = visible_page_text()
    assert page =~ source && page =~ destination,
           "Expected to see trip #{source} to #{destination}"

    {:ok, state}
  end

  then_ ~r/^I should not see the trip "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/,
         fn state, %{source: source, destination: destination} ->
           page = visible_page_text()
           refute page =~ source || page =~ destination,
                  "Did not expect to see trip #{source} to #{destination}"

           {:ok, state}
         end

  #
  # Helpers
  #

  defp create_booking_for_current_user(state, source, destination, day_offset) do
    user = Map.fetch!(state, :current_user)
    create_booking_for_user(state, user, source, destination, day_offset)
  end

  defp create_booking_for_user(state, user, source, destination, day_offset) do
    admin = Map.get(state, :admin) || create_admin()
    {:ok, trip} = build_trip(admin, source, destination, day_offset)

    {:ok, booking} =
      Bookings.create_booking(%{
        user_id: user.id,
        trip_id: trip.id,
        status: "confirmed",
        purchased_at: DateTime.utc_now() |> DateTime.truncate(:second)
      })

    updated_state = Map.put(state, :admin, admin)
    {:ok, Map.put(updated_state, :last_booking, booking)}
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
      price: Decimal.new("49.99"),
      co2_pollution: Decimal.new("10.5"),
      trip_dates: [departure |> DateTime.to_date()],
      available_tickets: 25,
      admin_id: admin.id
    })
  end

  defp create_admin do
    {:ok, admin} =
      Accounts.create_user(%{
        username: "admin_#{System.unique_integer([:positive])}",
        password: "SecurePass123!",
        email: "admin_#{System.unique_integer([:positive])}@example.com",
        phone: "+19876543210",
        role: "admin"
      })

    admin
  end
end
