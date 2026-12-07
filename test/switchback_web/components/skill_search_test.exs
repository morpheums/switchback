defmodule SwitchbackWeb.SkillSearchTest do
  use Switchback.DataCase, async: false

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Repo
  alias Switchback.Skills.Skill
  alias SwitchbackWeb.SkillSearch

  defp panel(attrs) do
    assigns = %{attrs: Map.merge(%{results: [], searched?: false, results?: false}, attrs)}

    ~H"""
    <SkillSearch.panel add_form={to_form(%{"q" => ""}, as: :add)} {@attrs} />
    """
    |> rendered_to_string()
    |> LazyHTML.from_fragment()
  end

  defp count(doc, selector), do: doc |> LazyHTML.query(selector) |> Enum.count()

  test "the panel starts hidden, with the empty note only after a search that found nothing" do
    assert count(panel(%{}), "#add-goal-skill-panel[hidden] #add-goal-skill-q") == 1
    assert count(panel(%{}), "#search-empty") == 0
    assert count(panel(%{searched?: true}), "#search-empty") == 1
    assert count(panel(%{searched?: true, results?: true}), "#search-empty") == 0
  end

  test "each result is an add button that carries the skill's id" do
    doc = panel(%{results?: true, results: [{"search-result-7", %{id: 7, name: "Docker"}}]})

    assert doc
           |> LazyHTML.query("#search-result-7 #result-button-7[phx-click=add_result]")
           |> LazyHTML.attribute("phx-value-id") == ["7"]
  end

  describe "search/3" do
    setup do
      {:ok, learner} = Learners.create_learner()
      docker = Repo.insert!(%Skill{name: "Docker", slug: "docker", kind: :tool, base_hours: 5.0})

      bare = %Phoenix.LiveView.Socket{
        private: %{lifecycle: %Phoenix.LiveView.Lifecycle{}, live_temp: %{}}
      }

      socket = assign(bare, current_scope: Scope.for_learner(learner))
      %{socket: SkillSearch.init(socket), docker: docker}
    end

    test "finds skills by name and leaves out the ones already held", %{
      socket: socket,
      docker: docker
    } do
      found = SkillSearch.search(socket, "Doc", [])
      assert found.assigns.results? and found.assigns.searched?

      held = SkillSearch.search(socket, "Doc", [docker.id])
      refute held.assigns.results?
      assert held.assigns.searched?
    end

    test "a blank query is not a search", %{socket: socket} do
      blank = SkillSearch.search(socket, "  ", [])
      refute blank.assigns.searched?
      refute blank.assigns.results?
    end
  end
end
