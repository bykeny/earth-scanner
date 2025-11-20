defmodule Earthscanner.SearchHistoryTest do
  use Earthscanner.DataCase

  import Ecto.Query

  alias Earthscanner.SearchHistory
  alias Earthscanner.SearchHistory.Search
  alias Earthscanner.AccountsFixtures
  alias Earthscanner.Repo

  describe "search_history" do
    setup do
      user = AccountsFixtures.user_fixture()
      %{user: user}
    end

    test "get_user_history/1 returns empty list for new user", %{user: user} do
      assert SearchHistory.get_user_history(user.id) == []
    end

    test "save_search/1 creates a search history entry", %{user: user} do
      attrs = %{
        user_id: user.id,
        source_city: "Paris",
        destination_city: "Berlin",
        filters: %{"transportation_mean" => "train"},
        search_date: Date.utc_today(),
        transportation_mean: "train"
      }

      assert {:ok, search} = SearchHistory.save_search(attrs)
      assert search.source_city == "Paris"
      assert search.destination_city == "Berlin"
      assert search.user_id == user.id
    end

    test "get_user_history/1 returns user's searches in reverse chronological order", %{
      user: user
    } do
      # Create first search
      {:ok, search1} =
        SearchHistory.save_search(%{
          user_id: user.id,
          source_city: "Paris",
          destination_city: "Berlin"
        })

      # Create second search
      {:ok, search2} =
        SearchHistory.save_search(%{
          user_id: user.id,
          source_city: "London",
          destination_city: "Amsterdam"
        })

      # Force different timestamps by updating search1 to be older
      from(s in SearchHistory.Search, where: s.id == ^search1.id)
      |> Repo.update_all(set: [inserted_at: ~U[2020-01-01 00:00:00Z]])

      # Force search2 to be newer
      from(s in SearchHistory.Search, where: s.id == ^search2.id)
      |> Repo.update_all(set: [inserted_at: ~U[2025-01-01 00:00:00Z]])

      history = SearchHistory.get_user_history(user.id)
      assert length(history) == 2

      # Most recent search should be first (search2)
      first_search = hd(history)
      assert first_search.source_city == "London"
      assert first_search.destination_city == "Amsterdam"
      assert first_search.id == search2.id

      # Oldest search should be last (search1)
      last_search = List.last(history)
      assert last_search.source_city == "Paris"
      assert last_search.destination_city == "Berlin"
      assert last_search.id == search1.id

      # Verify the ordering by timestamps
      assert DateTime.compare(first_search.inserted_at, last_search.inserted_at) == :gt
    end

    test "get_user_history/1 limits results to 5 searches", %{user: user} do
      # Create 7 searches
      1..7
      |> Enum.each(fn i ->
        SearchHistory.save_search(%{
          user_id: user.id,
          source_city: "City#{i}",
          destination_city: "Dest#{i}"
        })

        # Ensure different timestamps
        :timer.sleep(5)
      end)

      history = SearchHistory.get_user_history(user.id)
      assert length(history) == 5
    end

    test "save_search/1 maintains 5-search limit per user", %{user: user} do
      # Test the search limit functionality by creating searches over time
      # and verifying the cleanup works correctly

      # Create 5 initial searches
      search_ids =
        1..5
        |> Enum.map(fn i ->
          {:ok, search} =
            SearchHistory.save_search(%{
              user_id: user.id,
              source_city: "City#{i}",
              destination_city: "Dest#{i}"
            })

          search.id
        end)

      # Verify we have 5 searches
      all_searches = SearchHistory.get_user_history(user.id)
      assert length(all_searches) == 5

      # Force timestamp difference by updating the first search's timestamp to be much older
      oldest_search_id = hd(search_ids)

      from(s in SearchHistory.Search, where: s.id == ^oldest_search_id)
      |> Repo.update_all(set: [inserted_at: ~U[2020-01-01 00:00:00Z]])

      # Now add a 6th search - this should cause the oldest one to be deleted
      {:ok, sixth_search} =
        SearchHistory.save_search(%{
          user_id: user.id,
          source_city: "City6",
          destination_city: "Dest6"
        })

      # Check what's left in the database
      all_searches_after = SearchHistory.get_user_history(user.id)
      assert length(all_searches_after) == 5

      # The 6th search should be there
      remaining_cities = Enum.map(all_searches_after, & &1.source_city)
      assert "City6" in remaining_cities

      # The oldest search (City1) should have been deleted
      assert "City1" not in remaining_cities

      # Verify the exact count
      assert length(remaining_cities) == 5
    end

    test "get_user_history/1 only returns searches for specific user", %{user: user} do
      other_user = AccountsFixtures.user_fixture()

      # Create search for first user
      SearchHistory.save_search(%{
        user_id: user.id,
        source_city: "Paris",
        destination_city: "Berlin"
      })

      # Create search for second user
      SearchHistory.save_search(%{
        user_id: other_user.id,
        source_city: "London",
        destination_city: "Madrid"
      })

      user_history = SearchHistory.get_user_history(user.id)
      other_user_history = SearchHistory.get_user_history(other_user.id)

      assert length(user_history) == 1
      assert length(other_user_history) == 1
      assert hd(user_history).source_city == "Paris"
      assert hd(other_user_history).source_city == "London"
    end

    test "delete_search/1 removes a search", %{user: user} do
      {:ok, search} =
        SearchHistory.save_search(%{
          user_id: user.id,
          source_city: "Paris",
          destination_city: "Berlin"
        })

      assert {:ok, _deleted_search} = SearchHistory.delete_search(search)

      assert_raise Ecto.NoResultsError, fn ->
        SearchHistory.get_search!(search.id)
      end
    end

    test "clear_user_history/1 removes all searches for user", %{user: user} do
      other_user = AccountsFixtures.user_fixture()

      # Create searches for both users
      SearchHistory.save_search(%{
        user_id: user.id,
        source_city: "Paris",
        destination_city: "Berlin"
      })

      SearchHistory.save_search(%{
        user_id: user.id,
        source_city: "London",
        destination_city: "Madrid"
      })

      SearchHistory.save_search(%{
        user_id: other_user.id,
        source_city: "Rome",
        destination_city: "Milan"
      })

      {count, nil} = SearchHistory.clear_user_history(user.id)

      assert count == 2
      assert SearchHistory.get_user_history(user.id) == []
      assert length(SearchHistory.get_user_history(other_user.id)) == 1
    end

    test "changeset validates required fields" do
      changeset = SearchHistory.change_search(%Search{}, %{})

      assert changeset.valid? == false

      assert errors_on(changeset) == %{
               user_id: ["can't be blank"],
               source_city: ["can't be blank"],
               destination_city: ["can't be blank"]
             }
    end

    test "changeset validates city lengths", %{user: user} do
      attrs = %{
        user_id: user.id,
        # Too long
        source_city: String.duplicate("a", 101),
        # Too short
        destination_city: ""
      }

      changeset = SearchHistory.change_search(%Search{}, attrs)

      assert changeset.valid? == false
      assert "should be at most 100 character(s)" in errors_on(changeset).source_city
      assert "can't be blank" in errors_on(changeset).destination_city
    end

    test "changeset accepts valid filters", %{user: user} do
      attrs = %{
        user_id: user.id,
        source_city: "Paris",
        destination_city: "Berlin",
        filters: %{
          "transportation_mean" => "train",
          "date" => "2024-12-01",
          "sort_by" => "price"
        }
      }

      changeset = SearchHistory.change_search(%Search{}, attrs)
      assert changeset.valid? == true
    end
  end
end
