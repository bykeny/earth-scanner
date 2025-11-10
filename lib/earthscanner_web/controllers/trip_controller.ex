defmodule EarthscannerWeb.TripController do
  use EarthscannerWeb, :controller

  def search(conn, params) do
    # Placeholder for search functionality - coming in Sprint 3
    render(conn, :search, params: params)
  end
end
