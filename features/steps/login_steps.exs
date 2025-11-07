defmodule Steps.LoginSteps do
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

    {:ok, state}
  end

  then_ ~r/^I should see "(?<expected>[^"]+)"$/, fn state, %{expected: expected} ->
    page_text = visible_page_text()
    assert page_text =~ expected, "Expected to see '#{expected}' but got: #{page_text}"
    {:ok, state}
  end

  then_ ~r/^I should be logged in$/, fn state ->
    # Check if we're redirected away from login/register pages
    current_url = current_url()
    refute current_url =~ ~r/\/(login|register)$/,
      "Expected to be logged in but still on auth page: #{current_url}"
    {:ok, state}
  end

  then_ ~r/^I should remain on the login page$/, fn state ->
    current_url = current_url()
    assert current_url =~ ~r/\/login$/,
      "Expected to be on login page but got: #{current_url}"
    {:ok, state}
  end

  then_ ~r/^I should be on the registration page$/, fn state ->
    current_url = current_url()
    assert current_url =~ ~r/\/register$/,
      "Expected to be on registration page but got: #{current_url}"
    {:ok, state}
  end

  then_ ~r/^I should see a field for "(?<field>[^"]+)"$/, fn state, %{field: field} ->
    element_id = case field do
      "username" -> "session_username"
      "password" -> "session_password"
      _ -> field
    end

    element = find_element(:id, element_id)
    assert element != nil, "Expected to find field '#{field}'"
    {:ok, state}
  end

  then_ ~r/^I should see a "(?<button_text>[^"]+)" button$/, fn state, %{button_text: button_text} ->
    page_text = visible_page_text()
    assert page_text =~ button_text, "Expected to see button '#{button_text}'"
    {:ok, state}
  end

  then_ ~r/^I should see a link to "(?<link_text>[^"]+)"$/, fn state, %{link_text: link_text} ->
    page_text = visible_page_text()
    assert page_text =~ link_text, "Expected to see link '#{link_text}'"
    {:ok, state}
  end
end
