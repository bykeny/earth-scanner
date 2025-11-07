defmodule Earthscanner.BDD.LoginTest do
  use ExUnit.Case
  use WhiteBread.Feature

  feature_file("features/login.feature")
  steps_module(Steps.LoginSteps)
end
