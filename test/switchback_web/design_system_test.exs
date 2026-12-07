defmodule SwitchbackWeb.DesignSystemTest do
  use SwitchbackWeb.ConnCase, async: false

  test "Source Sans 3 is served in both subsets, with its licence beside it", %{conn: conn} do
    assert conn |> get("/fonts/source-sans-3-latin.woff2") |> response(200)
    assert build_conn() |> get("/fonts/source-sans-3-latin-ext.woff2") |> response(200)

    licence = build_conn() |> get("/fonts/OFL.txt") |> response(200)
    assert licence =~ "SIL OPEN FONT LICENSE"
    assert licence =~ "Reserved Font Name 'Source'"
  end

  test "no plum hue is left in the theme, and signal red is used only by the primary button, the current tab and the you-are-here marks" do
    refute File.read!("assets/css/app.css") =~ ~r/oklch\([^)]*\s340\s*[)\/]/

    homes =
      for path <- Path.wildcard("lib/**/*.{ex,heex}"),
          File.read!(path) =~ ~r/-signal(-press)?\b/,
          do: Path.basename(path)

    assert Enum.sort(homes) == [
             "core_components.ex",
             "goal_chooser.ex",
             "layouts.ex",
             "level_line.ex",
             "schedule_chart.ex"
           ]
  end

  test "app.css carries the theme and no daisyUI" do
    css = File.read!("assets/css/app.css")
    assert css =~ "@theme {"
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
