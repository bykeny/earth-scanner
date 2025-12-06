defmodule Earthscanner.BDD.NotificationsContext do
  @moduledoc """
  Step definitions for In-App Notification Center (EXTRA-06) BDD tests.
  Uses Hound for browser automation and WhiteBread for BDD.
  """

  use WhiteBread.Context
  use Hound.Helpers

  import Ecto.Query
  alias Earthscanner.{Repo, Accounts, Notifications}
  alias Earthscanner.Accounts.User
  alias Earthscanner.Notifications.Notification

  # Feature starting state - start Hound session
  def feature_starting_state do
    Application.ensure_all_started(:hound)
    Hound.start_session()
    %{}
  end

  # Feature ending - stop Hound session
  def feature_ending_state(_state) do
    Hound.end_session()
    :ok
  end

  # Background steps

  given_(~r/^the database is clean$/, fn state ->
    # Clean up test data
    Repo.delete_all(Notification)
    Repo.delete_all(User)
    {:ok, state}
  end)

  given_(
    ~r/^a user exists with username "(?<username>[^"]+)" and email "(?<email>[^"]+)" and password "(?<password>[^"]+)"$/,
    fn state, %{username: username, email: email, password: password} ->
      {:ok, user} =
        Accounts.create_user(%{
          username: username,
          email: email,
          password: password,
          phone: "123456789",
          role: "regular"
        })

      {:ok, Map.put(state, :user, user)}
    end
  )

  given_(
    ~r/^the user "(?<username>[^"]+)" has the following notifications:$/,
    fn state, %{username: username, table_data: table_data} ->
      user =
        state[:user] ||
          Repo.one(from u in User, where: u.username == ^username)

      # Skip header row and create notifications
      notifications =
        table_data
        |> Enum.drop(1)
        |> Enum.map(fn [message, type, read] ->
          {:ok, notification} =
            Notifications.create_notification(%{
              user_id: user.id,
              message: message,
              notification_type: type,
              read: read == "true"
            })

          notification
        end)

      {:ok, Map.put(state, :notifications, notifications)}
    end
  )

  given_(
    ~r/^all notifications for "(?<username>[^"]+)" are marked as read$/,
    fn state, %{username: username} ->
      user =
        state[:user] ||
          Repo.one(from u in User, where: u.username == ^username)

      Notifications.mark_all_as_read(user.id)

      {:ok, state}
    end
  )

  given_(
    ~r/^the user "(?<username>[^"]+)" has (?<count>\d+) notifications$/,
    fn state, %{username: username, count: count} ->
      user =
        state[:user] ||
          Repo.one(from u in User, where: u.username == ^username)

      notifications_count = String.to_integer(count)

      for i <- 1..notifications_count do
        Notifications.create_notification(%{
          user_id: user.id,
          message: "Notification #{i}",
          notification_type: "system",
          read: false
        })
      end

      {:ok, state}
    end
  )

  # Given steps

  given_(~r/^I am logged in as "(?<username>[^"]+)"$/, fn state, %{username: username} ->
    user =
      state[:user] ||
        Repo.one(from u in User, where: u.username == ^username)

    # Navigate to login page
    navigate_to("http://localhost:4002/session/new")
    :timer.sleep(300)

    # Fill login form
    fill_field({:name, "session[username]"}, username)
    fill_field({:name, "session[password]"}, "password123")

    # Submit form
    find_element(:css, "form") |> submit_element()

    # Wait for redirect
    :timer.sleep(500)

    {:ok, Map.put(state, :current_user, user)}
  end)

  given_(~r/^I am not logged in$/, fn state ->
    # Ensure no session exists
    navigate_to("http://localhost:4002/session/delete")
    :timer.sleep(300)
    {:ok, state}
  end)

  # When steps

  when_(~r/^I am on the home page$/, fn state ->
    navigate_to("http://localhost:4002/")
    :timer.sleep(300)
    {:ok, state}
  end)

  when_(~r/^I click the notification bell icon$/, fn state ->
    find_element(:id, "notification-bell") |> click()
    :timer.sleep(200)
    {:ok, state}
  end)

  when_(
    ~r/^I click "Mark as read" for the notification "(?<message>[^"]+)"$/,
    fn state, %{message: message} ->
      # Find the notification item containing the message
      notification_items = find_all_elements(:css, ".notification-item")

      notification_item =
        Enum.find(notification_items, fn item ->
          inner_text(item) =~ message
        end)

      # Find and click the "Mark as read" button within that notification
      mark_read_btn = find_within_element(notification_item, :css, ".mark-read-btn")
      click(mark_read_btn)

      :timer.sleep(300)
      {:ok, state}
    end
  )

  when_(~r/^I click "Mark all as read"$/, fn state ->
    find_element(:id, "mark-all-read-btn") |> click()
    :timer.sleep(300)
    {:ok, state}
  end)

  when_(~r/^I click "View all notifications"$/, fn state ->
    find_element(:css, "a[href='/notifications']") |> click()
    :timer.sleep(300)
    {:ok, state}
  end)

  when_(~r/^I mark one notification as read via API$/, fn state ->
    user = state[:current_user]

    notification =
      Repo.one(
        from n in Notification,
          where: n.user_id == ^user.id and n.read == false,
          limit: 1
      )

    Notifications.mark_as_read(notification)
    {:ok, state}
  end)

  when_(~r/^I refresh the page$/, fn state ->
    refresh_page()
    :timer.sleep(300)
    {:ok, state}
  end)

  # Then steps

  then_(~r/^I should see the notification bell icon$/, fn state ->
    assert element_displayed?({:id, "notification-bell"})
    {:ok, state}
  end)

  then_(~r/^I should not see the notification bell icon$/, fn state ->
    refute element_displayed?({:id, "notification-bell"})
    {:ok, state}
  end)

  then_(~r/^the notification badge should show "(?<count>[^"]+)"$/, fn state, %{count: count} ->
    badge_text = find_element(:class, "notification-badge") |> visible_text()
    assert badge_text == count
    assert element_displayed?({:class, "notification-badge"})
    {:ok, state}
  end)

  then_(~r/^the notification badge should not be visible$/, fn state ->
    badge = find_element(:class, "notification-badge")
    class_attr = attribute_value(badge, "class")
    assert String.contains?(class_attr, "hidden")
    {:ok, state}
  end)

  then_(~r/^I should see a dropdown with notifications$/, fn state ->
    assert element_displayed?({:id, "notification-dropdown"})
    {:ok, state}
  end)

  then_(~r/^I should see "(?<text>[^"]+)"$/, fn state, %{text: text} ->
    page_text = page_source()
    assert page_text =~ text
    {:ok, state}
  end)

  then_(
    ~r/^the notification "(?<message>[^"]+)" should be marked as unread$/,
    fn state, %{message: message} ->
      # Find notification item containing the message
      notification_items = find_all_elements(:css, ".notification-item")

      notification_item =
        Enum.find(notification_items, fn item ->
          inner_text(item) =~ message
        end)

      # Check if it has unread styling (bg-blue-50 class)
      class_attr = attribute_value(notification_item, "class")
      assert String.contains?(class_attr, "bg-blue-50")

      {:ok, state}
    end
  )

  then_(
    ~r/^the notification "(?<message>[^"]+)" should be marked as read$/,
    fn state, %{message: message} ->
      # Find notification item containing the message
      notification_items = find_all_elements(:css, ".notification-item")

      notification_item =
        Enum.find(notification_items, fn item ->
          inner_text(item) =~ message
        end)

      # Check it doesn't have unread styling
      class_attr = attribute_value(notification_item, "class")
      refute String.contains?(class_attr, "bg-blue-50")

      {:ok, state}
    end
  )

  then_(~r/^all notifications should be marked as read$/, fn state ->
    user = state[:current_user]
    unread_count = Notifications.get_unread_count(user.id)
    assert unread_count == 0
    {:ok, state}
  end)

  then_(
    ~r/^I should see relative time information like "Just now" or "minutes ago"$/,
    fn state ->
      page_text = page_source()
      assert page_text =~ ~r/(Just now|minute|hour|day|ago)/i
      {:ok, state}
    end
  )

  then_(
    ~r/^I should see exactly (?<count>\d+) notifications in the dropdown$/,
    fn state, %{count: count} ->
      notification_count = String.to_integer(count)
      notification_items = find_all_elements(:css, ".notification-item")
      assert length(notification_items) == notification_count
      {:ok, state}
    end
  )

  then_(~r/^I should be on the notifications page$/, fn state ->
    current_url = current_url()
    assert current_url =~ "/notifications"
    {:ok, state}
  end)
end
