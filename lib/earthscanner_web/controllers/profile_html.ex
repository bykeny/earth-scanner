defmodule EarthscannerWeb.ProfileHTML do
  use EarthscannerWeb, :html

  import EarthscannerWeb.Components.SearchHistoryComponent

  embed_templates "profile_html/*"

  @doc """
  Format a DateTime for display.
  """
  def format_datetime(%DateTime{} = datetime) do
    datetime
    |> DateTime.shift_zone!("Etc/UTC")
    |> Calendar.strftime("%B %d, %Y at %I:%M %p UTC")
  end

  def format_datetime(_), do: "N/A"

  @doc """
  Format a Date for display.
  """
  def format_date(%Date{} = date) do
    Calendar.strftime(date, "%B %d, %Y")
  end

  def format_date(_), do: "N/A"
end
