defmodule EarthscannerWeb.NotificationDropdownLive do
  use EarthscannerWeb, :live_view

  alias Earthscanner.Notifications

  @impl true
  def mount(_params, session, socket) do
    user_id = session["user_id"]

    if user_id do
      notifications = Notifications.list_user_notifications(user_id)
      unread_count = Notifications.count_unread_notifications(user_id)

      {:ok,
       socket
       |> assign(:user_id, user_id)
       |> assign(:notifications, notifications)
       |> assign(:unread_count, unread_count)
       |> assign(:dropdown_open, false)
       |> push_event("update-badge", %{count: unread_count})}
    else
      {:ok,
       socket
       |> assign(:user_id, nil)
       |> assign(:notifications, [])
       |> assign(:unread_count, 0)
       |> assign(:dropdown_open, false)}
    end
  end

  @impl true
  def handle_event("toggle_dropdown", _params, socket) do
    {:noreply, assign(socket, :dropdown_open, !socket.assigns.dropdown_open)}
  end

  @impl true
  def handle_event("close_dropdown", _params, socket) do
    {:noreply, assign(socket, :dropdown_open, false)}
  end

  @impl true
  def handle_event("mark_read", %{"id" => notification_id}, socket) do
    notification_id = String.to_integer(notification_id)

    case Notifications.mark_as_read(notification_id) do
      {:ok, _notification} ->
        # Refresh notifications and unread count
        user_id = socket.assigns.user_id
        notifications = Notifications.list_user_notifications(user_id)
        unread_count = Notifications.count_unread_notifications(user_id)

        {:noreply,
         socket
         |> assign(:notifications, notifications)
         |> assign(:unread_count, unread_count)
         |> push_event("update-badge", %{count: unread_count})}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Failed to mark notification as read")}
    end
  end

  @impl true
  def handle_event("mark_all_read", _params, socket) do
    user_id = socket.assigns.user_id

    case Notifications.mark_all_as_read(user_id) do
      {_count, nil} ->
        # Refresh notifications and unread count
        notifications = Notifications.list_user_notifications(user_id)
        unread_count = Notifications.count_unread_notifications(user_id)

        {:noreply,
         socket
         |> assign(:notifications, notifications)
         |> assign(:unread_count, unread_count)
         |> push_event("update-badge", %{count: unread_count})}

      _ ->
        {:noreply, put_flash(socket, :error, "Failed to mark all notifications as read")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="notifications-page-container max-w-4xl mx-auto px-4 py-8">
      <!-- Page Header -->
      <div class="page-header mb-8">
        <div class="flex items-center justify-between">
          <div>
            <h1 class="text-3xl font-bold text-gray-900 flex items-center gap-3">
              <.icon name="hero-bell" class="size-8 text-blue-600" /> Notifications
            </h1>

            <p class="text-gray-600 mt-2">
              <%= if @unread_count > 0 do %>
                You have {if @unread_count > 99, do: "99+", else: @unread_count} unread notification{if @unread_count !=
                                                                                                          1,
                                                                                                        do:
                                                                                                          "s"}
              <% else %>
                You're all caught up!
              <% end %>
            </p>
          </div>

          <%= if @unread_count > 0 do %>
            <button
              type="button"
              phx-click="mark_all_read"
              class="px-4 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 transition-colors font-medium"
            >
              Mark all as read
            </button>
          <% end %>
        </div>
      </div>
      <!-- Notifications List -->
      <div class="notifications-list bg-white rounded-lg shadow-sm border border-gray-200">
        <%= if @notifications == [] do %>
          <!-- Empty State -->
          <div class="empty-state flex flex-col items-center justify-center py-16 px-4">
            <.icon name="hero-bell-slash" class="size-16 text-gray-300 mb-4" />
            <h3 class="text-xl font-semibold text-gray-700 mb-2">No notifications yet</h3>

            <p class="text-gray-500 text-center">We'll notify you when something important happens</p>
          </div>
        <% else %>
          <!-- Notification Items -->
          <%= for notification <- @notifications do %>
            <div class={[
              "notification-item px-6 py-4 border-b border-gray-100 last:border-b-0 transition-all",
              !notification.read && "bg-blue-50"
            ]}>
              <div class="flex items-start justify-between gap-4">
                <div class="flex-1 min-w-0">
                  <!-- Notification Type Icon & Message -->
                  <div class="flex items-start gap-3 mb-2">
                    <div class="flex-shrink-0 mt-0.5">
                      <%= case notification.notification_type do %>
                        <% "booking" -> %>
                          <.icon name="hero-check-circle" class="size-6 text-green-600" />
                        <% "trip_update" -> %>
                          <.icon name="hero-information-circle" class="size-6 text-blue-600" />
                        <% "trip_cancelled" -> %>
                          <.icon name="hero-x-circle" class="size-6 text-red-600" />
                        <% _ -> %>
                          <.icon name="hero-bell" class="size-6 text-gray-600" />
                      <% end %>
                    </div>

                    <div class="flex-1 min-w-0">
                      <p class={[
                        "text-base break-words",
                        !notification.read && "font-semibold text-gray-900",
                        notification.read && "text-gray-700"
                      ]}>
                        {notification.message}
                      </p>
                      <!-- Timestamp & Type -->
                      <div class="flex items-center gap-2 mt-1">
                        <span class="text-xs text-gray-500">
                          {format_notification_time(notification.inserted_at)}
                        </span>
                         <span class="text-gray-300">•</span>
                        <span class="text-xs text-gray-500 capitalize">
                          {String.replace(notification.notification_type, "_", " ")}
                        </span>
                      </div>
                    </div>
                  </div>
                </div>
                <!-- Mark as Read Button -->
                <%= if !notification.read do %>
                  <button
                    type="button"
                    phx-click="mark_read"
                    phx-value-id={notification.id}
                    class="flex-shrink-0 px-3 py-1.5 text-sm text-blue-600 hover:bg-blue-100 rounded-md transition-colors font-medium"
                  >
                    Mark read
                  </button>
                <% end %>
              </div>
            </div>
          <% end %>
        <% end %>
      </div>
    </div>

    <style>
      .notifications-page-container {
        min-height: calc(100vh - 200px);
      }
      .notification-item:hover {
        background-color: #f9fafb;
      }
      .notification-item.bg-blue-50:hover {
        background-color: #dbeafe;
      }
    </style>
    """
  end

  # Helper function to format notification timestamps
  defp format_notification_time(datetime) do
    now = DateTime.utc_now()
    # Convert NaiveDateTime to DateTime (Ecto timestamps are NaiveDateTime)
    datetime_utc = DateTime.from_naive!(datetime, "Etc/UTC")
    diff_seconds = DateTime.diff(now, datetime_utc, :second)

    cond do
      diff_seconds < 60 ->
        "Just now"

      diff_seconds < 3600 ->
        minutes = div(diff_seconds, 60)
        "#{minutes} #{if minutes == 1, do: "minute", else: "minutes"} ago"

      diff_seconds < 86400 ->
        hours = div(diff_seconds, 3600)
        "#{hours} #{if hours == 1, do: "hour", else: "hours"} ago"

      diff_seconds < 172_800 ->
        # Between 1 and 2 days
        days = div(diff_seconds, 86400)
        if days == 1, do: "Yesterday", else: "#{days} days ago"

      diff_seconds < 604_800 ->
        days = div(diff_seconds, 86400)
        "#{days} days ago"

      true ->
        Calendar.strftime(datetime, "%b %d, %Y")
    end
  end
end
