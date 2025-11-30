defmodule Steps.AccountDeletionSteps do
  use WhiteBread.Context
  use Hound.Helpers

  alias Earthscanner.{Accounts, Repo}
  alias Earthscanner.Accounts.User

  given_ ~r/^the database is clean for account deletion$/, fn state ->
    Repo.delete_all(User)
    {:ok, state}
  end

  given_ ~r/^a user exists with username "(?<username>[^"]+)" and password "(?<password>[^"]+)" for deletion$/,
    fn state, %{username: username, password: password} ->
      {:ok, user} =
        Accounts.create_user(%{
          username: username,
          password: password,
          email: "#{username}@example.com",
          phone: "+1234567890"
        })

      {:ok, Map.put(state, :user, user)}
    end

  given_ ~r/^I am logged in as "(?<username>[^"]+)" with password "(?<password>[^"]+)" for deletion$/,
    fn state, %{username: username, password: password} ->
      navigate_to("/login")
      fill_field({:id, "session_username"}, username)
      fill_field({:id, "session_password"}, password)
      submit_element({:id, "login-form"})
      :timer.sleep(500)
      {:ok, state}
    end

  when_ ~r/^I navigate to the settings page$/, fn state ->
    navigate_to("/settings")
    :timer.sleep(300)
    {:ok, state}
  end

  when_ ~r/^I open the delete account dialog$/, fn state ->
    find_element(:css, "[data-open-delete-modal]") |> click()
    :timer.sleep(200)
    {:ok, state}
  end

  when_ ~r/^I enter the password "(?<password>[^"]+)" for deletion$/, fn state, %{password: password} ->
    fill_field({:id, "account_delete_password"}, password)
    {:ok, state}
  end

  when_ ~r/^I submit the delete account form$/, fn state ->
    submit_element({:id, "delete-account-form"})
    :timer.sleep(800)
    {:ok, state}
  end

  then_ ~r/^I should be redirected to the home page$/, fn state ->
    current_url = current_url()
    assert String.contains?(current_url, "/")
    {:ok, state}
  end

  then_ ~r/^I should see the account deletion success message$/, fn state ->
    page_text = visible_page_text()
    assert String.contains?(page_text, "account and data have been deleted")
    {:ok, state}
  end

  then_ ~r/^I should remain on the settings page$/, fn state ->
    assert String.contains?(current_url(), "/settings")
    {:ok, state}
  end

  then_ ~r/^I should see a password error message$/, fn state ->
    page_text = visible_page_text()
    assert String.contains?(page_text, "Incorrect password")
    {:ok, state}
  end
end
