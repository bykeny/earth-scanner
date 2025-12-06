# Test script for Notifications functionality
# Run with: mix run priv/repo/test_notifications.exs

alias Earthscanner.Repo
alias Earthscanner.Notifications
alias Earthscanner.Accounts

# Get the traveler user
traveler = Repo.get_by(Earthscanner.Accounts.User, username: "traveler")

if traveler do
  IO.puts("\n=== Testing Notifications Context ===\n")

  # Test 1: List user notifications (limit 20)
  IO.puts("1. Fetching last 20 notifications for user #{traveler.username}...")
  notifications = Notifications.list_user_notifications(traveler.id)
  IO.puts("   Found #{length(notifications)} notifications")
  
  Enum.each(Enum.take(notifications, 3), fn n ->
    IO.puts("   - [#{if n.read, do: "READ", else: "UNREAD"}] #{String.slice(n.message, 0..40)}...")
  end)

  # Test 2: Count unread notifications
  IO.puts("\n2. Counting unread notifications...")
  unread_count = Notifications.count_unread_notifications(traveler.id)
  IO.puts("   Unread count: #{unread_count}")

  # Test 3: Fetch with custom limit
  IO.puts("\n3. Fetching only 3 notifications...")
  limited = Notifications.list_user_notifications(traveler.id, limit: 3)
  IO.puts("   Fetched #{length(limited)} notifications")

  # Test 4: Mark a single notification as read
  if unread_notification = Enum.find(notifications, &(!&1.read)) do
    IO.puts("\n4. Marking notification ##{unread_notification.id} as read...")
    {:ok, updated} = Notifications.mark_as_read(unread_notification)
    IO.puts("   Status: #{if updated.read, do: "READ ✓", else: "UNREAD"}")
  end

  # Test 5: Mark all as read
  IO.puts("\n5. Marking all remaining notifications as read...")
  {count, _} = Notifications.mark_all_as_read(traveler.id)
  IO.puts("   Marked #{count} notifications as read")

  # Test 6: Verify all are read
  final_unread = Notifications.count_unread_notifications(traveler.id)
  IO.puts("\n6. Final unread count: #{final_unread}")

  # Test 7: Create a new notification
  IO.puts("\n7. Creating a new test notification...")
  {:ok, new_notif} = Notifications.create_notification(%{
    user_id: traveler.id,
    message: "Test notification created at #{DateTime.utc_now() |> DateTime.to_string()}",
    notification_type: "system",
    read: false
  })
  IO.puts("   Created notification ##{new_notif.id}")

  # Test 8: Final verification
  IO.puts("\n8. Final verification...")
  final_notifications = Notifications.list_user_notifications(traveler.id, limit: 5)
  final_unread = Notifications.count_unread_notifications(traveler.id)
  
  IO.puts("   Total notifications (showing 5): #{length(final_notifications)}")
  IO.puts("   Unread notifications: #{final_unread}")
  
  IO.puts("\n   Recent notifications:")
  Enum.each(Enum.take(final_notifications, 5), fn n ->
    status = if n.read, do: "✓", else: "●"
    type_emoji = case n.notification_type do
      "booking" -> "✈️"
      "trip_update" -> "ℹ️"
      "trip_cancelled" -> "❌"
      _ -> "🔔"
    end
    IO.puts("   #{status} #{type_emoji} #{String.slice(n.message, 0..50)}...")
  end)

  IO.puts("\n=== All tests completed successfully! ===\n")
else
  IO.puts("\nError: Traveler user not found. Please run seeds first.")
  IO.puts("Run: mix run priv/repo/seeds.exs\n")
end
