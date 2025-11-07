defmodule Earthscanner.BDD.RegistrationTest do
  use ExUnit.Case
  use WhiteBread.Feature

  feature_file("features/registration.feature")
  steps_module(Steps.RegistrationSteps)
end
