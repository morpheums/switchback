defmodule SwitchbackWeb.ErrorHTMLTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.Template, only: [render_to_string: 4]

  defp page(status),
    do:
      SwitchbackWeb.ErrorHTML |> render_to_string(status, "html", []) |> LazyHTML.from_fragment()

  defp text(doc, selector), do: doc |> LazyHTML.query(selector) |> LazyHTML.text()

  test "404 says nothing is there, that progress is safe, and leads home" do
    doc = page("404")

    assert text(doc, "h1") =~ "Page not found"

    assert text(doc, "#error-detail") =~
             "There is nothing at this address. Your path and progress are safe."

    assert LazyHTML.attribute(LazyHTML.query(doc, "#go-home"), "href") == ["/"]
    assert LazyHTML.query(doc, "#reload") |> Enum.empty?()
  end

  test "500 says saved work is safe and offers a reload and the way home" do
    doc = page("500")

    assert text(doc, "h1") =~ "Something went wrong"

    assert text(doc, "#error-detail") =~
             "Switchback hit an error and could not show this page. Your saved work is safe."

    assert text(doc, "#reload") =~ "Reload the page"
    assert LazyHTML.attribute(LazyHTML.query(doc, "#go-home"), "href") == ["/"]
  end

  test "the page stands alone, under the shell band, with no stage tabs or session" do
    doc = page("500")

    assert LazyHTML.query(doc, "header #brand") |> Enum.count() == 1
    assert LazyHTML.query(doc, "nav, #account") |> Enum.empty?()
  end

  test "other statuses keep the plain text fallback" do
    assert render_to_string(SwitchbackWeb.ErrorHTML, "403", "html", []) == "Forbidden"
  end
end
