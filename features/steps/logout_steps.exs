defmodule Steps.LogoutSteps do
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

  given_ ~r/^a user exists with username "(?<username>[^"]+)" and password "(?<password>[^"]+)"$/,
    fn state, %{username: username, password: password} ->
      {:ok, _user} = Accounts.create_user(%{
        username: username,
        password: password,
        email: "#{username}@example.com",
        phone: "+1234567890",
        role: "regular"
      })
      {:ok, state}
    end

  given_ ~r/^I am on the login page$/, fn state ->
    navigate_to("http://localhost:4000/login")
    {:ok, state}
  end

  given_ ~r/^I am on the home page$/, fn state ->
    navigate_to("http://localhost:4000/")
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

  when_ ~r/^I click on "(?<link_text>[^"]+)"$/, fn state, %{link_text: link_text} ->
    find_element(:link_text, link_text)
    |> click()

    # Wait for action to complete
    :timer.sleep(500)
    {:ok, state}
  end

  then_ ~r/^I should see "(?<expected>[^"]+)"$/, fn state, %{expected: expected} ->
    page_text = visible_page_text()
    assert page_text =~ expected, "Expected to see '#{expected}' but got: #{page_text}"
    {:ok, state}
  end

  then_ ~r/^I should not see "(?<text>[^"]+)"$/, fn state, %{text: text} ->
    page_text = visible_page_text()
    refute page_text =~ text, "Expected not to see '#{text}' but it was found on page"
    {:ok, state}
  end

  then_ ~r/^I should not be logged in$/, fn state ->
    page_text = visible_page_text()
    assert page_text =~ "Login", "Expected to see 'Login' link (not logged in)"
    refute page_text =~ "Logout", "Expected not to see 'Logout' link (not logged in)"
    {:ok, state}
  end

  then_ ~r/^I should be logged in$/, fn state ->
    page_text = visible_page_text()
    assert page_text =~ "Logout", "Expected to see 'Logout' link (logged in)"
    {:ok, state}
  end
end
