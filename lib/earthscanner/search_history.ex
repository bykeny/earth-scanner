defmodule Earthscanner.SearchHistory do
  @moduledoc """
  The SearchHistory context.
  """

  import Ecto.Query, warn: false
  alias Earthscanner.Repo
  alias Earthscanner.SearchHistory.Search

  @doc """
  Returns the list of search_history for a user.
  Limits to 5 most recent searches.

  ## Examples

      iex> get_user_history(1)
      [%Search{}, ...]

  """
  def get_user_history(user_id) do
    Search
    |> where([s], s.user_id == ^user_id)
    |> order_by([s], desc: s.inserted_at)
    |> limit(5)
    |> Repo.all()
  end

  @doc """
  Gets a single search.

  Raises `Ecto.NoResultsError` if the Search does not exist.

  ## Examples

      iex> get_search!(123)
      %Search{}

      iex> get_search!(456)
      ** (Ecto.NoResultsError)

  """
  def get_search!(id), do: Repo.get!(Search, id)

  @doc """
  Creates a search history entry.
  Automatically maintains a limit of 5 searches per user.

  ## Examples

      iex> save_search(%{field: value})
      {:ok, %Search{}}

      iex> save_search(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def save_search(attrs \\ %{}) do
    result =
      %Search{}
      |> Search.changeset(attrs)
      |> Repo.insert()

    case result do
      {:ok, search} ->
        # Maintain 5 search limit per user
        maintain_search_limit(search.user_id)
        {:ok, search}

      error ->
        error
    end
  end

  # Keep only 5 most recent searches for a user
  defp maintain_search_limit(user_id) do
    searches_to_keep =
      Search
      |> where([s], s.user_id == ^user_id)
      |> order_by([s], desc: s.inserted_at)
      |> limit(5)
      |> select([s], s.id)
      |> Repo.all()

    Search
    |> where([s], s.user_id == ^user_id)
    |> where([s], s.id not in ^searches_to_keep)
    |> Repo.delete_all()
  end

  @doc """
  Updates a search.

  ## Examples

      iex> update_search(search, %{field: new_value})
      {:ok, %Search{}}

      iex> update_search(search, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_search(%Search{} = search, attrs) do
    search
    |> Search.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a search.

  ## Examples

      iex> delete_search(search)
      {:ok, %Search{}}

      iex> delete_search(search)
      {:error, %Ecto.Changeset{}}

  """
  def delete_search(%Search{} = search) do
    Repo.delete(search)
  end

  @doc """
  Clears all search history for a user.

  ## Examples

      iex> clear_user_history(1)
      {5, nil}

  """
  def clear_user_history(user_id) do
    Search
    |> where([s], s.user_id == ^user_id)
    |> Repo.delete_all()
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking search changes.

  ## Examples

      iex> change_search(search)
      %Ecto.Changeset{data: %Search{}}

  """
  def change_search(%Search{} = search, attrs \\ %{}) do
    Search.changeset(search, attrs)
  end
end
