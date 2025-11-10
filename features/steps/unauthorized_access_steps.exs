defmodule UnauthorizedAccessSteps do
  use WhiteBread.Context
  use Hound.Helpers

  feature_starting_state fn _ ->
    Hound.start_session()
    %{}
  end

  scenario_finalize fn _status, _state ->
    Hound.end_session()
  end

  # --- Given steps ---

  given_ ~r/^the database has an admin user and a regular user$/, fn state ->
    # Optional: seed DB or assume existing users
    {:ok, state}
  end

  given_ ~r/^I am not logged in$/, fn state ->
    navigate_to("/logout")
    {:ok, state}
  end

  given_ ~r/^I am logged in as a regular user$/, fn state ->
    navigate_to("/login")
    fill_field({:css, "#email"}, "user@gmail.com")
    fill_field({:css, "#password"}, "user_password")
    click({:css, "#login_button"})
    {:ok, state}
  end

  given_ ~r/^I manually modify my session to impersonate admin$/, fn state ->
    execute_script("document.cookie = 'user_id=1';") # fake injection
    {:ok, state}
  end

  # --- When steps ---

  when_ ~r/^I visit "([^"]+)"$/, fn state, [path] ->
    navigate_to(path)
    {:ok, state}
  end

  # --- Then steps ---

  then_ ~r/^I should be redirected to "([^"]+)"$/, fn state, [expected_path] ->
    current = current_url()
    assert String.ends_with?(current, expected_path),
           "Expected redirect to #{expected_path}, got #{current}"
    {:ok, state}
  end

  then_ ~r/^I should see "([^"]+)"$/, fn state, [text] ->
    assert page_source() =~ text
    {:ok, state}
  end
end
