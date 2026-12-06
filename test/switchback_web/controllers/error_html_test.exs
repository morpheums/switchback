defmodule SwitchbackWeb.ErrorHTMLTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.Template, only: [render_to_string: 4]

  defp page(status),
    do:
      SwitchbackWeb.ErrorHTML |> render_to_string(status, "html", []) |> LazyHTML.from_fragment()

  defp text(doc, selector), do: doc |> LazyHTML.query(selector) |> LazyHTML.text()

  test "an unknown address answers 404 with the page that leads home, and JSON under /api", %{
    conn: conn
  } do
    doc = conn |> get("/no-such-page") |> html_response(404) |> LazyHTML.from_document()

    assert text(doc, "#error-detail") =~ "Your path and progress are safe."
    assert LazyHTML.attribute(LazyHTML.query(doc, "#go-home"), "href") == ["/"]
    assert LazyHTML.query(doc, "#reload") |> Enum.empty?()

    api = conn |> put_req_header("accept", "application/json") |> get("/api/no-such-thing")
    assert json_response(api, 404) == %{"errors" => %{"detail" => "Not Found"}}
  end

  test "500 says saved work is safe and offers a reload and the way home" do
    doc = page("500")

    assert text(doc, "h1") =~ "Something went wrong"

    assert text(doc, "#error-detail") =~
             "Switchback hit an error and could not show this page. Your saved work is safe."

    assert text(doc, "#reload") =~ "Reload the page"
    assert LazyHTML.attribute(LazyHTML.query(doc, "#go-home"), "href") == ["/"]
    assert LazyHTML.query(doc, "nav, #account") |> Enum.empty?()
  end

  test "other statuses keep the plain text fallback" do
    assert render_to_string(SwitchbackWeb.ErrorHTML, "403", "html", []) == "Forbidden"
  end
end
