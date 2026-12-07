defmodule SwitchbackWeb.LayoutsTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias Switchback.Learners.{Goal, Learner, Scope}
  alias SwitchbackWeb.CoreComponents
  alias SwitchbackWeb.Layouts

  @tabs ~w(profile gap path progress)

  defp shell(attrs \\ %{}) do
    assigns =
      Map.merge(
        %{flash: %{}, active: :path, done: [:profile, :gap], ribbon: nil},
        attrs
      )

    rendered_to_string(~H"""
    <Layouts.app flash={@flash} active={@active} done={@done} ribbon={@ribbon}>
      <h1 id="page-h1">Learning path</h1>
    </Layouts.app>
    """)
    |> LazyHTML.from_fragment()
  end

  defp text(doc, selector), do: doc |> LazyHTML.query(selector) |> LazyHTML.text()

  defp attribute(doc, selector, name),
    do: doc |> LazyHTML.query(selector) |> LazyHTML.attribute(name)

  test "the stage tabs are links in rubric order with their names: only the active one is the current page, done ones say so, none is disabled" do
    doc = shell()

    ids =
      doc
      |> LazyHTML.query("nav#stages a")
      |> Enum.flat_map(&LazyHTML.attribute(&1, "id"))

    assert ids == Enum.map(@tabs, &"stage-#{&1}")

    for {tab, name} <-
          Enum.zip(@tabs, ["Skill profile", "Goal & gap", "Learning path", "Progress check"]) do
      assert text(doc, "#stage-#{tab}") =~ name
    end

    assert attribute(doc, "nav#stages [aria-current]", "id") == ["stage-path"]
    assert text(doc, "#stage-profile") =~ "done"
    assert text(doc, "#stage-gap") =~ "done"
    refute text(doc, "#stage-progress") =~ "done"

    assert LazyHTML.query(doc, "nav#stages [disabled], nav#stages [aria-disabled]")
           |> Enum.count() == 0
  end

  test "Goal & gap is the current tab on its stage, and leads to the gap only once there is a goal" do
    assert attribute(shell(%{active: :gap}), "nav#stages [aria-current]", "id") == ["stage-gap"]
    assert attribute(scoped_shell(nil), "#stage-gap", "href") == ["/goal"]

    goal = %Goal{title: "Backend developer, Elixir", target_stack: "Learn Elixir"}
    assert attribute(scoped_shell(goal), "#stage-gap", "href") == ["/gap"]
  end

  test "skip links come first and point at the main content and the coach" do
    doc = shell()
    assert attribute(doc, "#skip-main", "href") == ["#main"]
    assert attribute(doc, "#skip-coach", "href") == ["#coach"]
    assert LazyHTML.query(doc, "main#main") |> Enum.count() == 1
    assert LazyHTML.query(doc, "#coach") |> Enum.count() == 1
  end

  test "flash renders as a status or alert notice with a close button" do
    doc = shell(%{flash: %{"info" => "Saved", "error" => "Nope"}})
    assert text(doc, "#flash-info") =~ "Saved"
    assert attribute(doc, "#flash-info", "role") == ["status"]
    assert attribute(doc, "#flash-error", "role") == ["alert"]
    assert LazyHTML.query(doc, "#flash-info button[aria-label=\"Close\"]") |> Enum.count() == 1
  end

  test "the connection bar sits under the shell and says which problem it is, replacing the generated flashes" do
    doc = shell()

    assert attribute(doc, "#conn-reconnecting", "role") == ["status"]
    assert text(doc, "#conn-reconnecting") =~ "what you do now saves once the connection is back"
    assert attribute(doc, "#conn-server-error", "role") == ["alert"]
    assert text(doc, "#conn-server-error") =~ "Switchback hit a problem on its side."

    assert LazyHTML.query(doc, "#client-error, #server-error, [class*=animate-spin]")
           |> Enum.empty?()
  end

  defp scoped_shell(goal, attrs \\ %{}) do
    learner = %Learner{display_name: "Ana", home_stack: "TypeScript (Node.js)"}

    assigns =
      Map.merge(
        %{flash: %{}, scope: %Scope{learner: learner}, goal: goal, active: :profile, link: true},
        attrs
      )

    rendered_to_string(~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@scope}
      goal={@goal}
      goal_link={@link}
      active={@active}
      done={[]}
    >
      <h1 id="page-h1">Skill profile</h1>
    </Layouts.app>
    """)
    |> LazyHTML.from_fragment()
  end

  describe "the bookmark ribbon" do
    test "marks exactly one stage tab, with the words for screen readers" do
      doc = shell(%{ribbon: :path})

      assert LazyHTML.query(doc, "nav#stages [data-ribbon]") |> Enum.count() == 1
      assert LazyHTML.query(doc, "#stage-path [data-ribbon]") |> Enum.count() == 1
      assert text(doc, "#stage-path") =~ ", continue here"
      refute text(doc, "#stage-progress") =~ "continue here"
    end

    test "on Progress check it is a Today marker, with the same words for screen readers" do
      doc = shell(%{ribbon: :progress})

      assert LazyHTML.query(doc, "#stage-progress #today-marker") |> Enum.count() == 1
      assert LazyHTML.query(doc, "nav#stages [data-ribbon]") |> Enum.count() == 0
      assert text(doc, "#stage-progress") =~ ", continue here"
    end
  end

  describe "stage_marks/2" do
    @none %{profile?: false, path?: false}

    test "the ribbon waits on Gap analysis until it is read, which hands it on to Learning path" do
      assert Layouts.stage_marks(@none) == %{done: [], ribbon: :gap}

      facts = %{@none | profile?: true}
      assert Layouts.stage_marks(facts, :profile) == %{done: [:profile], ribbon: :gap}
      assert Layouts.stage_marks(facts, :gap) == %{done: [:profile], ribbon: :path}
    end

    test "once a path exists the ribbon is on Progress check from every page" do
      facts = %{profile?: true, path?: true}

      for active <- [nil, :profile, :gap, :path, :progress] do
        assert Layouts.stage_marks(facts, active) ==
                 %{done: [:profile, :gap, :path], ribbon: :progress}
      end
    end
  end

  describe "the running head" do
    test "sits in the top bar as Your goal with its distance badge and Change goal, and no name or home stack" do
      goal = %Goal{title: "Learn Elixir", target_stack: "Learn Elixir"}
      doc = scoped_shell(goal)

      assert text(doc, "header #running-head") =~ ~r/Your goal:\s*Elixir/
      assert attribute(doc, "header #running-head #change-goal", "href") == ["/goal"]
      refute text(doc, "#running-head") =~ "Ana"
      refute text(doc, "#running-head") =~ "TypeScript (Node.js)"
      assert LazyHTML.query(doc, "main #running-head") |> Enum.empty?()
      assert LazyHTML.query(doc, "header #running-head [data-distance=far]") |> Enum.count() == 1
    end

    test "a goal with no measurable distance shows no badge" do
      doc = scoped_shell(%Goal{title: "Ship it", target_stack: nil})

      assert text(doc, "header #running-head") =~ "Ship it"
      assert LazyHTML.query(doc, "[data-distance]") |> Enum.empty?()
    end

    test "without a goal the bar says so and offers Set a goal" do
      doc = scoped_shell(nil)

      assert text(doc, "header #no-goal") =~ "No goal yet"
      assert attribute(doc, "header #no-goal #set-goal", "href") == ["/goal"]
      assert LazyHTML.query(doc, "#running-head") |> Enum.empty?()
    end

    test "on Goal itself it names the goal without a link back to Goal" do
      goal = %Goal{title: "Backend developer, Elixir", target_stack: "Learn Elixir"}
      doc = scoped_shell(goal, %{active: :gap, link: false})

      assert text(doc, "header #running-head") =~ "Backend developer, Elixir"
      assert LazyHTML.query(doc, "#change-goal, #set-goal") |> Enum.empty?()
    end
  end

  describe "input" do
    defp input_html(assigns) do
      rendered_to_string(~H"<CoreComponents.input {@a} />")
    end

    test "an error links the field by aria-describedby and sets aria-invalid, and only then" do
      field = %{id: "email", name: "email", label: "Email", value: ""}

      doc =
        %{a: Map.put(field, :errors, ["is blank"])} |> input_html() |> LazyHTML.from_fragment()

      assert attribute(doc, "#email", "aria-invalid") == ["true"]
      assert attribute(doc, "#email", "aria-describedby") == ["email-error"]
      assert text(doc, "#email-error") =~ "is blank"

      clean = %{a: Map.put(field, :errors, [])} |> input_html() |> LazyHTML.from_fragment()
      assert attribute(clean, "#email", "aria-invalid") == []
    end
  end
end
