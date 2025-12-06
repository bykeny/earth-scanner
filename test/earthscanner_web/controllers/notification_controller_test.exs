defmodule EarthscannerWeb.NotificationControllerTest do
  use EarthscannerWeb.ConnCase

  alias Earthscanner.{Accounts, Notifications}

  setup do
    {:ok, user} = create_user()
    {:ok, admin} = create_admin()
    %{user: user, admin: admin}
  end

  describe "POST /api/notifications/:id/mark-read" do
    test "marks notification as read for authenticated user", %{conn: conn, user: user} do
      {:ok, notification} = create_notification(user.id, "Test notification")

      conn =
        conn
        |> log_in_user(user)
        |> post(~p"/api/notifications/#{notification.id}/mark-read")

      assert json_response(conn, 200) == %{"status" => "ok"}

      updated = Notifications.get_notification!(notification.id)
      assert updated.read == true
    end

    test "returns error when notification doesn't exist", %{conn: conn, user: user} do
      conn =
        conn
        |> log_in_user(user)
        |> post(~p"/api/notifications/999999/mark-read")

      assert json_response(conn, 404) == %{"error" => "Notification not found"}
    end

    test "returns error when notification belongs to another user", %{
      conn: conn,
      user: user,
      admin: admin
    } do
      {:ok, notification} = create_notification(admin.id, "Admin notification")

      conn =
        conn
        |> log_in_user(user)
        |> post(~p"/api/notifications/#{notification.id}/mark-read")

      assert json_response(conn, 403) == %{"error" => "Not authorized"}
    end

    test "requires authentication", %{conn: conn, user: user} do
      {:ok, notification} = create_notification(user.id, "Test")

      conn = post(conn, ~p"/api/notifications/#{notification.id}/mark-read")

      assert json_response(conn, 401) == %{"error" => "Not authenticated"}
    end
  end

  describe "POST /api/notifications/mark-all-read" do
    test "marks all notifications as read for authenticated user", %{conn: conn, user: user} do
      {:ok, n1} = create_notification(user.id, "Message 1")
      {:ok, n2} = create_notification(user.id, "Message 2")
      {:ok, n3} = create_notification(user.id, "Message 3")

      conn =
        conn
        |> log_in_user(user)
        |> post(~p"/api/notifications/mark-all-read")

      assert json_response(conn, 200) == %{"status" => "ok", "count" => 3}

      assert Notifications.get_notification!(n1.id).read == true
      assert Notifications.get_notification!(n2.id).read == true
      assert Notifications.get_notification!(n3.id).read == true
    end

    test "only marks user's own notifications", %{conn: conn, user: user, admin: admin} do
      {:ok, n1} = create_notification(user.id, "User notification")
      {:ok, n2} = create_notification(admin.id, "Admin notification")

      conn =
        conn
        |> log_in_user(user)
        |> post(~p"/api/notifications/mark-all-read")

      assert json_response(conn, 200) == %{"status" => "ok", "count" => 1}

      assert Notifications.get_notification!(n1.id).read == true
      assert Notifications.get_notification!(n2.id).read == false
    end

    test "returns count 0 when no unread notifications", %{conn: conn, user: user} do
      conn =
        conn
        |> log_in_user(user)
        |> post(~p"/api/notifications/mark-all-read")

      assert json_response(conn, 200) == %{"status" => "ok", "count" => 0}
    end

    test "requires authentication", %{conn: conn} do
      conn = post(conn, ~p"/api/notifications/mark-all-read")

      assert json_response(conn, 401) == %{"error" => "Not authenticated"}
    end
  end

  describe "notification rendering in navbar" do
    test "displays notification badge with unread count", %{conn: conn, user: user} do
      {:ok, _n1} = create_notification(user.id, "Message 1")
      {:ok, _n2} = create_notification(user.id, "Message 2")

      conn = conn |> log_in_user(user) |> get(~p"/")
      html = html_response(conn, 200)

      assert html =~ "notification-badge"
      assert html =~ "2"
    end

    test "hides badge when no unread notifications", %{conn: conn, user: user} do
      {:ok, n1} = create_notification(user.id, "Message 1")
      Notifications.mark_as_read(n1)

      conn = conn |> log_in_user(user) |> get(~p"/")
      html = html_response(conn, 200)

      # Badge should be hidden (has 'hidden' class)
      assert html =~ "notification-badge"
      assert html =~ "hidden"
    end

    test "displays notification dropdown for authenticated users", %{conn: conn, user: user} do
      {:ok, notification} = create_notification(user.id, "Test message")

      conn = conn |> log_in_user(user) |> get(~p"/")
      html = html_response(conn, 200)

      assert html =~ "notification-dropdown"
      assert html =~ "Test message"
      assert html =~ "Notifications"
    end

    test "doesn't display notification dropdown for guests", %{conn: conn} do
      conn = get(conn, ~p"/")
      html = html_response(conn, 200)

      refute html =~ "notification-dropdown"
    end

    test "displays unread notification with styling", %{conn: conn, user: user} do
      {:ok, _notification} = create_notification(user.id, "Unread message")

      conn = conn |> log_in_user(user) |> get(~p"/")
      html = html_response(conn, 200)

      assert html =~ "Unread message"
      assert html =~ "bg-blue-50"
      assert html =~ "font-semibold"
    end

    test "displays read notification without unread styling", %{conn: conn, user: user} do
      {:ok, notification} = create_notification(user.id, "Read message")
      Notifications.mark_as_read(notification)

      conn = conn |> log_in_user(user) |> get(~p"/")
      html = html_response(conn, 200)

      assert html =~ "Read message"
      # Read notifications should not have the blue background
      notification_item_match = Regex.run(~r/Read message.*?<\/div>/s, html)
      refute is_nil(notification_item_match)
      [notification_html] = notification_item_match
      refute notification_html =~ "bg-blue-50"
    end

    test "displays formatted timestamps", %{conn: conn, user: user} do
      {:ok, _notification} = create_notification(user.id, "Recent notification")

      conn = conn |> log_in_user(user) |> get(~p"/")
      html = html_response(conn, 200)

      # Should show relative time like "Just now" or "X minutes ago"
      assert html =~ ~r/(Just now|minute|hour|day)/i
    end

    test "limits notifications to 20 in dropdown", %{conn: conn, user: user} do
      # Create 25 notifications
      for i <- 1..25 do
        create_notification(user.id, "Message #{i}")
      end

      conn = conn |> log_in_user(user) |> get(~p"/")
      html = html_response(conn, 200)

      # Count actual notification-item divs (should be max 20)
      # Use regex to avoid counting style blocks or other divs
      notification_items = Regex.scan(~r/class="notification-item /, html)
      notification_count = length(notification_items)

      assert notification_count == 20
    end

    test "displays mark as read button for unread notifications", %{conn: conn, user: user} do
      {:ok, _notification} = create_notification(user.id, "Test")

      conn = conn |> log_in_user(user) |> get(~p"/")
      html = html_response(conn, 200)

      assert html =~ "mark-read-btn"
      assert html =~ "Mark read"
    end

    test "displays mark all as read button when unread notifications exist", %{
      conn: conn,
      user: user
    } do
      {:ok, _notification} = create_notification(user.id, "Test")

      conn = conn |> log_in_user(user) |> get(~p"/")
      html = html_response(conn, 200)

      assert html =~ "mark-all-read-btn"
      assert html =~ "Mark all as read"
    end

    test "displays view all notifications link", %{conn: conn, user: user} do
      conn = conn |> log_in_user(user) |> get(~p"/")
      html = html_response(conn, 200)

      assert html =~ "View all notifications"
      assert html =~ ~p"/notifications"
    end
  end

  # Helper functions

  defp create_user do
    Accounts.create_user(%{
      username: "testuser_#{System.unique_integer([:positive])}",
      password: "password123",
      email: "testuser_#{System.unique_integer([:positive])}@example.com",
      phone: "123456789",
      role: "regular"
    })
  end

  defp create_admin do
    Accounts.create_user(%{
      username: "admin_#{System.unique_integer([:positive])}",
      password: "password123",
      email: "admin_#{System.unique_integer([:positive])}@example.com",
      phone: "987654321",
      role: "admin"
    })
  end

  defp create_notification(user_id, message, opts \\ []) do
    attrs = %{
      user_id: user_id,
      message: message,
      notification_type: Keyword.get(opts, :type, "system")
    }

    Notifications.create_notification(attrs)
  end

  defp log_in_user(conn, user) do
    Plug.Test.init_test_session(conn, user_id: user.id)
  end
end
