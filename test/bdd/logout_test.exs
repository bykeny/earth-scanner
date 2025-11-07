defmodule Earthscanner.BDD.LogoutTest do
  use ExUnit.Case
  use WhiteBread.Feature

  feature_file("features/logout.feature")
  steps_module(Steps.LogoutSteps)
end
