defmodule SwitchbackWeb.LayoutsTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias SwitchbackWeb.CoreComponents
  alias SwitchbackWeb.Layouts

  @tabs ~w(profile gap path progress)

  defp shell(attrs \\ %{}) do
    assigns = Map.merge(%{flash: %{}, active: :path, done: [:profile, :gap]}, attrs)

    rendered_to_string(~H"""
    <Layouts.app flash={@flash} active={@active} done={@done}>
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
