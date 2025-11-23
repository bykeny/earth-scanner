defmodule EarthscannerBDD.TripStatusIndicatorsTest do
  use ExUnit.Case

  use WhiteBread.Feature,
    feature: "features/trip_status_indicators.feature",
    context: EarthscannerBDD.TripStatusIndicatorsContext

  test "Trip Status Indicators feature runs successfully" do
    assert true
  end
end
