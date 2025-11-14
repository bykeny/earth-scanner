defmodule AdminNavigationSteps do
  use WhiteBread.Context
  use Hound.Helpers

  feature_starting_state fn _ ->
    Hound.start_session()
    %{user: nil}
  end

scenario_starting_state fn _state ->
  Hound.start_session()
  Ecto.Adapters.SQL.Sandbox.checkout(Earthscanner.Repo)
  Ecto.Adapters.SQL.Sandbox.mode(Earthscanner.Repo, {:shared, self()})

  # Clean users table before each scenario
  Earthscanner.Repo.delete_all(Earthscanner.Accounts.User)

  %{}
end

  scenario_finalize fn _status, _state ->
    Hound.end_session()
  end

  given_ ~r/^I am logged in as an admin$/, fn state ->
    navigate_to("/login")
    fill_field({:id, "email"}, "umid@gmail.com")
    fill_field({:id, "password"}, "admin_password") # use your real admin pass
    click({:id, "login_button"})
    {:ok, state}
  end

  given_ ~r/^I am logged in as a regular user$/, fn state ->
    navigate_to("/login")
    fill_field({:id, "email"}, "user@gmail.com")
    fill_field({:id, "password"}, "user_password")
    click({:id, "login_button"})
    {:ok, state}
  end

  when_ ~r/^I visit the homepage$/, fn state ->
    navigate_to("/")
    {:ok, state}
  end

  when_ ~r/^I visit "([^"]+)"$/, fn state, [path] ->
    navigate_to(path)
    {:ok, state}
  end

  when_ ~r/^I click "([^"]+)"$/, fn state, [text] ->
    find_element(:link_text, text) |> click()
    {:ok, state}
  end

  then_ ~r/^I should see "([^"]+)"$/, fn state, [text] ->
    assert page_source() =~ text
    {:ok, state}
  end

  then_ ~r/^I should not see "([^"]+)"$/, fn state, [text] ->
    refute page_source() =~ text
    {:ok, state}
  end

  then_ ~r/^I should be on "([^"]+)"$/, fn state, [expected_path] ->
    current_url = current_url()
    assert String.ends_with?(current_url, expected_path)
    {:ok, state}
  end

  then_ ~r/^the link "([^"]+)" should have class "([^"]+)"$/, fn state, [text, class] ->
    link = find_element(:link_text, text)
    actual_class = attribute_value(link, "class")
    assert String.contains?(actual_class, class)
    {:ok, state}
  end

  then_ ~r/^I should see all admin navigation links$/, fn state ->
    Enum.each(["My Trips", "Create Trip", "Future Trips", "Past Trips"], fn text ->
      assert page_source() =~ text
    end)
    {:ok, state}
  end
end
