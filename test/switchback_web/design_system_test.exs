defmodule SwitchbackWeb.DesignSystemTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.{Learners, Paths, Repo}
  alias Switchback.Learners.Scope
  alias Switchback.Skills.Skill

  # A tag ends at the first ">" that is not the end of a "|>" or "->" inside an attribute.
  @field_tag ~r/<(\.input|input|select|textarea)\b((?:[^>]|(?<=[|-])>)*)>/s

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
      for path <- Path.wildcard("{lib,dev_support}/**/*.{ex,heex}"),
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
      for path <- Path.wildcard("{lib,dev_support}/**/*.{ex,heex}"),
          source = File.read!(path),
          [_, tag, attrs] <- Regex.scan(@field_tag, source),
          text_field?(attrs),
          do:
            {"#{Path.basename(path)} <#{tag} #{field_id(attrs)}>",
             edged?(tag, attrs, source, css)}

    assert length(fields) >= 20
    assert for({field, false} <- fields, do: field) == []
  end

  test "each distance colour carries the badge's word at 4.5:1, and so its edge and bars at 3:1, on white and on the shell" do
    css = File.read!("assets/css/app.css")

    for distance <- ~w(close medium far),
        {token, ground} <- [
          {"distance-#{distance}", "page"},
          {"distance-#{distance}-on-dark", "shell"}
        ] do
      ratio = contrast(luminance(css, token), luminance(css, ground))
      assert ratio >= 4.5, "#{token} on #{ground} is #{Float.round(ratio, 2)}:1"
    end
  end

  test "app.css carries the theme and no daisyUI" do
    css = File.read!("assets/css/app.css")
    assert css =~ "@theme {"
    refute css =~ "daisyui"
    refute css =~ "@apply"
  end

  test "no old token name is used in lib" do
    old =
      ~r/\b(bg-bg|bg-surface|hover:bg-surface|bg-control(-hover)?|text-(badge|note|meta|prose|button-lg|section|display)|rounded-(hair|tail|tag|bar|inner|btn|btn-lg|seg|panel|card|family)|shadow-primary(-hover)?|primary-on-lvl)\b/

    hits =
      for path <- Path.wildcard("{lib,dev_support}/**/*.{ex,heex}"),
          line <- path |> File.read!() |> String.split("\n"),
          Regex.match?(old, line),
          do: path

    assert hits == []
  end

  describe "the five stage pages" do
    setup %{conn: conn} do
      {:ok, learner} = Learners.create_learner()
      scope = Scope.for_learner(learner)

      skills =
        for name <- ["Elixir", "Phoenix"] do
          slug = String.downcase(name)
          Repo.insert!(%Skill{name: name, slug: slug, kind: :tool, base_hours: 10.0})
        end

      [elixir | _] = skills

      {:ok, _} =
        Learners.record_profile_skill(scope, %{skill_id: elixir.id, level: 1, source: :github})

      {:ok, _} = Learners.set_time_budget(scope, %{weekdays: Enum.to_list(1..7)})

      {:ok, _} =
        Learners.set_goal(scope, %{
          kind: :role,
          title: "Backend developer, Elixir",
          skills: for(skill <- skills, do: %{skill_id: skill.id, target_level: 3})
        })

      {:ok, _} = Paths.current(scope)
      %{conn: init_test_session(conn, %{"learner_id" => learner.id})}
    end

    test "each head is bare: the h1 alone on the left, one status line and one row of buttons on the right",
         %{conn: conn} do
      for page <- ~w(/profile /goal /gap /path /progress) do
        {:ok, view, _html} = live(conn, page)
        doc = view |> render() |> LazyHTML.from_fragment()

        assert doc |> LazyHTML.query("#chapter > div:first-child > *") |> Enum.map(&tag/1) ==
                 ["h1"],
               page

        assert doc |> LazyHTML.query("#chapter > div:last-child > section") |> Enum.count() == 1,
               page

        assert doc
               |> LazyHTML.query("#chapter > div:last-child > section > *")
               |> Enum.map(&tag/1) ==
                 ["p", "div"],
               page
      end
    end

    test "card-head tools are 26 px and keep their fill: anthracite stays anthracite, Connect stays outline",
         %{conn: conn} do
      filled = [
        {"/profile", ~w(add-skill-toggle github-import-toggle confirm-all)},
        {"/goal", ~w(add-goal-skill-toggle)},
        {"/gap", ~w(add-goal-skill-toggle check-skips)},
        {"/path", ~w(budget-toggle history-toggle)},
        {"/progress", ~w(open-in-vscode)}
      ]

      for {page, ids} <- filled do
        {:ok, view, _html} = live(conn, page)
        doc = view |> render() |> LazyHTML.from_fragment()

        for id <- ids do
          classes =
            doc |> LazyHTML.query("##{id}") |> LazyHTML.attribute("class") |> Enum.join(" ")

          assert classes =~ "!h-[26px]", "#{page} ##{id}"
          assert classes =~ ~r/(?<![\w:-])bg-ink-2(?![\w-])/, "#{page} ##{id}"
        end
      end

      {:ok, view, _html} = live(conn, ~p"/progress")
      doc = view |> render() |> LazyHTML.from_fragment()
      connect = doc |> LazyHTML.query("#vscode-connect") |> LazyHTML.attribute("class") |> hd()

      assert connect =~ "!h-[26px]"
      assert connect =~ ~r/(?<![\w:-])border-ink(?![\w-])/
      refute connect =~ ~r/(?<![\w:-])bg-ink-2(?![\w-])/
      assert doc |> LazyHTML.query("#vscode-help.sr-only") |> Enum.count() == 1
    end
  end

  defp tag(node), do: node |> LazyHTML.tag() |> hd()

  defp text_field?(attrs) do
    case Regex.run(~r/\btype="([^"]+)"/, attrs) do
      [_, type] -> type not in ~w(hidden checkbox radio file submit range)
      nil -> true
    end
  end

  defp field_id(attrs) do
    case Regex.run(~r/\bid=("[^"]*"|\{[^}]*\})/, attrs) do
      [_, id] -> "id=#{id}"
      nil -> "(no id)"
    end
  end

  # A field's edge comes from its own classes, a class helper it calls, or the app.css rule for its class name.
  defp edged?(tag, attrs, source, css) do
    case Regex.run(~r/\bclass=("[^"]*"|(\{(?:[^{}]|(?2))*\}))/, attrs) do
      # A classless <.input> takes field_class/0, checked here on core_components' own raw <input> tags.
      nil -> tag == ".input"
      [_, expr, _] -> expr =~ "border-line-control" or helper_edged?(expr, source)
      [_, literal] -> literal =~ "border-line-control" or css_edged?(literal, css)
    end
  end

  defp helper_edged?(expr, source) do
    Enum.any?(Regex.scan(~r/\b([a-z_]+)\(\)/, expr), fn [_, name] ->
      case Regex.run(~r/\n  defp? #{name}\b.*?(?=\n  (?:defp? |attr |slot |@)|\z)/s, source) do
        [body] -> body =~ "border-line-control"
        nil -> false
      end
    end)
  end

  defp css_edged?(literal, css) do
    literal
    |> String.trim(~s("))
    |> String.split()
    |> Enum.any?(
      &(css =~ ~r/\.#{Regex.escape(&1)} \{[^}]*border: 1px solid var\(--color-line-control\)/)
    )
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
