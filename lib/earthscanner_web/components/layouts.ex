defmodule EarthscannerWeb.Layouts do
  @moduledoc """
  This module holds layouts and related functionality
  used by your application.
  """
  use EarthscannerWeb, :html

  # Embed all files in layouts/* within this module.
  # The default root.html.heex file contains the HTML
  # skeleton of your application, namely HTML headers
  # and other static content.
  embed_templates "layouts/*"

  @doc """
  Renders your app layout.

  This function is typically invoked from every template,
  and it often contains your application menu, sidebar,
  or similar.

  ## Examples

      <Layouts.app flash={@flash}>
        <h1>Content</h1>
      </Layouts.app>

  """
  attr :flash, :map, required: true, doc: "the map of flash messages"

  attr :current_scope, :map,
    default: nil,
    doc: "the current [scope](https://hexdocs.pm/phoenix/scopes.html)"

  attr :current_path, :string, default: ""
  attr :current_user, :any, default: nil

  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <main class="px-4 py-20 sm:px-6 lg:px-8">
      <div class="mx-auto max-w-2xl space-y-4">{render_slot(@inner_block)}</div>
    </main>
    <.flash_group flash={@flash} />
    """
  end

  @doc """
  Shows the flash group with standard titles and content.

  ## Examples

      <.flash_group flash={@flash} />
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} /> <.flash kind={:error} flash={@flash} />
      <.flash
        id="client-error"
        kind={:error}
        title={gettext("We can't find the internet")}
        phx-disconnected={show(".phx-client-error #client-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={gettext("Something went wrong!")}
        phx-disconnected={show(".phx-server-error #server-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end

  # Navigation bar component
  attr :current_user, :any, default: nil
  attr :current_path, :string, default: ""
  attr :notifications, :list, default: []
  attr :unread_count, :integer, default: 0

  def navbar(assigns) do
    ~H"""
    <nav class="navbar flex items-center justify-between px-8 py-3 bg-white shadow">
      <!-- Left Section: Logo + Admin Links -->
      <div class="flex items-center space-x-10">
        <% current_path =
          cond do
            Map.has_key?(assigns, :current_path) -> assigns.current_path
            Map.has_key?(assigns, :conn) -> assigns.conn.request_path
            true -> ""
          end %>
        <!-- Regular User Navigation -->
        <!-- Logo - Clickable to redirect to home page -->
        <.link navigate={~p"/"} class="brand-logo flex items-center space-x-2">
          <span class="text-2xl">🌍</span>
          <span class="text-xl font-semibold text-gray-800">EarthScanner</span>
        </.link>
        <%= if @current_user && @current_user.role == "regular" do %>
          <div class="flex items-center space-x-6 ml-6">
            <.link
              navigate={~p"/search"}
              class={[
                "nav-link",
                current_path == "/search" && "active"
              ]}
            >
              Search Trips
            </.link>
            <.link
              navigate={~p"/upcoming-trips"}
              class={[
                "nav-link",
                current_path == "/upcoming-trips" && "active"
              ]}
            >
              Upcoming Trips
            </.link>
            <.link
              navigate={~p"/past-trips"}
              class={[
                "nav-link",
                current_path == "/past-trips" && "active"
              ]}
            >
              Past Trips
            </.link>
          </div>
        <% end %>
        <!-- Admin Navigation (only for admins) -->
        <%= if @current_user && @current_user.role == "admin" do %>
          <div class="flex items-center space-x-6 ml-6">
            <.link
              navigate={~p"/admin/trips"}
              class={"nav-link #{if current_path == "/admin/trips", do: "active"}"}
            >
              My Trips
            </.link>
            <.link
              navigate={~p"/admin/trips/new"}
              class={"nav-link #{if current_path == "/admin/trips/new", do: "active"}"}
            >
              Create Trip
            </.link>
            <.link
              navigate={~p"/admin/trips/future"}
              class={"nav-link #{if current_path == "/admin/trips/future", do: "active"}"}
            >
              Future Trips
            </.link>
            <.link
              navigate={~p"/admin/trips/past"}
              class={"nav-link #{if current_path == "/admin/trips/past", do: "active"}"}
            >
              Past Trips
            </.link>
          </div>
        <% end %>
      </div>
    </nav>
    <!-- Hamburger Menu Button (Mobile Only) -->
    <button class="hamburger" onclick="toggleMobileMenu()" aria-label="Toggle menu">
      <span class="hamburger-line"></span> <span class="hamburger-line"></span>
      <span class="hamburger-line"></span>
    </button>
    <!-- Mobile Navigation Links -->
    <div id="nav-links" class="navbar-links">
      <!-- Right Section: Auth Links -->
      <div class="flex items-center space-x-5">
        <%= if @current_user do %>
          <span class="text-gray-700">Hello, {@current_user.username}!</span>
          <.link navigate={~p"/profile"} class="nav-link">My Account</.link>
          <!-- Notification Bell Icon with Badge -->
          <div class="notification-container relative inline-flex" id="notification-container">
            <button
              type="button"
              class="notification-bell relative inline-flex items-center justify-center"
              aria-label="Notifications"
              id="notification-bell-button"
              onclick="toggleNotificationDropdown()"
            >
              <.icon name="hero-bell" class="size-6 text-gray-700" />
              <!-- Badge for unread count -->
              <span
                :if={@unread_count > 0}
                class="notification-badge absolute bg-red-500 text-white text-xs font-bold rounded-full min-w-5 h-5 px-1 flex items-center justify-center"
                id="notification-badge"
                style="top: -4px; right: -8px;"
              >
                {if @unread_count > 99, do: "99+", else: @unread_count}
              </span>
            </button>
            <!-- Notification Dropdown (Server-rendered) -->
            <.notification_dropdown notifications={@notifications} unread_count={@unread_count} />
          </div>
          <.link href={~p"/logout"} method="delete" class="logout-btn">Logout</.link>
        <% else %>
          <.link navigate={~p"/login"} class="nav-link">Login</.link>
          <.link navigate={~p"/register"} class="nav-link">Register</.link>
        <% end %>
      </div>

      <style>
        .nav-link {
          font-weight: 600;
          color: #374151;
          text-decoration: none;
          transition: all 0.2s ease;
          border-bottom: none;
          padding-bottom: 0;
        }
        .nav-link:hover {
          color: #2563eb;
        }
        .nav-link.active {
          color: #2563eb;
        }
        .logout-btn {
          background-color: #f87171;
          color: white;
          padding: 0.3rem 0.8rem;
          border-radius: 0.4rem;
          font-weight: 600;
          transition: background-color 0.2s ease;
        }
        .logout-btn:hover {
          background-color: #ef4444;
        }
        .notification-bell {
          background: none;
          border: none;
          cursor: pointer;
          padding: 0.5rem;
          position: relative;
          display: inline-flex;
          align-items: center;
          justify-content: center;
          transition: all 0.2s ease;
          border-radius: 0.375rem;
        }
        .notification-bell:hover {
          background-color: rgba(59, 130, 246, 0.1);
        }
        .notification-bell:focus {
          outline: 2px solid #3b82f6;
          outline-offset: 2px;
          border-radius: 0.375rem;
        }
        .notification-badge {
          min-width: 1.25rem;
          height: 1.25rem;
          padding: 0 0.3rem;
          font-size: 0.65rem;
          line-height: 1.25rem;
          box-shadow: 0 2px 4px rgba(0, 0, 0, 0.2);
          border: 2px solid white;
        }
        /* Mobile responsive adjustments */
        @media (max-width: 640px) {
          .notification-bell {
            padding: 0.375rem;
          }
          .notification-badge {
            min-width: 1.125rem;
            height: 1.125rem;
            font-size: 0.6rem;
            line-height: 1.125rem;
            padding: 0 0.25rem;
          }
        }
      </style>
    </div>
    """
  end

  @doc """
  Notification dropdown component showing recent notifications
  """
  attr :notifications, :list, default: []
  attr :unread_count, :integer, default: 0

  def notification_dropdown(assigns) do
    ~H"""
    <div
      id="notification-dropdown"
      class="notification-dropdown hidden absolute right-0 mt-2 w-96 bg-white rounded-lg shadow-xl border border-gray-200 z-50"
      style="top: 100%;"
    >
      <!-- Dropdown Header -->
      <div class="notification-header flex items-center justify-between px-4 py-3 border-b border-gray-200">
        <h3 class="text-lg font-semibold text-gray-800">Notifications</h3>

        <button
          type="button"
          id="mark-all-read-btn"
          class="mark-all-btn text-sm font-medium text-blue-600 hover:text-blue-800 transition-colors"
        >
          Mark all as read
        </button>
      </div>
      <!-- Notifications List Container -->
      <div class="notification-list-container" style="max-height: 400px; overflow-y: auto;">
        <%= if @notifications == [] do %>
          <!-- Empty State -->
          <div class="empty-state flex flex-col items-center justify-center py-12 px-4">
            <.icon name="hero-bell-slash" class="size-12 text-gray-300 mb-3" />
            <p class="text-gray-500 text-sm font-medium">No notifications yet</p>

            <p class="text-gray-400 text-xs mt-1">We'll notify you when something arrives</p>
          </div>
        <% else %>
          <!-- Notification Items -->
          <div class="notification-items">
            <%= for notification <- @notifications do %>
              <div class={[
                "notification-item px-4 py-3 border-b border-gray-100 hover:bg-gray-50 transition-colors cursor-pointer",
                !notification.read && "bg-blue-50 font-semibold"
              ]}>
                <div class="flex items-start justify-between">
                  <div class="flex-1">
                    <!-- Notification Type Icon -->
                    <div class="flex items-center mb-1">
                      <%= case notification.notification_type do %>
                        <% "booking" -> %>
                          <.icon
                            name="hero-check-circle"
                            class="size-4 text-green-600 mr-2 flex-shrink-0"
                          />
                        <% "trip_update" -> %>
                          <.icon
                            name="hero-information-circle"
                            class="size-4 text-blue-600 mr-2 flex-shrink-0"
                          />
                        <% "trip_cancelled" -> %>
                          <.icon name="hero-x-circle" class="size-4 text-red-600 mr-2 flex-shrink-0" />
                        <% "trip_deleted" -> %>
                          <.icon name="hero-trash" class="size-4 text-red-600 mr-2 flex-shrink-0" />
                        <% _ -> %>
                          <.icon name="hero-bell" class="size-4 text-gray-600 mr-2 flex-shrink-0" />
                      <% end %>

                      <span class={[
                        "text-sm",
                        notification.read && "text-gray-600",
                        !notification.read && "text-gray-900"
                      ]}>
                        {notification.message}
                      </span>
                    </div>
                    <!-- Timestamp -->
                    <p class="text-xs text-gray-400 ml-6">
                      {format_notification_time(notification.inserted_at)}
                    </p>
                  </div>
                  <!-- Mark as Read Button (for unread notifications) -->
                  <%= if !notification.read do %>
                    <button
                      type="button"
                      class="mark-read-btn ml-2 text-blue-600 hover:text-blue-800 text-xs"
                      data-notification-id={notification.id}
                    >
                      Mark read
                    </button>
                  <% end %>
                </div>
              </div>
            <% end %>
          </div>
        <% end %>
      </div>
      <!-- Dropdown Footer -->
      <div class="notification-footer px-4 py-3 border-t border-gray-200 bg-gray-50">
        <.link
          navigate={~p"/notifications"}
          class="view-all-link block text-center text-sm font-medium text-blue-600 hover:text-blue-800 transition-colors"
        >
          View all notifications
        </.link>
      </div>

      <style>
        .notification-dropdown {
          max-width: 90vw;
        }
        .notification-list-container::-webkit-scrollbar {
          width: 6px;
        }
        .notification-list-container::-webkit-scrollbar-track {
          background: #f1f5f9;
        }
        .notification-list-container::-webkit-scrollbar-thumb {
          background: #cbd5e1;
          border-radius: 3px;
        }
        .notification-list-container::-webkit-scrollbar-thumb:hover {
          background: #94a3b8;
        }
        @media (max-width: 640px) {
          .notification-dropdown {
            width: calc(100vw - 2rem);
            right: 1rem;
          }
        }
      </style>
    </div>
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
