# Script for populating the database. You can run it as:
#
#     mix run priv/repo/seeds.exs
#
# Inside the script, you can read and write to any of your
# repositories directly:
#
#     Earthscanner.Repo.insert!(%Earthscanner.SomeSchema{})
#
# We recommend using the bang functions (`insert!`, `update!`
# and so on) as they will fail if something goes wrong.

# Only seed in development and production environments, not in test
if Mix.env() != :test do
  import Ecto.Query
  alias Earthscanner.Repo
  alias Earthscanner.Accounts
  alias Earthscanner.Trips
  alias Earthscanner.Notifications

  # Create admin user
  admin =
    case Accounts.create_user(%{
           username: "admin",
           email: "admin@example.com",
           password: "adminpassword123",
           phone: "+1234567890",
           role: "admin"
         }) do
      {:ok, user} ->
        user

      {:error, _} ->
        # User already exists, get from database
        Repo.get_by(Earthscanner.Accounts.User, username: "admin")
    end

  # Create a regular user for testing
  _user =
    case Accounts.create_user(%{
           username: "traveler",
           email: "traveler@example.com",
           password: "password123",
           phone: "+1987654321",
           role: "regular"
         }) do
      {:ok, user} ->
        user

      {:error, _} ->
        # User already exists
        Repo.get_by(Earthscanner.Accounts.User, username: "traveler")
    end

  IO.puts("Created users: admin and traveler")

  # Create sample trips
  sample_trips = [
    %{
      transportation_mean: "plane",
      source_city: "New York",
      destination_city: "London",
      departure_time: ~U[2025-12-15 09:00:00Z],
      arrival_time: ~U[2025-12-15 17:00:00Z],
      price: Decimal.new("699.99"),
      co2_pollution: Decimal.new("185.50"),
      trip_dates: [~D[2025-12-15], ~D[2025-12-22], ~D[2025-12-29]],
      available_tickets: 50,
      admin_id: admin.id
    },
    %{
      transportation_mean: "train",
      source_city: "Paris",
      destination_city: "Amsterdam",
      departure_time: ~U[2025-12-10 08:30:00Z],
      arrival_time: ~U[2025-12-10 12:15:00Z],
      price: Decimal.new("89.99"),
      co2_pollution: Decimal.new("25.30"),
      trip_dates: [~D[2025-12-10], ~D[2025-12-17], ~D[2025-12-24]],
      available_tickets: 120,
      admin_id: admin.id
    },
    %{
      transportation_mean: "bus",
      source_city: "Madrid",
      destination_city: "Barcelona",
      departure_time: ~U[2025-12-05 14:00:00Z],
      arrival_time: ~U[2025-12-05 22:30:00Z],
      price: Decimal.new("45.50"),
      co2_pollution: Decimal.new("35.75"),
      trip_dates: [~D[2025-12-05], ~D[2025-12-12], ~D[2025-12-19]],
      available_tickets: 80,
      admin_id: admin.id
    },
    %{
      transportation_mean: "plane",
      source_city: "Tokyo",
      destination_city: "Sydney",
      departure_time: ~U[2025-12-20 22:00:00Z],
      arrival_time: ~U[2025-12-21 08:45:00Z],
      price: Decimal.new("1299.99"),
      co2_pollution: Decimal.new("425.80"),
      trip_dates: [~D[2025-12-20], ~D[2025-12-27]],
      available_tickets: 25,
      admin_id: admin.id
    },
    %{
      transportation_mean: "train",
      source_city: "Berlin",
      destination_city: "Prague",
      departure_time: ~U[2025-12-08 11:15:00Z],
      arrival_time: ~U[2025-12-08 15:45:00Z],
      price: Decimal.new("65.00"),
      co2_pollution: Decimal.new("18.90"),
      trip_dates: [~D[2025-12-08], ~D[2025-12-15]],
      # Sold out trip
      available_tickets: 0,
      admin_id: admin.id
    }
  ]

  # Insert sample trips
  Enum.each(sample_trips, fn trip_attrs ->
    # Check if trip already exists
    existing_trip =
      Repo.get_by(Earthscanner.Trips.Trip,
        source_city: trip_attrs.source_city,
        destination_city: trip_attrs.destination_city,
        departure_time: trip_attrs.departure_time
      )

    unless existing_trip do
      case Trips.create_trip(trip_attrs) do
        {:ok, trip} ->
          IO.puts("Created trip: #{trip.source_city} → #{trip.destination_city}")

        {:error, changeset} ->
          IO.puts("Failed to create trip: #{inspect(changeset.errors)}")
      end
    else
      IO.puts(
        "Trip already exists: #{existing_trip.source_city} → #{existing_trip.destination_city}"
      )
    end
  end)

  # Create sample notifications for the traveler user
  IO.puts("\nCreating sample notifications...")

  # Get the traveler user
  traveler = Repo.get_by(Earthscanner.Accounts.User, username: "traveler")

  if traveler do
    sample_notifications = [
      %{
        user_id: traveler.id,
        message: "Your booking for Paris to London trip has been confirmed",
        notification_type: "booking",
        read: false,
        inserted_at: DateTime.utc_now() |> DateTime.add(-7200, :second)
      },
      %{
        user_id: traveler.id,
        message: "Trip to Rome has been updated. Departure time changed to 10:00 AM",
        notification_type: "trip_update",
        read: false,
        inserted_at: DateTime.utc_now() |> DateTime.add(-18000, :second)
      },
      %{
        user_id: traveler.id,
        message: "Trip to Berlin scheduled for Dec 15 has been cancelled",
        notification_type: "trip_cancelled",
        read: false,
        inserted_at: DateTime.utc_now() |> DateTime.add(-86400, :second)
      },
      %{
        user_id: traveler.id,
        message: "New eco-friendly train routes available to Amsterdam",
        notification_type: "system",
        read: true,
        inserted_at: DateTime.utc_now() |> DateTime.add(-172_800, :second)
      },
      %{
        user_id: traveler.id,
        message: "Your trip to Barcelona starts in 3 days. Get ready!",
        notification_type: "trip_update",
        read: true,
        inserted_at: DateTime.utc_now() |> DateTime.add(-259_200, :second)
      },
      %{
        user_id: traveler.id,
        message: "Welcome to EarthScanner! Start exploring amazing trips",
        notification_type: "system",
        read: true,
        inserted_at: DateTime.utc_now() |> DateTime.add(-604_800, :second)
      }
    ]

    Enum.each(sample_notifications, fn notif_attrs ->
      case Notifications.create_notification(notif_attrs) do
        {:ok, notification} ->
          IO.puts("Created notification: #{String.slice(notification.message, 0..50)}...")

        {:error, changeset} ->
          IO.puts("Failed to create notification: #{inspect(changeset.errors)}")
      end
    end)
  end

  IO.puts("\nDatabase seeded successfully!")
  IO.puts("Login credentials:")
  IO.puts("Admin: admin@example.com / adminpassword123")
  IO.puts("User: traveler@example.com / password123")
end
