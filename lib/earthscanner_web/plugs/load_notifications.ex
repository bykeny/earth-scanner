defmodule EarthscannerWeb.Plugs.LoadNotifications do
  @moduledoc """
  Plug to preload user notifications and unread count into conn assigns.
  This optimizes performance by loading notifications once per request
  instead of querying in the layout on every render.
  """

  import Plug.Conn
  alias Earthscanner.Notifications

  @doc """
  Initializes the plug with options.
  """
  def init(opts), do: opts

  @doc """
  Loads notifications and unread count for the current user.

  If a user is logged in (user_id in session), fetches:
  - Last 20 notifications for the user
  - Count of unread notifications

  Assigns them to conn as :notifications and :unread_count.
  """
  def call(conn, _opts) do
    user_id = get_session(conn, :user_id)

    if user_id do
      notifications = Notifications.list_user_notifications(user_id)
      unread_count = Notifications.get_unread_count(user_id)

      conn
      |> assign(:notifications, notifications)
      |> assign(:unread_count, unread_count)
    else
      conn
      |> assign(:notifications, [])
      |> assign(:unread_count, 0)
    end
  end
end
