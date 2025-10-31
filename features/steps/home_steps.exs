defmodule Steps.HomeSteps do
  use WhiteBread.Context
  use Hound.Helpers

  feature_starting_state fn _state ->
    Hound.start_session()
    %{}
  end

  scenario_finalize_state fn _state ->
    Hound.end_session()
    :ok
  end

  given_ ~r/^I am on the home page$/ do
    navigate_to("http://localhost:4000")
    {:ok, %{}}
  end

  then_ ~r/^I should see "([^"]+)"$/ do
    [expected] = Regex.run(~r/^I should see "([^"]+)"$/, "I should see \"Phoenix Framework\"")
    page_text = visible_page_text()

    assert page_text =~ expected
    {:ok, %{}}
  end
end
