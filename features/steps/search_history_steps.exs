defmodule SearchHistorySteps do
  use WhiteBread.Context
  use Hound.Helpers

  alias Earthscanner.{Accounts, SearchHistory}

  # Background steps
  given_ ~r/^I am a registered user$/, fn state ->
    user = Accounts.register_user(%{
      email: "test@example.com",
      password: "password123456",
      full_name: "Test User",
      role: "user"
    })
    {:ok, %{state | user: user}}
  end

  given_ ~r/^I am an admin user$/, fn state ->
    {:ok, admin} = Accounts.register_user(%{
      email: "admin@example.com",
      password: "password123456",
      full_name: "Admin User",
      role: "admin"
    })
    {:ok, %{state | user: admin}}
  end

  given_ ~r/^I am logged in$/, fn state ->
    navigate_to("/login")
    fill_field({:name, "user[email]"}, state.user.email)
    fill_field({:name, "user[password]"}, "password123456")
    click({:name, "login_submit"})

    # Wait for redirect after login
    :timer.sleep(1000)
    {:ok, state}
  end

  given_ ~r/^I am not logged in$/, fn state ->
    # Ensure we're not logged in by navigating to logout
    navigate_to("/logout")
    :timer.sleep(500)
    {:ok, state}
  end

  # Search history setup steps
  given_ ~r/^I have performed some searches in the past$/, fn state ->
    {:ok, _} = SearchHistory.save_search(%{
      user_id: state.user.id,
      source_city: "Paris",
      destination_city: "Berlin",
      filters: %{"transportation_mean" => "train"}
    })
    {:ok, _} = SearchHistory.save_search(%{
      user_id: state.user.id,
      source_city: "London",
      destination_city: "Amsterdam"
    })
    {:ok, _} = SearchHistory.save_search(%{
      user_id: state.user.id,
      source_city: "Rome",
      destination_city: "Milan"
    })
    {:ok, state}
  end

  given_ ~r/^I have performed a search for "([^"]*)" to "([^"]*)"$/, fn state, [source, destination] ->
    {:ok, search} = SearchHistory.save_search(%{
      user_id: state.user.id,
      source_city: source,
      destination_city: destination
    })
    {:ok, %{state | current_search: search}}
  end

  given_ ~r/^I have performed more than 5 searches$/, fn state ->
    # Create 7 searches to test the 5-search limit
    searches = [
      {"Paris", "Berlin"},
      {"London", "Amsterdam"},
      {"Rome", "Milan"},
      {"Madrid", "Barcelona"},
      {"Vienna", "Prague"},
      {"Budapest", "Bucharest"},
      {"Stockholm", "Oslo"}
    ]

    Enum.each(searches, fn {source, dest} ->
      SearchHistory.save_search(%{
        user_id: state.user.id,
        source_city: source,
        destination_city: dest
      })
      # Small delay to ensure different timestamps
      :timer.sleep(10)
    end)

    {:ok, state}
  end

  given_ ~r/^I have performed multiple searches$/, fn state ->
    {:ok, _} = SearchHistory.save_search(%{
      user_id: state.user.id,
      source_city: "Paris",
      destination_city: "Berlin"
    })
    {:ok, _} = SearchHistory.save_search(%{
      user_id: state.user.id,
      source_city: "London",
      destination_city: "Amsterdam"
    })
    {:ok, _} = SearchHistory.save_search(%{
      user_id: state.user.id,
      source_city: "Rome",
      destination_city: "Milan"
    })
    {:ok, state}
  end

  given_ ~r/^I have never performed any searches$/, fn state ->
    # Clear any existing searches
    SearchHistory.clear_user_history(state.user.id)
    {:ok, state}
  end

  given_ ~r/^another user has performed searches$/, fn state ->
    {:ok, other_user} = Accounts.register_user(%{
      email: "other@example.com",
      password: "password123456",
      full_name: "Other User",
      role: "user"
    })

    SearchHistory.save_search(%{
      user_id: other_user.id,
      source_city: "Tokyo",
      destination_city: "Osaka"
    })

    {:ok, %{state | other_user: other_user}}
  end

  given_ ~r/^I have performed a search with specific filters$/, fn state ->
    {:ok, _} = SearchHistory.save_search(%{
      user_id: state.user.id,
      source_city: "Paris",
      destination_city: "Berlin",
      filters: %{"transportation_mean" => "train", "max_price" => "200"}
    })
    {:ok, state}
  end

  # Action steps
  when_ ~r/^I visit my profile page$/, fn state ->
    navigate_to("/profile")
    :timer.sleep(1000)
    {:ok, state}
  end

  when_ ~r/^I try to access the profile page$/, fn state ->
    navigate_to("/profile")
    :timer.sleep(1000)
    {:ok, state}
  end

  when_ ~r/^I click on the "([^"]*) → ([^"]*)" search in my history$/, fn state, [source, destination] ->
    search_link = find_element(:link_text, "#{source} → #{destination}")
    click(search_link)
    :timer.sleep(1000)
    {:ok, state}
  end

  when_ ~r/^I click "Remove" on a specific search in my history$/, fn state ->
    # Find the first remove button and click it
    remove_button = find_element(:css, "[data-testid='remove-search']")
    click(remove_button)
    :timer.sleep(1000)
    {:ok, state}
  end

  when_ ~r/^I click "Clear All History"$/, fn state ->
    clear_all_button = find_element(:css, "[data-testid='clear-all-history']")
    click(clear_all_button)
    :timer.sleep(1000)
    {:ok, state}
  end

  # Assertion steps
  then_ ~r/^I should see my recent searches listed$/, fn state ->
    page_text = page_text()
    assert String.contains?(page_text, "Recent Searches")
    {:ok, state}
  end

  then_ ~r/^I should see up to 5 recent searches$/, fn state ->
    search_items = find_all_elements(:css, "[data-testid='search-history-item']")
    assert length(search_items) <= 5
    {:ok, state}
  end

  then_ ~r/^each search should show source and destination cities$/, fn state ->
    page_text = page_text()
    assert String.contains?(page_text, "→")
    {:ok, state}
  end

  then_ ~r/^I should be taken to the search results page$/, fn state ->
    current_path = current_path()
    assert String.contains?(current_path, "/search")
    {:ok, state}
  end

  then_ ~r/^I should see the search results for "([^"]*)" to "([^"]*)"$/, fn state, [source, destination] ->
    page_text = page_text()
    assert String.contains?(page_text, source)
    assert String.contains?(page_text, destination)
    {:ok, state}
  end

  then_ ~r/^I should see only my 5 most recent searches$/, fn state ->
    search_items = find_all_elements(:css, "[data-testid='search-history-item']")
    assert length(search_items) == 5

    # Verify we see the most recent ones
    page_text = page_text()
    assert String.contains?(page_text, "Stockholm → Oslo")
    assert String.contains?(page_text, "Budapest → Bucharest")
    # Should not see the oldest ones
    refute String.contains?(page_text, "Paris → Berlin")
    {:ok, state}
  end

  then_ ~r/^older searches should not be visible$/, fn state ->
    page_text = page_text()
    refute String.contains?(page_text, "Paris → Berlin")
    {:ok, state}
  end

  then_ ~r/^that search should be removed from my history$/, fn state ->
    # Check that the search count decreased
    search_items = find_all_elements(:css, "[data-testid='search-history-item']")
    assert length(search_items) == 2  # Started with 3, removed 1
    {:ok, state}
  end

  then_ ~r/^other searches should remain in my history$/, fn state ->
    search_items = find_all_elements(:css, "[data-testid='search-history-item']")
    assert length(search_items) > 0
    {:ok, state}
  end

  then_ ~r/^I should see a confirmation message$/, fn state ->
    page_text = page_text()
    assert String.contains?(page_text, "removed") or String.contains?(page_text, "Cleared")
    {:ok, state}
  end

  then_ ~r/^all searches should be removed from my history$/, fn state ->
    search_items = find_all_elements(:css, "[data-testid='search-history-item']")
    assert length(search_items) == 0
    {:ok, state}
  end

  then_ ~r/^I should see "No recent searches found"$/, fn state ->
    page_text = page_text()
    assert String.contains?(page_text, "No recent searches found")
    {:ok, state}
  end

  then_ ~r/^I should not see any search history items$/, fn state ->
    search_items = find_all_elements(:css, "[data-testid='search-history-item']")
    assert length(search_items) == 0
    {:ok, state}
  end

  then_ ~r/^I should not see a "Clear All History" button$/, fn state ->
    clear_buttons = find_all_elements(:css, "[data-testid='clear-all-history']")
    assert length(clear_buttons) == 0
    {:ok, state}
  end

  then_ ~r/^I should only see my own search history$/, fn state ->
    page_text = page_text()
    # Should not see other user's Tokyo-Osaka search
    refute String.contains?(page_text, "Tokyo → Osaka")
    {:ok, state}
  end

  then_ ~r/^I should not see other users' searches$/, fn state ->
    page_text = page_text()
    refute String.contains?(page_text, "Tokyo → Osaka")
    {:ok, state}
  end

  then_ ~r/^I should not see a search history section$/, fn state ->
    page_text = page_text()
    refute String.contains?(page_text, "Recent Searches")
    {:ok, state}
  end

  then_ ~r/^I should only see admin-specific profile information$/, fn state ->
    page_text = page_text()
    assert String.contains?(page_text, "Account Information")
    {:ok, state}
  end

  then_ ~r/^I should see the search with its applied filters$/, fn state ->
    page_text = page_text()
    assert String.contains?(page_text, "Paris → Berlin")
    # Check that filter information is somehow displayed
    assert String.contains?(page_text, "train") or String.contains?(page_text, "Train")
    {:ok, state}
  end

  then_ ~r/^when I click on that search, the filters should be applied$/, fn state ->
    search_link = find_element(:link_text, "Paris → Berlin")
    click(search_link)
    :timer.sleep(1000)

    # Verify filters are applied in the search form
    page_text = page_text()
    assert String.contains?(page_text, "train") or String.contains?(page_text, "Train")
    {:ok, state}
  end

  then_ ~r/^I should be redirected to the login page$/, fn state ->
    current_path = current_path()
    assert String.contains?(current_path, "/login")
    {:ok, state}
  end

  then_ ~r/^I should see an authentication error message$/, fn state ->
    page_text = page_text()
    assert String.contains?(page_text, "must be logged in") or
           String.contains?(page_text, "Please log in")
    {:ok, state}
  end
end
