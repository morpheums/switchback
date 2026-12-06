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
        %{flash: %{}, active: :path, done: [:profile, :gap], ribbon: nil, on_goal: false},
        attrs
      )

    rendered_to_string(~H"""
    <Layouts.app flash={@flash} active={@active} done={@done} ribbon={@ribbon} on_goal={@on_goal}>
      <h1 id="page-h1">Learning path</h1>
    </Layouts.app>
    """)
    |> LazyHTML.from_fragment()
  end

  defp text(doc, selector), do: doc |> LazyHTML.query(selector) |> LazyHTML.text()

  defp attribute(doc, selector, name),
    do: doc |> LazyHTML.query(selector) |> LazyHTML.attribute(name)

  test "the top bar has the four rubric tabs in order, as links" do
    doc = shell()

    ids =
      doc
      |> LazyHTML.query("nav#stages a")
      |> Enum.flat_map(&LazyHTML.attribute(&1, "id"))

    assert ids == Enum.map(@tabs, &"stage-#{&1}")

    assert text(doc, "#stage-profile") =~ "Skill profile"
    assert text(doc, "#stage-gap") =~ "Gap analysis"
    assert text(doc, "#stage-path") =~ "Learning path"
    assert text(doc, "#stage-progress") =~ "Progress check"
    assert attribute(doc, "nav#stages", "aria-label") == ["Stages"]
  end

  test "on the Goal page the Skill profile tab shows the trail" do
    doc = shell(%{active: nil, on_goal: true})
    assert LazyHTML.query(doc, "nav#stages [aria-current]") |> Enum.count() == 0
    assert attribute(doc, "#stage-profile", "data-trail") == [""]
    assert text(doc, "#stage-profile") =~ "you are on Goal"
    assert LazyHTML.query(doc, "nav#stages [data-trail]") |> Enum.count() == 1
  end

  test "off the Goal page no tab shows a trail" do
    assert LazyHTML.query(shell(), "nav#stages [data-trail]") |> Enum.count() == 0
  end

  test "only the active tab carries aria-current" do
    doc = shell()
    assert attribute(doc, "#stage-path", "aria-current") == ["page"]
    assert LazyHTML.query(doc, "nav#stages [aria-current]") |> Enum.count() == 1
  end

  test "done tabs say so in text, upcoming tabs do not, and no tab is disabled" do
    doc = shell()
    assert text(doc, "#stage-profile") =~ "done"
    assert text(doc, "#stage-gap") =~ "done"
    refute text(doc, "#stage-progress") =~ "done"

    assert LazyHTML.query(doc, "nav#stages [disabled], nav#stages [aria-disabled]")
           |> Enum.count() == 0
  end

  test "no active tab leaves every tab unmarked" do
    doc = shell(%{active: nil, done: []})
    assert LazyHTML.query(doc, "nav#stages [aria-current]") |> Enum.count() == 0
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
    assert text(doc, "#conn-reconnecting") =~ "Reconnecting to Switchback."
    assert text(doc, "#conn-reconnecting") =~ "what you do now saves once the connection is back"
    assert attribute(doc, "#conn-server-error", "role") == ["alert"]
    assert text(doc, "#conn-server-error") =~ "Switchback hit a problem on its side."

    assert LazyHTML.query(doc, "#client-error, #server-error, [class*=animate-spin]")
           |> Enum.empty?()
  end

  test "no daisyUI classes are rendered" do
    assigns = %{}
    html = rendered_to_string(~H"<Layouts.app flash={%{}}>x</Layouts.app>")
    refute html =~ ~r/class="([^"]*\s)?(btn|navbar|card|alert|toast|fieldset|base-\d+)(\s[^"]*)?"/
  end

  defp scoped_shell(goal, attrs \\ %{}) do
    learner = %Learner{display_name: "Ana", home_stack: "TypeScript (Node.js)"}
    assigns = Map.merge(%{flash: %{}, scope: %Scope{learner: learner}, goal: goal}, attrs)

    rendered_to_string(~H"""
    <Layouts.app flash={@flash} current_scope={@scope} goal={@goal} active={:profile} done={[]}>
      <h1 id="page-h1">Skill profile</h1>
    </Layouts.app>
    """)
    |> LazyHTML.from_fragment()
  end

  describe "the bookmark ribbon" do
    test "marks exactly one stage tab, with the words for screen readers" do
      doc = shell(%{ribbon: :progress})

      assert LazyHTML.query(doc, "nav#stages [data-ribbon]") |> Enum.count() == 1
      assert LazyHTML.query(doc, "#stage-progress [data-ribbon]") |> Enum.count() == 1
      assert text(doc, "#stage-progress") =~ ", continue here"
      refute text(doc, "#stage-path") =~ "continue here"
    end

    test "a page with nothing to continue, like Start, has none" do
      doc = shell()
      assert LazyHTML.query(doc, "[data-ribbon]") |> Enum.count() == 0
    end
  end

  describe "stage_marks/2" do
    @none %{profile?: false, path?: false}

    test "with nothing yet, nothing is done and the ribbon waits on Gap analysis" do
      assert Layouts.stage_marks(@none) == %{done: [], ribbon: :gap}
    end

    test "a profile is done; Gap analysis hands the ribbon on to Learning path" do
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
    test "names who, from and to, with the distance and a Change goal link" do
      goal = %Goal{title: "Backend developer, Elixir", target_stack: "Learn Elixir"}
      doc = scoped_shell(goal)

      assert text(doc, "#running-head") =~ "Ana"
      assert text(doc, "#running-head") =~ "TypeScript (Node.js)"
      assert text(doc, "#running-head") =~ "Backend developer, Elixir"
      assert LazyHTML.query(doc, "#running-head [data-distance=far]") |> Enum.count() == 1
      assert attribute(doc, "#running-head #change-goal", "href") == ["/goal"]
      assert LazyHTML.query(doc, "#no-goal") |> Enum.count() == 0
    end

    test "is absent without a goal, which offers Set a goal instead" do
      doc = scoped_shell(nil)

      assert LazyHTML.query(doc, "#running-head") |> Enum.count() == 0
      assert text(doc, "#no-goal") =~ "No goal yet"
      assert attribute(doc, "#no-goal #set-goal", "href") == ["/goal"]
    end

    test "is absent without a learner" do
      doc = shell()
      assert LazyHTML.query(doc, "#running-head, #no-goal") |> Enum.count() == 0
    end
  end

  test "the shell has a coach toggle for narrow screens and the folding column" do
    doc = shell()
    assert LazyHTML.query(doc, "button#coach-toggle[aria-controls=coach]") |> Enum.count() == 1
    assert LazyHTML.query(doc, "#frame[phx-hook]") |> Enum.count() == 1
  end

  describe "input" do
    defp input_html(assigns) do
      rendered_to_string(~H"<CoreComponents.input {@a} />")
    end

    test "an error links the field by aria-describedby and sets aria-invalid" do
      doc =
        input_html(%{
          a: %{id: "email", name: "email", label: "Email", value: "", errors: ["is blank"]}
        })
        |> LazyHTML.from_fragment()

      assert attribute(doc, "#email", "aria-invalid") == ["true"]
      assert attribute(doc, "#email", "aria-describedby") == ["email-error"]
      assert text(doc, "#email-error") =~ "is blank"
    end

    test "no error leaves out the aria attributes" do
      doc =
        input_html(%{a: %{id: "email", name: "email", label: "Email", value: "", errors: []}})
        |> LazyHTML.from_fragment()

      assert attribute(doc, "#email", "aria-invalid") == []
    end
  end
end
