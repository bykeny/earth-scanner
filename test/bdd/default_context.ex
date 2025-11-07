defmodule Earthscanner.BDD.DefaultContext do
  use WhiteBread.Context

  # This is the default starting state for all scenarios
  def feature_starting_state do
    %{}
  end
end
