defmodule EarthscannerWeb.PageControllerTest do
  use EarthscannerWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ "Explore"
  end
end
