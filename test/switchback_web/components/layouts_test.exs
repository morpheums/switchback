defmodule SwitchbackWeb.LayoutsTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias Switchback.Learners.{Goal, Learner, Scope}
  alias SwitchbackWeb.CoreComponents
  alias SwitchbackWeb.Layouts

  @tabs ~w(profile gap path progress)

  defp shell(attrs \\ %{}) do
    assigns = Map.merge(%{flash: %{}, active: :path, done: [:profile, :gap], ribbon: nil}, attrs)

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

  describe "the account popover" do
    test "the account button opens a 280 wide native popover with the two actions" do
      doc = scoped_shell(nil)

      assert attribute(doc, "button#account", "popovertarget") == ["account-menu"]
      assert attribute(doc, "#account-menu", "popover") != []
      assert text(doc, "#copy-resume-link") =~ "Copy resume link"
      assert text(doc, "#start-over-open") =~ "Start over"
      assert [url] = attribute(doc, "#copy-resume-link", "data-url")
      assert url =~ "/resume?token="
    end

    test "Start over has its own dialog with Cancel focused and a CSRF-protected delete form" do
      doc = scoped_shell(nil)

      assert LazyHTML.query(doc, "dialog#start-over-dialog") |> Enum.count() == 1
      assert text(doc, "#start-over-title") =~ "Start over?"
      assert attribute(doc, "#start-over-cancel", "autofocus") != []
      assert attribute(doc, "#start-over-form", "action") == ["/start-over"]
      assert attribute(doc, "#start-over-form input[name=_method]", "value") == ["delete"]
    end

    test "a visitor with no learner has no account control" do
      doc = shell()
      assert LazyHTML.query(doc, "#account, #account-menu, #start-over-dialog") |> Enum.count() == 0
    end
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
