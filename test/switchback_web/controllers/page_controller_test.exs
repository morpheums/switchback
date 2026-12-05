defmodule SwitchbackWeb.PageControllerTest do
  use SwitchbackWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    html = html_response(conn, 200)
    assert LazyHTML.query(LazyHTML.from_document(html), "#home-start") |> Enum.count() == 1
  end
end
