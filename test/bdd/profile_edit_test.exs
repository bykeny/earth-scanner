defmodule EarthscannerWeb.ProfileEditBDDTest do
  use ExUnit.Case
  use WhiteBread.Context

  feature_file("features/profile_edit.feature")
  scenario_contexts([Steps.ProfileEditSteps])
end
