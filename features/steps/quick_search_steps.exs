defmodule QuickSearchSteps do
  use WhiteBread.Context
  use Hound.Helpers
  alias Earthscanner.Repo
  alias Earthscanner.Accounts
  alias Earthscanner.Accounts.User
  import Ecto.Query

  feature_starting_state fn _state ->
    Hound.start_session()
    %{}
  end

  scenario_finalize_state fn _state ->
    Hound.end_session()
    :ok
  end

  given_ ~r/^the database is clean$/, fn state ->
    Ecto.Adapters.SQL.Sandbox.checkout(Repo)
    Ecto.Adapters.SQL.Sandbox.mode(Repo, {:shared, self()})
    Repo.delete_all(User)
    {:ok, state}
  end

  given_ ~r/^a user exists with username "(?<username>[^"]+)" and password "(?<password>[^"]+)" and role "(?<role>[^"]+)"$/,
    fn state, %{username: username, password: password, role: role} ->
      {:ok, _user} = Accounts.create_user(%{
        username: username,
        password: password,
        email: "#{username}@example.com",
        phone: "+1234567890",
        role: role
      })
      {:ok, state}
    end

  given_ ~r/^I am on the home page$/, fn state ->
    navigate_to("http://localhost:4000")
    {:ok, state}
  end

  given_ ~r/^I am on the login page$/, fn state ->
    navigate_to("http://localhost:4000/login")
    {:ok, state}
  end

  when_ ~r/^I fill in "(?<field>[^"]+)" with "(?<value>[^"]+)"$/, fn state, %{field: field, value: value} ->
    element_id = case field do
      "username" -> "session_username"
      "password" -> "session_password"
      _ -> field
    end

    find_element(:id, element_id)
    |> fill_field(value)

    {:ok, state}
  end

  when_ ~r/^I submit the login form$/, fn state ->
    find_element(:id, "login-form")
    |> submit_element()

    # Wait for form submission to complete
    :timer.sleep(500)
    {:ok, state}
  end

  when_ ~r/^I fill in the search source with "(?<value>[^"]+)"$/, fn state, %{value: value} ->
    find_element(:css, "input[name='source']")
    |> fill_field(value)
    {:ok, state}
  end

  when_ ~r/^I fill in the search destination with "(?<value>[^"]+)"$/, fn state, %{value: value} ->
    find_element(:css, "input[name='destination']")
    |> fill_field(value)
    {:ok, state}
  end

  when_ ~r/^I submit the search form$/, fn state ->
    find_element(:css, "form.quick-search-form")
    |> submit_element()

    # Wait for navigation to complete
    :timer.sleep(500)
    {:ok, state}
  end

  then_ ~r/^I should see the quick search box$/, fn state ->
    # Check if the quick search form exists
    quick_search_form = find_element(:css, "form.quick-search-form")
    assert quick_search_form != nil, "Quick search form should be visible"
    {:ok, state}
  end

  then_ ~r/^I should not see the quick search box$/, fn state ->
    # Check if the quick search form does not exist
    try do
      find_element(:css, "form.quick-search-form")
      flunk("Quick search form should not be visible")
    rescue
      Hound.NoSuchElementError -> {:ok, state}
    end
  end

  then_ ~r/^I should be on the search results page$/, fn state ->
    current_url = current_url()
    assert current_url =~ ~r/\/trips\/search/, "Expected to be on search results page but got: #{current_url}"
    {:ok, state}
  end

  then_ ~r/^the search parameters should be passed correctly$/, fn state ->
    current_url = current_url()
    # Check if URL contains the search parameters
    assert current_url =~ "source=Paris", "Expected source parameter to be passed"
    assert current_url =~ "destination=Tokyo", "Expected destination parameter to be passed"
    {:ok, state}
  end
end
