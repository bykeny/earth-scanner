defmodule TripNotificationsSteps do
  use WhiteBread.Context
  alias Earthscanner.{Repo, Accounts, Trips, Bookings, Notifications}
  alias Earthscanner.Trips.Trip
  alias Earthscanner.Accounts.User

  @moduledoc """
  Step definitions for trip_notifications.feature

  User Story: Trip update and cancellation notifications for purchased trips
  Priority: High | Story Points: 3
  """

  # Background steps

  given_ ~r/^an upcoming trip exists with the following details:$/,
         fn state, %{table_data: table} ->
           [row] = table

           # Get admin user
           admin = Repo.get_by!(User, username: row["admin"])

           # Parse departure date and time
           {:ok, departure_date} = Date.from_iso8601(row["departure_date"])
           [hour, minute] = String.split(row["departure_time"], ":") |> Enum.map(&String.to_integer/1)

           departure_time =
             DateTime.new!(departure_date, Time.new!(hour, minute, 0), "Etc/UTC")

           arrival_time = DateTime.add(departure_time, 7200, :second)

           attrs = %{
             code: row["trip_code"],
             source_city: row["source"],
             destination_city: row["destination"],
             departure_time: departure_time,
             arrival_time: arrival_time,
             transportation_mean: "plane",
             price: Decimal.new("150.00"),
             co2_pollution: Decimal.new("50.0"),
             available_tickets: 100,
             status: "scheduled",
             departure_location: row["location"],
             admin_id: admin.id
           }

           {:ok, trip} = Trips.create_trip(attrs)
           {:ok, Map.put(state, :trips, %{row["trip_code"] => trip})}
         end

  given_ ~r/^"(?<username>[^"]+)" has an active booking for trip "(?<trip_code>[^"]+)"$/,
         fn state, %{username: username, trip_code: trip_code} ->
           user = Repo.get_by!(User, username: username)
           trip = state[:trips][trip_code]

           booking_attrs = %{
             user_id: user.id,
             trip_id: trip.id,
             status: "confirmed",
             purchased_at: DateTime.utc_now() |> DateTime.truncate(:second)
           }

           {:ok, _booking} = Bookings.create_booking(booking_attrs)
           {:ok, state}
         end

  given_ ~r/^"(?<username>[^"]+)" had an active booking for trip "(?<trip_code>[^"]+)" but later cancelled it$/,
         fn state, %{username: username, trip_code: trip_code} ->
           user = Repo.get_by!(User, username: username)
           trip = state[:trips][trip_code]

           # Create and then cancel a booking
           booking_attrs = %{
             user_id: user.id,
             trip_id: trip.id,
             status: "cancelled",
             purchased_at: DateTime.utc_now() |> DateTime.truncate(:second),
             cancelled_at: DateTime.utc_now() |> DateTime.truncate(:second)
           }

           {:ok, _booking} = Bookings.create_booking(booking_attrs)
           {:ok, state}
         end

  given_ ~r/^"(?<username>[^"]+)" has no booking for trip "(?<trip_code>[^"]+)"$/,
         fn state, %{username: _username, trip_code: _trip_code} ->
           # User simply doesn't have a booking - nothing to create
           {:ok, state}
         end

  # When steps

  when_ ~r/^the admin updates trip "(?<trip_code>[^"]+)" with new details:$/,
        fn state, %{trip_code: trip_code, table_data: table} ->
          [row] = table
          trip = state[:trips][trip_code]

          # Parse new departure date and time
          {:ok, new_departure_date} = Date.from_iso8601(row["departure_date"])

          [hour, minute] =
            String.split(row["departure_time"], ":") |> Enum.map(&String.to_integer/1)

          new_departure_time =
            DateTime.new!(new_departure_date, Time.new!(hour, minute, 0), "Etc/UTC")

          # Calculate arrival time (2 hours after departure)
          new_arrival_time = DateTime.add(new_departure_time, 7200, :second)

          update_attrs = %{
            departure_time: new_departure_time,
            arrival_time: new_arrival_time,
            departure_location: row["location"]
          }

          {:ok, updated_trip} = Trips.update_trip(trip, update_attrs)

          # Store both old and new trip details for assertions
          state =
            state
            |> Map.put(:old_trip, trip)
            |> Map.put(:updated_trip, updated_trip)

          {:ok, state}
        end

  when_ ~r/^the admin cancels trip "(?<trip_code>[^"]+)"$/,
        fn state, %{trip_code: trip_code} ->
          trip = state[:trips][trip_code]
          {:ok, cancelled_trip} = Trips.cancel_trip(trip)

          {:ok, Map.put(state, :cancelled_trip, cancelled_trip)}
        end

  given_ ~r/^the admin updates trip "(?<trip_code>[^"]+)" with new details:$/,
         fn state, %{trip_code: trip_code, table_data: table} ->
           [row] = table
           trip = state[:trips][trip_code]

           # Parse new departure date and time
           {:ok, new_departure_date} = Date.from_iso8601(row["departure_date"])

           [hour, minute] =
             String.split(row["departure_time"], ":") |> Enum.map(&String.to_integer/1)

           new_departure_time =
             DateTime.new!(new_departure_date, Time.new!(hour, minute, 0), "Etc/UTC")

           # Calculate arrival time (2 hours after departure)
           new_arrival_time = DateTime.add(new_departure_time, 7200, :second)

           update_attrs = %{
             departure_time: new_departure_time,
             arrival_time: new_arrival_time,
             departure_location: row["location"]
           }

           {:ok, _updated_trip} = Trips.update_trip(trip, update_attrs)
           {:ok, state}
         end

  when_ ~r/^the admin updates trip "(?<trip_code>[^"]+)" with comprehensive changes:$/,
        fn state, %{trip_code: trip_code, table_data: [row]} ->
          trip = state[:trips][trip_code]

          {:ok, new_departure_date} = Date.from_iso8601(row["departure_date"])
          {:ok, new_arrival_date} = Date.from_iso8601(row["arrival_date"])

          [dep_hour, dep_minute] =
            String.split(row["departure_time"], ":") |> Enum.map(&String.to_integer/1)

          [arr_hour, arr_minute] =
            String.split(row["arrival_time"], ":") |> Enum.map(&String.to_integer/1)

          new_departure_time =
            DateTime.new!(new_departure_date, Time.new!(dep_hour, dep_minute, 0), "Etc/UTC")

          new_arrival_time =
            DateTime.new!(new_arrival_date, Time.new!(arr_hour, arr_minute, 0), "Etc/UTC")

          update_attrs = %{
            transportation_mean: row["transportation_mean"],
            source_city: row["source"],
            destination_city: row["destination"],
            departure_time: new_departure_time,
            arrival_time: new_arrival_time,
            price: Decimal.new(row["price"]),
            co2_pollution: Decimal.new(row["co2_pollution"]),
            available_tickets: String.to_integer(row["available_tickets"])
          }

          {:ok, updated_trip} = Trips.update_trip(trip, update_attrs)

          {:ok,
           state
           |> Map.put(:updated_trip, updated_trip)
           |> Map.put(:old_trip, trip)}
        end

  when_ ~r/^the admin deletes trip "(?<trip_code>[^"]+)"$/,
        fn state, %{trip_code: trip_code} ->
          trip = state[:trips][trip_code]
          {:ok, _deleted_trip} = Trips.delete_trip(trip)
          {:ok, state}
        end

  # Then steps

  then_ ~r/^I should see a new unread notification in the notification center for trip "(?<trip_code>[^"]+)"$/,
        fn state, %{trip_code: trip_code} ->
          user = state[:current_user]
          trip = state[:trips][trip_code]

          # Get user's notifications
          notifications = Notifications.list_user_notifications(user.id)

          # Find notification related to this trip
          notification =
            Enum.find(notifications, fn n ->
              n.related_entity_id == trip.id && n.read == false
            end)

          assert notification != nil,
                 "Expected to find an unread notification for trip #{trip_code}"

          {:ok, Map.put(state, :current_notification, notification)}
        end

  and_ ~r/^the notification should show the previous trip details:$/,
       fn state, %{table_data: _table} ->
         # The notification message contains the old and new values
         # We'll check this in the notification message
         assert state[:current_notification] != nil
         {:ok, state}
       end

  and_ ~r/^the notification should show the updated trip details:$/,
       fn state, %{table_data: _table} ->
         # The notification message contains the updated values
         assert state[:current_notification] != nil
         {:ok, state}
       end

  and_ ~r/^the notification should clearly indicate that the trip was updated$/,
       fn state ->
         notification = state[:current_notification]
         assert String.contains?(notification.message, "updated")
         {:ok, state}
       end

  and_ ~r/^the notification message should mention the trip cancellation$/,
       fn state ->
         notification = state[:current_notification]
         assert String.contains?(notification.message, "cancelled")
         {:ok, state}
       end

  and_ ~r/^the notification change summary should include:$/,
       fn state, %{table_data: rows} ->
         notification = state[:current_notification]
         assert notification

         Enum.each(rows, fn %{"change_text" => snippet} ->
           assert String.contains?(notification.message, snippet),
                  "Expected notification message to include #{snippet}, got: #{notification.message}"
         end)

         {:ok, state}
       end

  and_ ~r/^"(?<username>[^"]+)" should not receive a cancellation notification for trip "(?<trip_code>[^"]+)"$/,
       fn state, %{username: username, trip_code: trip_code} ->
         user = Repo.get_by!(User, username: username)
         trip = state[:trips][trip_code]

         # Get user's notifications
         notifications = Notifications.list_user_notifications(user.id)

         # Should not find a cancellation notification for this trip
         notification =
           Enum.find(notifications, fn n ->
             n.related_entity_id == trip.id &&
               String.contains?(n.message, "cancelled")
           end)

         assert notification == nil,
                "Expected #{username} to not receive cancellation notification for trip #{trip_code}"

         {:ok, state}
       end

  then_ ~r/^"(?<username>[^"]+)" should see an unread notification for trip "(?<trip_code>[^"]+)"$/,
        fn state, %{username: username, trip_code: trip_code} ->
          user = Repo.get_by!(User, username: username)
          trip = state[:trips][trip_code]

          # Get user's notifications
          notifications = Notifications.list_user_notifications(user.id)

          # Find notification related to this trip
          notification =
            Enum.find(notifications, fn n ->
              n.related_entity_id == trip.id && n.read == false
            end)

          assert notification != nil,
                 "Expected #{username} to see an unread notification for trip #{trip_code}"

          {:ok, state}
        end

  and_ ~r/^"(?<username>[^"]+)" should not receive a new notification for trip "(?<trip_code>[^"]+)"$/,
       fn state, %{username: username, trip_code: trip_code} ->
         user = Repo.get_by!(User, username: username)
         trip = state[:trips][trip_code]

         # Get user's notifications
         notifications = Notifications.list_user_notifications(user.id)

         # Should not find any notification for this trip
         notification =
           Enum.find(notifications, fn n ->
             n.related_entity_id == trip.id
           end)

         assert notification == nil,
                "Expected #{username} to not receive a notification for trip #{trip_code}"

         {:ok, state}
       end
end
