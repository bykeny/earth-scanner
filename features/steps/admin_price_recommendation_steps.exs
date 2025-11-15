defmodule Earthscanner.AdminPriceRecommendationSteps do
  use Cabbage.Feature

  defgiven ~r/^I am logged in as an admin$/, _vars, _state do
    # TODO: Implement admin login step
    {:ok, %{}}
  end

  defgiven ~r/^I am on the new trip page$/, _vars, _state do
    # TODO: Navigate to new trip page
    {:ok, %{}}
  end

  defgiven ~r/^there are similar trips with prices "(?<prices>[^"]+)"$/, %{prices: prices}, _state do
    # Parse comma-separated prices and create trips
    price_list = String.split(prices, " and ") |> Enum.map(&String.trim/1)
    # TODO: Create trips with these prices
    {:ok, %{prices: price_list}}
  end

  defgiven ~r/^there are no similar trips$/, _vars, _state do
    # Ensure no trips exist that would match typical criteria
    {:ok, %{}}
  end

  defgiven ~r/^there are trips with different transports and durations:$/, %{table: table}, _state do
    # Parse the table and create trips with different characteristics
    trips_data = table |> Enum.map(fn row ->
      %{
        transport: row["transport"],
        source: row["source"],
        destination: row["destination"],
        duration: String.to_integer(row["duration"]),
        price: row["price"]
      }
    end)
    # TODO: Create trips based on this data
    {:ok, %{trips_data: trips_data}}
  end

  defwhen ~r/^I fill in the trip form with transportation "(?<transport>[^"]+)", source "(?<source>[^"]+)", destination "(?<dest>[^"]+)", departure time "(?<departure>[^"]+)", arrival time "(?<arrival>[^"]+)"$/, %{transport: transport, source: source, dest: dest, departure: departure, arrival: arrival}, _state do
    # TODO: Fill in the form fields
    {:ok, %{transport: transport, source: source, destination: dest, departure_time: departure, arrival_time: arrival}}
  end

  defwhen ~r/^I click the "(?<button>[^"]+)" button$/, %{button: button}, _state do
    # TODO: Click the specified button
    {:ok, %{clicked_button: button}}
  end

  defthen ~r/^I should see the recommendation section with price "(?<price>[^"]+)" and "(?<count>[^"]+)" similar trips$/, %{price: price, count: count}, _state do
    # TODO: Verify the recommendation section is visible with correct price and count
    {:ok, %{expected_price: price, expected_count: count}}
  end

  defthen ~r/^the "(?<button>[^"]+)" button should be (?<state>[^"]+)$/, %{button: button, state: state}, _state do
    # TODO: Check button state (enabled/disabled)
    {:ok, %{button: button, state: state}}
  end

  defthen ~r/^the price field should be filled with "(?<price>[^"]+)"$/, %{price: price}, _state do
    # TODO: Verify price field value
    {:ok, %{expected_price: price}}
  end

  defthen ~r/^I should see the message "(?<message>[^"]+)"$/, %{message: message}, _state do
    # TODO: Verify the message is displayed
    {:ok, %{expected_message: message}}
  end
end
