defmodule SwitchbackWeb.DesignSystemTest do
  use SwitchbackWeb.ConnCase, async: false

  test "Geist variable font is served from /fonts/", %{conn: conn} do
    conn = get(conn, "/fonts/GeistVF.woff2")
    assert response(conn, 200)
  end

  test "its licence ships beside the font", %{conn: conn} do
    conn = get(conn, "/fonts/OFL.txt")
    assert response(conn, 200) =~ "SIL OPEN FONT LICENSE"
  end

  test "app.css carries the theme and no daisyUI" do
    css = File.read!("assets/css/app.css")
    assert css =~ "@theme {"
    assert css =~ "--color-primary: oklch(0.36 0.147 340)"
    refute css =~ "daisyui"
    refute css =~ "@apply"
  end

  test "no old token name is used in lib" do
    old =
      ~r/\b(bg-bg|bg-surface|hover:bg-surface|text-(badge|note|meta|prose|button-lg|section|display)|rounded-(hair|tail|tag|bar|inner|btn|btn-lg|seg|panel|card|family)|shadow-primary(-hover)?|primary-on-lvl)\b/

    hits =
      for path <- Path.wildcard("lib/**/*.{ex,heex}"),
          line <- path |> File.read!() |> String.split("\n"),
          Regex.match?(old, line),
          do: path

    assert hits == []
  end
end
