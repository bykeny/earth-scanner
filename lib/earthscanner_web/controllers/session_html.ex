defmodule EarthscannerWeb.SessionHTML do
  use EarthscannerWeb, :html

  # ✅ This automatically loads .heex templates from:
  # lib/earthscanner_web/controllers/session_html/*
  embed_templates "session_html/*"
end
