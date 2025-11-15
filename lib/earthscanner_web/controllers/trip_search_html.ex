defmodule EarthscannerWeb.TripSearchHTML do
  use EarthscannerWeb, :html

  # Core UI components (input, button, etc.)
  import EarthscannerWeb.CoreComponents

  # Trip card component
  import EarthscannerWeb.TripComponents

  embed_templates "trip_search_html/*"
end
