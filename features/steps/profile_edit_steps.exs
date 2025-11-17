defmodule Steps.ProfileEditSteps do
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

  given_ ~r/^a user exists with username "(?<username>[^"]+)" and password "(?<password>[^"]+)" with full profile data$/,
    fn state, %{username: username, password: password} ->
      {:ok, user} = Accounts.create_user(%{
        username: username,
        password: password,
        email: "#{username}@example.com",
        phone: "+1234567890",
        name: "John",
        last_name: "Doe",
        birthdate: ~D[1990-05-15],
        nationality: "American",
        address: "123 Main St",
        role: "regular"
      })
      {:ok, Map.put(state, :test_user, user)}
    end

  given_ ~r/^a user exists with email "(?<email>[^"]+)"$/, fn state, %{email: email} ->
    {:ok, _user} = Accounts.create_user(%{
      username: "otheruser",
      password: "password123",
      email: email,
      phone: "+1111111111"
    })
    {:ok, state}
  end

  given_ ~r/^I am logged in as "(?<username>[^"]+)" with password "(?<password>[^"]+)"$/,
    fn state, %{username: username, password: password} ->
      navigate_to("/login")
      fill_field({:id, "user_username"}, username)
      fill_field({:id, "user_password"}, password)
      click({:id, "login-button"})
      :timer.sleep(500)
      {:ok, state}
    end

  given_ ~r/^I am not logged in$/, fn state ->
    navigate_to("/")
    # Ensure no session exists
    {:ok, state}
  end

  when_ ~r/^I navigate to the profile page$/, fn state ->
    navigate_to("/profile")
    :timer.sleep(300)
    {:ok, state}
  end

  when_ ~r/^I navigate to the profile edit page$/, fn state ->
    navigate_to("/profile/edit")
    :timer.sleep(500)
    {:ok, state}
  end

  when_ ~r/^I try to navigate to the profile edit page$/, fn state ->
    navigate_to("/profile/edit")
    :timer.sleep(500)
    {:ok, state}
  end

  when_ ~r/^I click on "Edit Profile"$/, fn state ->
    click({:link_text, "Edit Profile"})
    :timer.sleep(500)
    {:ok, state}
  end

  when_ ~r/^I fill in "(?<field>[^"]+)" with "(?<value>[^"]+)"$/, fn state, %{field: field, value: value} ->
    element_id = "user_#{field}"
    fill_field({:id, element_id}, value)
    {:ok, state}
  end

  when_ ~r/^I fill in "birthdate" with a future date$/, fn state ->
    future_date = Date.add(Date.utc_today(), 30) |> Date.to_string()
    fill_field({:id, "user_birthdate"}, future_date)
    {:ok, state}
  end

  when_ ~r/^I clear the field "(?<field>[^"]+)"$/, fn state, %{field: field} ->
    element_id = "user_#{field}"
    clear_field({:id, element_id})
    {:ok, state}
  end

  when_ ~r/^I submit the profile edit form$/, fn state ->
    submit_element({:css, "form#profile-form"})
    :timer.sleep(1000)
    {:ok, state}
  end

  then_ ~r/^I should be on the profile edit page$/, fn state ->
    current_url = current_url()
    assert String.contains?(current_url, "/profile/edit")
    {:ok, state}
  end

  then_ ~r/^I should see the profile edit form$/, fn state ->
    assert element_displayed?({:id, "profile-form"})
    {:ok, state}
  end

  then_ ~r/^the form field "(?<field>[^"]+)" should contain "(?<value>[^"]+)"$/,
    fn state, %{field: field, value: value} ->
      element_id = "user_#{field}"
      element = find_element(:id, element_id)
      assert attribute_value(element, "value") == value
      {:ok, state}
    end

  then_ ~r/^the username field should display "(?<username>[^"]+)" as read-only$/,
    fn state, %{username: username} ->
      page_text = page_text()
      assert String.contains?(page_text, username)
      assert String.contains?(page_text, "Username cannot be changed")
      {:ok, state}
    end

  then_ ~r/^the username field should be read-only$/, fn state ->
    page_text = page_text()
    assert String.contains?(page_text, "Username cannot be changed")
    {:ok, state}
  end

  then_ ~r/^I should see "(?<message>[^"]+)"$/, fn state, %{message: message} ->
    page_text = page_text()
    assert String.contains?(page_text, message)
    {:ok, state}
  end

  then_ ~r/^I should be redirected to the profile page$/, fn state ->
    :timer.sleep(1000)
    current_url = current_url()
    assert String.contains?(current_url, "/profile")
    refute String.contains?(current_url, "/profile/edit")
    {:ok, state}
  end

  then_ ~r/^I should be redirected to the login page$/, fn state ->
    :timer.sleep(500)
    current_url = current_url()
    assert String.contains?(current_url, "/login")
    {:ok, state}
  end

  then_ ~r/^I should remain on the profile edit page$/, fn state ->
    current_url = current_url()
    assert String.contains?(current_url, "/profile/edit")
    {:ok, state}
  end

  then_ ~r/^my profile should show the updated information$/, fn state ->
    # Navigate to profile page and check updated information
    navigate_to("/profile")
    :timer.sleep(500)
    page_text = page_text()
    assert String.contains?(page_text, "Jane")
    assert String.contains?(page_text, "Smith")
    assert String.contains?(page_text, "jane.smith@example.com")
    {:ok, state}
  end

  then_ ~r/^I should see validation errors for required fields$/, fn state ->
    page_text = page_text()
    assert String.contains?(page_text, "can't be blank")
    {:ok, state}
  end

  then_ ~r/^the form should highlight the fields with errors$/, fn state ->
    # Check for error styling or messages near form fields
    page_text = page_text()
    assert String.contains?(page_text, "must be a valid email") or
           String.contains?(page_text, "must be a valid phone number")
    {:ok, state}
  end
end
