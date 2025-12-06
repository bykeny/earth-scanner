defmodule EarthscannerWeb.NotificationController do
  use EarthscannerWeb, :controller

  alias Earthscanner.{Notifications, Repo}

  # Mark a single notification as read
  def mark_read(conn, %{"id" => notification_id}) do
    user_id = get_session(conn, :user_id)

    if user_id do
      notification_id = String.to_integer(notification_id)

      case Repo.get(Notifications.Notification, notification_id) do
        nil ->
          conn
          |> put_status(:not_found)
          |> json(%{error: "Notification not found"})

        notification ->
          # Ensure the notification belongs to the current user
          if notification.user_id == user_id do
            case Notifications.mark_as_read(notification) do
              {:ok, _notification} ->
                json(conn, %{status: "ok"})

              {:error, _changeset} ->
                conn
                |> put_status(:unprocessable_entity)
                |> json(%{error: "Failed to mark as read"})
            end
          else
            conn
            |> put_status(:forbidden)
            |> json(%{error: "Not authorized"})
          end
      end
    else
      conn
      |> put_status(:unauthorized)
      |> json(%{error: "Not authenticated"})
    end
  end

  # Mark all notifications as read for the current user
  def mark_all_read(conn, _params) do
    user_id = get_session(conn, :user_id)

    if user_id do
      {count, nil} = Notifications.mark_all_as_read(user_id)
      json(conn, %{status: "ok", count: count})
    else
      conn
      |> put_status(:unauthorized)
      |> json(%{error: "Not authenticated"})
    end
  end
end
