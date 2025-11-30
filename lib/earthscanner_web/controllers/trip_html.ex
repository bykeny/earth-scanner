defmodule EarthscannerWeb.TripHTML do
  use EarthscannerWeb, :html
  import EarthscannerWeb.Components.RecommendationsComponent

  alias EarthscannerWeb.ReviewHTML

  embed_templates "trip_html/*"

  @doc """
  Formats duration in minutes to a readable string.
  """
  def format_duration(minutes) when is_integer(minutes) do
    hours = div(minutes, 60)
    remaining_minutes = rem(minutes, 60)

    cond do
      hours > 0 and remaining_minutes > 0 ->
        "#{hours}h #{remaining_minutes}m"

      hours > 0 ->
        "#{hours}h"

      true ->
        "#{remaining_minutes}m"
    end
  end

  def format_duration(_), do: "N/A"

  @doc """
  Formats a DateTime to a readable string.
  """
  def format_datetime(%DateTime{} = datetime) do
    datetime
    |> DateTime.shift_zone!("Etc/UTC")
    |> Calendar.strftime("%B %d, %Y at %I:%M %p UTC")
  end

  def format_datetime(_), do: "N/A"

  @doc """
  Formats a Date to a readable string.
  """
  def format_date(%Date{} = date) do
    Calendar.strftime(date, "%b %d, %Y")
  end

  def format_date(_), do: "N/A"

  @doc """
  Gets CSS classes for pollution level indicator.
  """
  def get_pollution_class(%Decimal{} = co2_pollution) do
    co2_pollution
    |> Decimal.to_float()
    |> get_pollution_class()
  end

  def get_pollution_class(co2_pollution) when is_number(co2_pollution) do
    cond do
      co2_pollution <= 50 -> "bg-green-100 text-green-800"
      co2_pollution <= 100 -> "bg-yellow-100 text-yellow-800"
      co2_pollution <= 200 -> "bg-orange-100 text-orange-800"
      true -> "bg-red-100 text-red-800"
    end
  end

  def get_pollution_class(_), do: "bg-gray-100 text-gray-800"

  @doc """
  Gets pollution level text.
  """
  def get_pollution_level(%Decimal{} = co2_pollution) do
    co2_pollution
    |> Decimal.to_float()
    |> get_pollution_level()
  end

  def get_pollution_level(co2_pollution) when is_number(co2_pollution) do
    cond do
      co2_pollution <= 50 -> "Low Impact"
      co2_pollution <= 100 -> "Medium Impact"
      co2_pollution <= 200 -> "High Impact"
      true -> "Very High Impact"
    end
  end

  def get_pollution_level(_), do: "Unknown"
end
