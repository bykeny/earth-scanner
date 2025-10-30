defmodule EarthscannerWeb.PageController do
  use EarthscannerWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
