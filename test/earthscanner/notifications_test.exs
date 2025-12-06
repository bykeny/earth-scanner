defmodule Earthscanner.NotificationsTest do
  use Earthscanner.DataCase, async: true

  alias Earthscanner.Notifications
  alias Earthscanner.Notifications.Notification
  alias Earthscanner.Accounts

  describe "list_user_notifications/2" do
    setup do
      {:ok, user} = create_user()
      {:ok, other_user} = create_user("other_user")
      %{user: user, other_user: other_user}
    end

    test "returns notifications for the specified user", %{user: user, other_user: other_user} do
      {:ok, n1} = create_notification(user.id, "Message 1")
      {:ok, _n2} = create_notification(other_user.id, "Message 2")
      {:ok, n3} = create_notification(user.id, "Message 3")

      result = Notifications.list_user_notifications(user.id)

      assert length(result) == 2
      assert Enum.any?(result, fn n -> n.id == n1.id end)
      assert Enum.any?(result, fn n -> n.id == n3.id end)
    end

    test "orders notifications by most recent first", %{user: user} do
      {:ok, n1} = create_notification(user.id, "First")
      {:ok, n2} = create_notification(user.id, "Second")
      {:ok, n3} = create_notification(user.id, "Third")

      result = Notifications.list_user_notifications(user.id)

      # Verify all three notifications are present
      assert length(result) == 3

      # Verify they are ordered by inserted_at descending (most recent first)
      assert Enum.at(result, 0).inserted_at >= Enum.at(result, 1).inserted_at
      assert Enum.at(result, 1).inserted_at >= Enum.at(result, 2).inserted_at
    end

    test "respects the limit option", %{user: user} do
      for i <- 1..25 do
        create_notification(user.id, "Message #{i}")
      end

      result = Notifications.list_user_notifications(user.id)
      assert length(result) == 20

      result_with_limit = Notifications.list_user_notifications(user.id, limit: 5)
      assert length(result_with_limit) == 5
    end

    test "returns empty list for user with no notifications", %{user: user} do
      result = Notifications.list_user_notifications(user.id)
      assert result == []
    end
  end

  describe "count_unread_notifications/1" do
    setup do
      {:ok, user} = create_user()
      %{user: user}
    end

    test "counts only unread notifications", %{user: user} do
      {:ok, n1} = create_notification(user.id, "Unread 1")
      {:ok, n2} = create_notification(user.id, "Unread 2")
      {:ok, n3} = create_notification(user.id, "Read 1")

      Notifications.mark_as_read(n3)

      count = Notifications.count_unread_notifications(user.id)
      assert count == 2
    end

    test "returns 0 when all notifications are read", %{user: user} do
      {:ok, n1} = create_notification(user.id, "Message 1")
      {:ok, n2} = create_notification(user.id, "Message 2")

      Notifications.mark_as_read(n1)
      Notifications.mark_as_read(n2)

      count = Notifications.count_unread_notifications(user.id)
      assert count == 0
    end

    test "returns 0 for user with no notifications", %{user: user} do
      count = Notifications.count_unread_notifications(user.id)
      assert count == 0
    end
  end

  describe "get_unread_count/1" do
    setup do
      {:ok, user} = create_user()
      %{user: user}
    end

    test "is an alias for count_unread_notifications/1", %{user: user} do
      {:ok, _n1} = create_notification(user.id, "Unread")

      count1 = Notifications.count_unread_notifications(user.id)
      count2 = Notifications.get_unread_count(user.id)

      assert count1 == count2
      assert count1 == 1
    end
  end

  describe "get_notification!/1" do
    setup do
      {:ok, user} = create_user()
      {:ok, notification} = create_notification(user.id, "Test")
      %{user: user, notification: notification}
    end

    test "returns the notification with the given id", %{notification: notification} do
      result = Notifications.get_notification!(notification.id)
      assert result.id == notification.id
      assert result.message == "Test"
    end

    test "raises Ecto.NoResultsError when notification doesn't exist" do
      assert_raise Ecto.NoResultsError, fn ->
        Notifications.get_notification!(999_999)
      end
    end
  end

  describe "create_notification/1" do
    setup do
      {:ok, user} = create_user()
      %{user: user}
    end

    test "creates notification with valid attributes", %{user: user} do
      attrs = %{
        user_id: user.id,
        message: "Test notification",
        notification_type: "system"
      }

      assert {:ok, %Notification{} = notification} = Notifications.create_notification(attrs)
      assert notification.message == "Test notification"
      assert notification.notification_type == "system"
      assert notification.read == false
      assert notification.user_id == user.id
    end

    test "creates notification with optional related_entity_id", %{user: user} do
      attrs = %{
        user_id: user.id,
        message: "Booking confirmed",
        notification_type: "booking",
        related_entity_id: 123
      }

      assert {:ok, %Notification{} = notification} = Notifications.create_notification(attrs)
      assert notification.related_entity_id == 123
    end

    test "returns error with invalid notification_type", %{user: user} do
      attrs = %{
        user_id: user.id,
        message: "Test",
        notification_type: "invalid_type"
      }

      assert {:error, changeset} = Notifications.create_notification(attrs)
      assert %{notification_type: ["is invalid"]} = errors_on(changeset)
    end

    test "returns error when required fields are missing" do
      assert {:error, changeset} = Notifications.create_notification(%{})
      errors = errors_on(changeset)
      assert %{user_id: ["can't be blank"]} = errors
      assert %{message: ["can't be blank"]} = errors
      assert %{notification_type: ["can't be blank"]} = errors
    end

    test "returns error with non-existent user_id" do
      attrs = %{
        user_id: 999_999,
        message: "Test",
        notification_type: "system"
      }

      assert {:error, changeset} = Notifications.create_notification(attrs)
      assert %{user_id: ["does not exist"]} = errors_on(changeset)
    end
  end

  describe "mark_as_read/1" do
    setup do
      {:ok, user} = create_user()
      {:ok, notification} = create_notification(user.id, "Test")
      %{user: user, notification: notification}
    end

    test "marks notification as read using struct", %{notification: notification} do
      assert notification.read == false

      assert {:ok, updated} = Notifications.mark_as_read(notification)
      assert updated.read == true
      assert updated.id == notification.id
    end

    test "marks notification as read using id", %{notification: notification} do
      assert {:ok, updated} = Notifications.mark_as_read(notification.id)
      assert updated.read == true
      assert updated.id == notification.id
    end

    test "marking already read notification as read is idempotent", %{notification: notification} do
      {:ok, updated1} = Notifications.mark_as_read(notification)
      {:ok, updated2} = Notifications.mark_as_read(updated1)

      assert updated2.read == true
    end

    test "raises error with invalid notification id" do
      assert_raise Ecto.NoResultsError, fn ->
        Notifications.mark_as_read(999_999)
      end
    end
  end

  describe "mark_all_as_read/1" do
    setup do
      {:ok, user} = create_user()
      {:ok, other_user} = create_user("other_user")
      %{user: user, other_user: other_user}
    end

    test "marks all unread notifications as read for user", %{user: user} do
      {:ok, n1} = create_notification(user.id, "Message 1")
      {:ok, n2} = create_notification(user.id, "Message 2")
      {:ok, n3} = create_notification(user.id, "Message 3")

      {count, _} = Notifications.mark_all_as_read(user.id)
      assert count == 3

      updated_n1 = Notifications.get_notification!(n1.id)
      updated_n2 = Notifications.get_notification!(n2.id)
      updated_n3 = Notifications.get_notification!(n3.id)

      assert updated_n1.read == true
      assert updated_n2.read == true
      assert updated_n3.read == true
    end

    test "only marks user's own notifications as read", %{user: user, other_user: other_user} do
      {:ok, n1} = create_notification(user.id, "User notification")
      {:ok, n2} = create_notification(other_user.id, "Other user notification")

      {count, _} = Notifications.mark_all_as_read(user.id)
      assert count == 1

      updated_n1 = Notifications.get_notification!(n1.id)
      updated_n2 = Notifications.get_notification!(n2.id)

      assert updated_n1.read == true
      assert updated_n2.read == false
    end

    test "doesn't affect already read notifications", %{user: user} do
      {:ok, n1} = create_notification(user.id, "Unread")
      {:ok, n2} = create_notification(user.id, "Already read")
      Notifications.mark_as_read(n2)

      {count, _} = Notifications.mark_all_as_read(user.id)
      assert count == 1
    end

    test "returns {0, nil} when user has no unread notifications", %{user: user} do
      {count, _} = Notifications.mark_all_as_read(user.id)
      assert count == 0
    end
  end

  describe "delete_notification/1" do
    setup do
      {:ok, user} = create_user()
      {:ok, notification} = create_notification(user.id, "Test")
      %{user: user, notification: notification}
    end

    test "deletes the notification", %{notification: notification} do
      assert {:ok, deleted} = Notifications.delete_notification(notification)
      assert deleted.id == notification.id

      assert_raise Ecto.NoResultsError, fn ->
        Notifications.get_notification!(notification.id)
      end
    end
  end

  describe "delete_old_notifications/1" do
    setup do
      {:ok, user} = create_user()
      %{user: user}
    end

    test "deletes notifications older than specified days", %{user: user} do
      # Create old notification (simulate by directly inserting with old timestamp)
      old_date = DateTime.utc_now() |> DateTime.add(-31 * 24 * 60 * 60, :second)
      old_naive = DateTime.to_naive(old_date) |> NaiveDateTime.truncate(:second)

      {:ok, old_notification} =
        %Notification{}
        |> Notification.changeset(%{
          user_id: user.id,
          message: "Old notification",
          notification_type: "system"
        })
        |> Ecto.Changeset.put_change(:inserted_at, old_naive)
        |> Ecto.Changeset.put_change(:updated_at, old_naive)
        |> Repo.insert()

      {:ok, recent_notification} = create_notification(user.id, "Recent notification")

      {count, _} = Notifications.delete_old_notifications(30)
      assert count == 1

      assert_raise Ecto.NoResultsError, fn ->
        Notifications.get_notification!(old_notification.id)
      end

      # Recent notification should still exist
      assert Notifications.get_notification!(recent_notification.id)
    end

    test "returns {0, nil} when no old notifications exist", %{user: user} do
      {:ok, _n} = create_notification(user.id, "Recent")

      {count, _} = Notifications.delete_old_notifications(30)
      assert count == 0
    end
  end

  # Helper functions

  defp create_user(username \\ "testuser") do
    Accounts.create_user(%{
      username: username,
      password: "password123",
      email: "#{username}@example.com",
      phone: "123456789",
      role: "regular"
    })
  end

  defp create_notification(user_id, message, opts \\ []) do
    attrs =
      %{
        user_id: user_id,
        message: message,
        notification_type: Keyword.get(opts, :type, "system"),
        read: Keyword.get(opts, :read, false)
      }
      |> maybe_put(:related_entity_id, Keyword.get(opts, :related_entity_id))

    Notifications.create_notification(attrs)
  end

  defp maybe_put(map, _key, nil), do: map
  defp maybe_put(map, key, value), do: Map.put(map, key, value)
end
