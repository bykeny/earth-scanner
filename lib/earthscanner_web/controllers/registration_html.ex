defmodule EarthscannerWeb.RegistrationHTML do
  use EarthscannerWeb, :html

  # ✅ Import UI components (includes flash_group, form, input, button, etc.)
  import EarthscannerWeb.CoreComponents

  embed_templates "registration_html/*"
end
