defmodule EarthscannerWeb.ProfileHTML do
  use EarthscannerWeb, :html

  import EarthscannerWeb.Components.SearchHistoryComponent

  embed_templates "profile_html/*"
end
