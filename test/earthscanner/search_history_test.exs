defmodule Earthscanner.SearchHistoryTest do
  use Earthscanner.DataCase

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

    @tag :skip
    test "get_user_history/1 returns user's searches in reverse chronological order", %{
      user: user
    } do
      # Create searches with delays to ensure different timestamps
      {:ok, search1} =
        SearchHistory.save_search(%{
          user_id: user.id,
          source_city: "Paris",
          destination_city: "Berlin"
        })

      # Wait to ensure different timestamp
      Process.sleep(500)

      {:ok, search2} =
        SearchHistory.save_search(%{
          user_id: user.id,
          source_city: "London",
          destination_city: "Amsterdam"
        })

      history = SearchHistory.get_user_history(user.id)
      assert length(history) == 2

      # Most recent search should be first (search2)
      first_search = hd(history)
      assert first_search.source_city == "London"
      assert first_search.destination_city == "Amsterdam"

      # Oldest search should be last (search1)
      last_search = List.last(history)
      assert last_search.source_city == "Paris"
      assert last_search.destination_city == "Berlin"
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

    @tag :skip
    test "save_search/1 maintains 5-search limit per user", %{user: user} do
      # Create 6 searches to test the limit
      1..6
      |> Enum.each(fn i ->
        SearchHistory.save_search(%{
          user_id: user.id,
          source_city: "City#{i}",
          destination_city: "Dest#{i}"
        })

        # Delay to ensure different timestamps
        Process.sleep(200)
      end)

      # Should only have 5 searches remaining
      all_searches = SearchHistory.get_user_history(user.id)
      assert length(all_searches) == 5

      # The searches should be ordered by most recent first
      # So we should see City6, City5, City4, City3, City2 (City1 should be deleted)
      cities = Enum.map(all_searches, & &1.source_city)
      expected_cities = ["City6", "City5", "City4", "City3", "City2"]
      assert cities == expected_cities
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
