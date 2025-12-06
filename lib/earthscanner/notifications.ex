defmodule Earthscanner.Notifications do
  @moduledoc """
  The Notifications context.
  """

  import Ecto.Query, warn: false
  alias Earthscanner.Repo
  alias Earthscanner.Notifications.Notification

  @doc """
  Returns the last 20 notifications for a user, ordered by most recent first.

  ## Examples

      iex> list_user_notifications(123)
      [%Notification{}, ...]

      iex> list_user_notifications(123, limit: 10)
      [%Notification{}, ...]

  """
  def list_user_notifications(user_id, opts \\ []) do
    limit = Keyword.get(opts, :limit, 20)

    Notification
    |> where([n], n.user_id == ^user_id)
    |> order_by([n], desc: n.inserted_at)
    |> limit(^limit)
    |> Repo.all()
  end

  @doc """
  Returns the count of unread notifications for a user.

  ## Examples

      iex> count_unread_notifications(123)
      5

  """
  def count_unread_notifications(user_id) do
    Notification
    |> where([n], n.user_id == ^user_id and n.read == false)
    |> Repo.aggregate(:count, :id)
  end

  @doc """
  Alias for count_unread_notifications/1.
  Returns the count of unread notifications for a user.

  ## Examples

      iex> get_unread_count(123)
      5

  """
  def get_unread_count(user_id), do: count_unread_notifications(user_id)

  @doc """
  Gets a single notification.

  Raises `Ecto.NoResultsError` if the Notification does not exist.

  ## Examples

      iex> get_notification!(123)
      %Notification{}

  """
  def get_notification!(id), do: Repo.get!(Notification, id)

  @doc """
  Creates a notification.

  ## Examples

      iex> create_notification(%{user_id: 1, message: "Hello"})
      {:ok, %Notification{}}

      iex> create_notification(%{bad_field: "value"})
      {:error, %Ecto.Changeset{}}

  """
  def create_notification(attrs \\ %{}) do
    %Notification{}
    |> Notification.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Marks a notification as read.

  Accepts either a Notification struct or a notification ID.

  ## Examples

      iex> mark_as_read(notification)
      {:ok, %Notification{}}

      iex> mark_as_read(123)
      {:ok, %Notification{}}

  """
  def mark_as_read(%Notification{} = notification) do
    notification
    |> Notification.changeset(%{read: true})
    |> Repo.update()
  end

  def mark_as_read(notification_id) when is_integer(notification_id) do
    notification = get_notification!(notification_id)
    mark_as_read(notification)
  end

  @doc """
  Marks all notifications as read for a user.

  ## Examples

      iex> mark_all_as_read(123)
      {5, nil}

  """
  def mark_all_as_read(user_id) do
    Notification
    |> where([n], n.user_id == ^user_id and n.read == false)
    |> Repo.update_all(set: [read: true, updated_at: DateTime.utc_now()])
  end

  @doc """
  Deletes a notification.

  ## Examples

      iex> delete_notification(notification)
      {:ok, %Notification{}}

      iex> delete_notification(notification)
      {:error, %Ecto.Changeset{}}

  """
  def delete_notification(%Notification{} = notification) do
    Repo.delete(notification)
  end

  @doc """
  Deletes all notifications older than the specified number of days.

  ## Examples

      iex> delete_old_notifications(30)
      {10, nil}

  """
  def delete_old_notifications(days) do
    cutoff_date = DateTime.utc_now() |> DateTime.add(-days * 24 * 60 * 60, :second)

    Notification
    |> where([n], n.inserted_at < ^cutoff_date)
    |> Repo.delete_all()
  end
end
