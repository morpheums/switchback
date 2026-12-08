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

  test "a text field's edge reaches 3:1 against white and the coach grey, and every field draws it" do
    css = File.read!("assets/css/app.css")
    assert css =~ "--color-line-control:"
    edge = luminance(css, "line-control")

    assert contrast(edge, luminance(css, "page")) >= 3.0
    assert contrast(edge, luminance(css, "coach")) >= 3.0

    fields =
      for path <- Path.wildcard("lib/**/*.ex"),
          line <- String.split(File.read!(path), "\n"),
          line =~ "focus:shadow-input-focus",
          do: {Path.basename(path), line =~ ~r/(^|[\s"])border-line-control\b/}

    assert length(fields) >= 9
    assert Enum.reject(fields, &elem(&1, 1)) == []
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

  # WCAG relative luminance of a theme colour, through OKLab to linear sRGB.
  defp luminance(css, name) do
    [l, c, h] =
      Regex.run(~r/--color-#{name}:\s*oklch\(([\d.]+)\s+([\d.]+)\s+([\d.]+)\)/, css,
        capture: :all_but_first
      )
      |> Enum.map(&String.to_float(if &1 =~ ".", do: &1, else: &1 <> ".0"))

    {a, b} = {c * :math.cos(h * :math.pi() / 180), c * :math.sin(h * :math.pi() / 180)}

    lms =
      Enum.map(
        [
          {0.3963377774, 0.2158037573},
          {-0.1055613458, -0.0638541728},
          {-0.0894841775, -1.2914855480}
        ],
        fn {x, y} -> :math.pow(l + x * a + y * b, 3) end
      )

    [lo, mo, so] = lms

    [
      4.0767416621 * lo - 3.3077115913 * mo + 0.2309699292 * so,
      -1.2684380046 * lo + 2.6097574011 * mo - 0.3413193965 * so,
      -0.0041960863 * lo - 0.7034186147 * mo + 1.7076147010 * so
    ]
    |> Enum.map(&min(max(&1, 0.0), 1.0))
    |> Enum.zip([0.2126, 0.7152, 0.0722])
    |> Enum.reduce(0.0, fn {v, w}, acc -> acc + v * w end)
  end

  defp contrast(a, b), do: (max(a, b) + 0.05) / (min(a, b) + 0.05)
end
