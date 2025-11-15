defmodule EarthscannerWeb.Admin.TripHTML do
  use EarthscannerWeb, :html

  embed_templates "trip_html/*"

  def format_duration(minutes) when is_integer(minutes) do
    hours = div(minutes, 60)
    mins = rem(minutes, 60)

    cond do
      hours > 0 and mins > 0 -> "#{hours}h #{mins}m"
      hours > 0 -> "#{hours}h"
      true -> "#{mins}m"
    end
  end

  def format_duration(_), do: "N/A"
end
