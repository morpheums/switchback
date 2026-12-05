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
end
