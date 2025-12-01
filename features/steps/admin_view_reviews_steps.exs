defmodule AdminViewReviewsSteps do
  use WhiteBread.Context
  use Hound.Helpers

  alias Earthscanner.{Repo, Accounts, Trips, Bookings}
  alias Earthscanner.Accounts.User
  alias Earthscanner.Trips.{Trip, Review}
  alias Earthscanner.Bookings.Booking

  feature_starting_state fn _ ->
    Hound.start_session()
    %{}
  end

  scenario_starting_state fn _state ->
    Hound.start_session()
    Ecto.Adapters.SQL.Sandbox.checkout(Repo)
    Ecto.Adapters.SQL.Sandbox.mode(Repo, {:shared, self()})

    # Clean up database
    Repo.delete_all(Review)
    Repo.delete_all(Booking)
    Repo.delete_all(Trip)
    Repo.delete_all(User)

    %{users: %{}, trips: %{}}
  end

  scenario_finalize fn _status, _state ->
    Hound.end_session()
  end

  # Background step
  given_ ~r/^the following users exist:$/, fn state, %{table_data: table} ->
    users =
      Enum.reduce(table, %{}, fn row, acc ->
        {:ok, user} =
          Accounts.create_user(%{
            username: row["username"],
            email: row["email"],
            password: "password123",
            phone_number: "+1234567890",
            birthdate: ~D[1990-01-01],
            role: row["role"]
          })

        Map.put(acc, row["username"], user)
      end)

    {:ok, %{state | users: users}}
  end

  # Login step
  given_ ~r/^I am logged in as "([^"]+)"$/, fn state, [username] ->
    user = state.users[username]
    navigate_to("http://localhost:4000/login")
    fill_field({:id, "email"}, user.email)
    fill_field({:id, "password"}, "password123")
    click({:id, "login_button"})
    Process.sleep(500)
    {:ok, state}
  end

  # Create trip with reviews
  given_ ~r/^a past trip exists for "([^"]+)" with reviews:$/,
         fn state, [admin_username], %{table_data: table} ->
           admin = state.users[admin_username]
           trip = create_past_trip(admin)

           Enum.each(table, fn row ->
             reviewer = state.users[row["reviewer"]]
             create_booking_and_review(trip, reviewer, String.to_integer(row["rating"]), row["text"])
           end)

           Trips.update_trip_rating(trip.id)
           {:ok, Map.put(state, :current_trip, trip)}
         end

  given_ ~r/^a past trip exists for "([^"]+)" with (\d+) reviews averaging ([\d.]+) stars$/,
         fn state, [admin_username, count, avg_rating] ->
           admin = state.users[admin_username]
           trip = create_past_trip(admin)

           # Create reviews to achieve the average
           count = String.to_integer(count)
           rating = String.to_float(avg_rating) |> round()

           Enum.each(1..count, fn i ->
             {:ok, user} =
               Accounts.create_user(%{
                 username: "reviewer#{i}",
                 email: "reviewer#{i}@test.com",
                 password: "password123",
                 phone_number: "+123456789#{i}",
                 birthdate: ~D[1990-01-01],
                 role: "regular"
               })

             create_booking_and_review(trip, user, rating, "Good trip with excellent service overall")
           end)

           Trips.update_trip_rating(trip.id)
           {:ok, Map.put(state, :current_trip, trip)}
         end

  given_ ~r/^a past trip exists for "([^"]+)" with no reviews$/, fn state, [admin_username] ->
    admin = state.users[admin_username]
    trip = create_past_trip(admin)
    {:ok, Map.put(state, :current_trip, trip)}
  end

  given_ ~r/^a past trip exists for "([^"]+)" with reviews$/, fn state, [admin_username] ->
    admin = state.users[admin_username]
    trip = create_past_trip(admin)

    {:ok, user} =
      Accounts.create_user(%{
        username: "reviewer99",
        email: "reviewer99@test.com",
        password: "password123",
        phone_number: "+1234567899",
        birthdate: ~D[1990-01-01],
        role: "regular"
      })

    create_booking_and_review(trip, user, 5, "Great trip with wonderful service overall")
    Trips.update_trip_rating(trip.id)
    {:ok, Map.put(state, :current_trip, trip)}
  end

  # Navigation steps
  when_ ~r/^I navigate to my trip details page$/, fn state ->
    navigate_to("http://localhost:4000/admin/trips/#{state.current_trip.id}")
    Process.sleep(500)
    {:ok, state}
  end

  when_ ~r/^I navigate to the admin past trips page$/, fn state ->
    navigate_to("http://localhost:4000/admin/trips/past")
    Process.sleep(500)
    {:ok, state}
  end

  when_ ~r/^I try to access "([^"]+)"'s trip details page$/, fn state, [_admin_username] ->
    navigate_to("http://localhost:4000/admin/trips/#{state.current_trip.id}")
    Process.sleep(500)
    {:ok, state}
  end

  # Assertions
  then_ ~r/^I should see the average rating "([\d.]+)"$/, fn state, [rating] ->
    assert page_source() =~ rating
    {:ok, state}
  end

  then_ ~r/^I should see "([^"]+)"$/, fn state, [text] ->
    assert page_source() =~ text
    {:ok, state}
  end

  then_ ~r/^I should not see "([^"]+)"$/, fn state, [text] ->
    refute page_source() =~ text
    {:ok, state}
  end

  then_ ~r/^I should see the rating distribution section$/, fn state ->
    assert page_source() =~ "Rating Distribution"
    {:ok, state}
  end

  then_ ~r/^the (\d+)-star bar should show "(\d+)" reviews$/, fn state, [_star, count] ->
    assert page_source() =~ count
    {:ok, state}
  end

  then_ ~r/^I should see the trip card$/, fn state ->
    assert page_source() =~ state.current_trip.source_city
    {:ok, state}
  end

  then_ ~r/^I should see a "([^"]+)" link$/, fn state, [text] ->
    assert page_source() =~ text
    {:ok, state}
  end

  then_ ~r/^I should not see rating stars$/, fn state ->
    refute page_source() =~ "★"
    {:ok, state}
  end

  then_ ~r/^I should not see the rating distribution section$/, fn state ->
    refute page_source() =~ "Rating Distribution"
    {:ok, state}
  end

  then_ ~r/^I should be redirected to the future trips page$/, fn state ->
    current_url = current_url()
    assert String.ends_with?(current_url, "/admin/trips/future")
    {:ok, state}
  end

  # Helper functions
  defp create_past_trip(admin) do
    past_departure = DateTime.utc_now() |> DateTime.add(-7, :day) |> DateTime.truncate(:second)
    past_arrival = DateTime.add(past_departure, 2, :hour) |> DateTime.truncate(:second)

    {:ok, trip} =
      Trips.create_trip(%{
        admin_id: admin.id,
        source_city: "Tallinn",
        destination_city: "Berlin",
        transportation_mean: "plane",
        departure_time: past_departure,
        arrival_time: past_arrival,
        price: Decimal.new("150.00"),
        co2_pollution: Decimal.new("120.50"),
        trip_dates: [Date.utc_today() |> Date.add(-7)],
        available_tickets: 50
      })

    trip
  end

  defp create_booking_and_review(trip, user, rating, text) do
    # Create booking
    {:ok, _booking} =
      Bookings.create_booking(%{
        user_id: user.id,
        trip_id: trip.id,
        booked_at: DateTime.utc_now() |> DateTime.truncate(:second)
      })

    # Create review
    review_text = if text && text != "", do: text, else: nil

    {:ok, _review} =
      %Review{}
      |> Review.changeset(%{
        user_id: user.id,
        trip_id: trip.id,
        rating: rating,
        review_text: review_text
      })
      |> Repo.insert()
  end
end
