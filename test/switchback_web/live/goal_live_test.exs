defmodule SwitchbackWeb.GoalLiveTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Repo
  alias Switchback.Skills.Skill
  alias Switchback.Tiers

  @backend ["SQL", "PostgreSQL", "REST API", "Docker", "Git", "Microservices"]

  setup %{conn: conn} do
    {:ok, learner} = Learners.create_learner()

    learner =
      learner |> Ecto.Changeset.change(home_stack: "TypeScript (Node.js)") |> Repo.update!()

    scope = Scope.for_learner(learner)

    skills =
      for name <- @backend ++ ["Elixir", "Node.js", "Jest", "TypeScript"], into: %{} do
        slug = name |> String.downcase() |> String.replace(~r/[^a-z0-9]+/, "-")
        {name, Repo.insert!(%Skill{name: name, slug: slug, kind: :tool, base_hours: 5.0})}
      end

    %{
      conn: init_test_session(conn, %{"learner_id" => learner.id}),
      scope: scope,
      learner: learner,
      skills: skills
    }
  end

  test "without a learner it goes back to the start page calmly" do
    assert {:error, {:redirect, %{to: "/"}}} = live(build_conn(), ~p"/goal")
  end

  test "Goal & gap is the current tab, and the bar names the goal with no link back to Goal", %{
    conn: conn,
    scope: scope
  } do
    {:ok, view, _html} = live(conn, ~p"/goal")

    assert has_element?(view, "#stage-gap[aria-current=page]", "Goal & gap")
    assert has_element?(view, "header #no-goal", "No goal yet")
    refute has_element?(view, "#set-goal")

    {:ok, _} = Learners.set_goal(scope, %{kind: :project, title: "Ship it", skills: []})
    {:ok, view, _html} = live(conn, ~p"/goal")

    assert has_element?(view, "header #running-head", "Your goal:")
    assert has_element?(view, "header #running-head", "Ship it")
    refute has_element?(view, "#change-goal")
    refute has_element?(view, "[data-trail]")
  end

  defp pick_role(view, role, stack \\ "any") do
    view |> element("#template-#{role}") |> render_click()
    view |> element("#stack-choice-#{stack}") |> render_click()
  end

  test "a role with Any stack sets the role's goal skills", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    {:ok, view, _html} = live(conn, ~p"/goal")

    view |> element("#template-backend-engineer") |> render_click()
    assert Learners.get_goal(scope) == nil

    view |> element("#stack-choice-any") |> render_click()

    assert %{title: "Backend engineer", kind: :role, target_stack: nil} = Learners.get_goal(scope)
    assert length(Learners.list_goal_skills(scope)) == 6
    assert has_element?(view, "#goal-skill-#{skills["SQL"].id}")
    refute has_element?(view, "#source-#{skills["SQL"].id}")
    assert has_element?(view, "#template-backend-engineer[aria-pressed=true]")
    refute has_element?(view, "#goal-empty")
  end

  test "a role with a stack sets one goal with both skill sets and the stack's distance", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    {:ok, view, _html} = live(conn, ~p"/goal")

    pick_role(view, "backend-engineer", "stack-elixir")

    assert %{title: "Backend engineer · Elixir", kind: :role} = Learners.get_goal(scope)
    assert length(Learners.list_goal_skills(scope)) == 7
    assert has_element?(view, "#goal-skill-#{skills["SQL"].id}")
    assert has_element?(view, "#goal-skill-#{skills["Elixir"].id}")
    assert has_element?(view, "#distance-slot [data-distance=far]")
  end

  test "a role offers only its own stacks, the recommended one first and the rest behind Other stacks",
       %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/goal")

    view |> element("#template-frontend-engineer") |> render_click()

    offered =
      view
      |> render()
      |> LazyHTML.from_fragment()
      |> LazyHTML.query("#stack-step [id^=stack-choice-]")
      |> LazyHTML.attribute("id")

    assert offered ==
             ~w(stack-choice-stack-react stack-choice-stack-vue stack-choice-stack-angular stack-choice-stack-svelte stack-choice-any)

    assert_push_event(view, "sb:focus", %{to: "#stack-choice-stack-react"})

    assert has_element?(
             view,
             "#other-stacks-toggle[aria-controls=other-stacks][aria-expanded=false]"
           )

    for slug <- ~w(stack-vue stack-angular stack-svelte),
        do: assert(has_element?(view, "#other-stacks[hidden] #stack-choice-#{slug}"))

    refute has_element?(view, "#other-stacks #stack-choice-stack-react")
  end

  test "with no saved goal, picking the stack sends focus on to the next step", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/goal")
    assert has_element?(view, "#focus-listener")

    pick_role(view, "backend-engineer", "stack-elixir")

    refute has_element?(view, "#stack-step")
    assert has_element?(view, "#to-gap")
    assert_push_event(view, "sb:focus", %{to: "#to-gap"})
  end

  test "changing a target level persists", %{conn: conn, scope: scope, skills: skills} do
    {:ok, view, _html} = live(conn, ~p"/goal")
    pick_role(view, "backend-engineer")
    id = skills["SQL"].id

    view |> form("#level-form-#{id}", %{"row" => %{"level" => "5"}}) |> render_change()

    assert Enum.find(Learners.list_goal_skills(scope), &(&1.skill_id == id)).target_level == 5
    assert has_element?(view, "#target-#{id}-5[checked]")

    {:ok, again, _html} = live(conn, ~p"/goal")
    assert has_element?(again, "#target-#{id}-5[checked]")
  end

  describe "choosing a template" do
    test "shows five suggestions and keeps the rest behind More templates", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/goal")

      doc = view |> render() |> LazyHTML.from_fragment()
      assert doc |> LazyHTML.query("#suggested-templates button") |> Enum.count() == 5
      assert has_element?(view, "#more-templates-toggle[aria-controls=more-templates]")
      assert has_element?(view, "#more-templates[hidden] #template-stack-elixir")
      refute has_element?(view, "#suggested-templates #template-stack-elixir")
    end

    test "behind a saved goal a new role and stack wait for Replace goal", %{
      conn: conn,
      scope: scope
    } do
      {:ok, view, _html} = live(conn, ~p"/goal")
      pick_role(view, "backend-engineer")

      pick_role(view, "frontend-engineer", "stack-react")

      assert %{title: "Backend engineer"} = Learners.get_goal(scope)
      assert has_element?(view, "#template-confirm", "Frontend engineer · React")
      assert has_element?(view, "#template-frontend-engineer[aria-pressed=true]")

      view |> element("#template-confirm-yes") |> render_click()

      assert %{title: "Frontend engineer · React", target_stack: "Learn React"} =
               Learners.get_goal(scope)

      refute has_element?(view, "#template-confirm")
    end

    test "Keep my goal drops the selection and changes nothing", %{conn: conn, scope: scope} do
      {:ok, view, _html} = live(conn, ~p"/goal")
      pick_role(view, "backend-engineer")
      view |> element("#template-stack-elixir") |> render_click()

      view |> element("#template-confirm-cancel") |> render_click()

      refute has_element?(view, "#template-confirm")
      assert %{title: "Backend engineer"} = Learners.get_goal(scope)
    end
  end

  test "removing a goal skill offers Undo, which puts it back at its level", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    {:ok, view, _html} = live(conn, ~p"/goal")
    pick_role(view, "backend-engineer")
    id = skills["Git"].id
    level = Enum.find(Learners.list_goal_skills(scope), &(&1.skill_id == id)).target_level

    view |> element("#remove-#{id}") |> render_click()

    assert has_element?(view, "#goal-toast", "Removed Git")
    refute has_element?(view, "#goal-skill-#{id}")
    assert length(Learners.list_goal_skills(scope)) == 5

    view |> element("#goal-toast-undo") |> render_click()

    assert has_element?(view, "#goal-skill-#{id}")
    refute has_element?(view, "#goal-toast")
    assert Enum.find(Learners.list_goal_skills(scope), &(&1.skill_id == id)).target_level == level
  end

  test "a manual goal takes a title and skills found by search", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    {:ok, view, _html} = live(conn, ~p"/goal")

    view
    |> form("#manual-goal-form", %{"manual" => %{"title" => "Platform work", "kind" => "project"}})
    |> render_submit()

    assert %{title: "Platform work", kind: :project} = Learners.get_goal(scope)
    assert has_element?(view, "#add-goal-skill-form")

    view |> form("#add-goal-skill-form", %{"add" => %{"q" => "Doc"}}) |> render_change()
    view |> element("#result-button-#{skills["Docker"].id}") |> render_click()

    assert has_element?(view, "#goal-skill-#{skills["Docker"].id}")
    assert [%{target_level: 3}] = Learners.list_goal_skills(scope)
  end

  test "a manual goal needs a title", %{conn: conn, scope: scope} do
    {:ok, view, _html} = live(conn, ~p"/goal")

    view
    |> form("#manual-goal-form", %{"manual" => %{"title" => "", "kind" => "role"}})
    |> render_submit()

    assert Learners.get_goal(scope) == nil
    assert has_element?(view, "#manual-goal-form p", "title")
    assert_push_event(view, "sb:focus", %{to: "#manual-title"})
  end

  test "a stack goal shows how far it is from the home stack", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/goal")

    view |> element("#template-stack-elixir") |> render_click()

    assert has_element?(
             view,
             "#distance-slot [data-distance=far] [data-effect]",
             "x#{Tiers.factor(:far)} hours"
           )
  end

  test "a custom skill is labelled as new", %{conn: conn, scope: scope, learner: learner} do
    custom =
      Repo.insert!(%Skill{
        name: "Internal tooling",
        slug: "internal-tooling",
        kind: :tool,
        base_hours: 4.0,
        learner_id: learner.id
      })

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :project,
        title: "Ship it",
        skills: [%{skill_id: custom.id, target_level: 2}]
      })

    {:ok, view, _html} = live(conn, ~p"/goal")

    assert has_element?(view, "#source-#{custom.id}", "New custom skill")
  end

  test "Profile to Goal is a live navigation, so the sticky coach process carries over", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, ~p"/profile")
    assert find_live_child(view, "coach-live")

    assert {:error, {:live_redirect, %{to: "/goal"}}} =
             view |> element("#to-goal") |> render_click()

    {:ok, goal_view, _html} = live(conn, ~p"/goal")
    assert find_live_child(goal_view, "coach-live")
  end

  test "a search with no matches shows the empty state", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/goal")
    view |> element("#manual-goal-form") |> render_submit(%{"manual" => %{"title" => "X"}})

    view |> form("#add-goal-skill-form", %{"add" => %{"q" => "zzzz"}}) |> render_change()
    assert has_element?(view, "#search-empty")

    view |> form("#add-goal-skill-form", %{"add" => %{"q" => "Doc"}}) |> render_change()
    refute has_element?(view, "#search-empty")

    view |> form("#add-goal-skill-form", %{"add" => %{"q" => ""}}) |> render_change()
    refute has_element?(view, "#search-empty")
  end

  describe "bad client input" do
    setup %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/goal")
      pick_role(view, "backend-engineer")
      %{view: view}
    end

    test "non-numeric ids neither crash nor change anything", %{view: view, scope: scope} do
      before = Learners.list_goal_skills(scope)

      for {event, payload} <- [
            {"add_result", %{"id" => "abc"}},
            {"remove", %{"id" => "abc"}},
            {"set_level", %{"row" => %{"skill_id" => "abc", "level" => "3"}}},
            {"set_level", %{"row" => %{"level" => "3"}}}
          ] do
        assert render_hook(view, event, payload) =~ "goal-heading"
      end

      assert has_element?(view, "#goal-action-error[role=alert]")
      refute has_element?(view, "#flash-error")
      assert Learners.list_goal_skills(scope) == before
    end

    test "another learner's custom skill is refused calmly", %{view: view, scope: scope} do
      {:ok, other} = Learners.create_learner()

      foreign =
        Repo.insert!(%Skill{
          name: "Theirs",
          slug: "theirs",
          kind: :tool,
          base_hours: 1.0,
          learner_id: other.id
        })

      before = length(Learners.list_goal_skills(scope))
      render_hook(view, "add_result", %{"id" => to_string(foreign.id)})

      assert has_element?(view, "#goal-action-error[role=alert]")
      assert length(Learners.list_goal_skills(scope)) == before
    end

    test "a stack that does not fit the role is refused and the goal stays", %{
      view: view,
      scope: scope
    } do
      view |> element("#template-frontend-engineer") |> render_click()

      render_hook(view, "pick_stack", %{"slug" => "stack-elixir"})

      assert has_element?(view, "#goal-action-error[role=alert]")
      refute has_element?(view, "#template-confirm")
      assert %{title: "Backend engineer"} = Learners.get_goal(scope)
    end

    test "removing a skill that is not in the goal fails inline in the card", %{
      view: view,
      skills: skills
    } do
      render_hook(view, "remove", %{"id" => to_string(skills["Elixir"].id)})
      assert has_element?(view, "#goal-action-error[role=alert]")
    end
  end

  describe "the book look" do
    test "one continue field leads to the gap, with the ribbon on its tab", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/goal")
      assert has_element?(view, "section#continue-field")
      refute has_element?(view, "#to-gap")

      pick_role(view, "backend-engineer")

      assert has_element?(view, "section#continue-field #to-gap", "See the gap")
      assert has_element?(view, "#stages #stage-gap [data-ribbon]")
    end

    test "once a path exists the continue field points at Progress check", %{
      conn: conn,
      scope: scope
    } do
      {:ok, view, _html} = live(conn, ~p"/goal")
      pick_role(view, "backend-engineer")
      {:ok, _} = Switchback.Paths.current_with_version(scope)

      {:ok, view, _html} = live(conn, ~p"/goal")

      assert has_element?(view, "section#continue-field #to-progress")
      refute has_element?(view, "#to-gap")
    end

    test "Change goal is open as the hero with no goal, and folded once there is one", %{
      conn: conn
    } do
      {:ok, view, _html} = live(conn, ~p"/goal")

      refute has_element?(view, "#change-goal-panel[hidden]")
      assert has_element?(view, "#change-goal-toggle[aria-expanded=true]")

      pick_role(view, "backend-engineer")

      assert has_element?(view, "#change-goal-panel[hidden]")
      assert has_element?(view, "#change-goal-toggle[aria-expanded=false]")
      assert has_element?(view, "#change-goal-toggle[aria-controls=change-goal-panel]")
    end

    test "the goal skills are one table with You have and a target meter", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: skills["SQL"].id, level: 2})
      {:ok, view, _html} = live(conn, ~p"/goal")
      pick_role(view, "backend-engineer")

      assert has_element?(view, "table#goal-table caption")
      assert has_element?(view, "#have-#{skills["SQL"].id}", "2")
      assert has_element?(view, "#have-#{skills["Docker"].id} .sr-only", "New to you")
    end

    test "a goal skill already held is refused, so a stale event cannot reset its level", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      {:ok, view, _html} = live(conn, ~p"/goal")
      pick_role(view, "backend-engineer")
      id = skills["SQL"].id
      view |> form("#level-form-#{id}", %{"row" => %{"level" => "5"}}) |> render_change()

      render_hook(view, "add_result", %{"id" => to_string(id)})

      assert Enum.find(Learners.list_goal_skills(scope), &(&1.skill_id == id)).target_level == 5
      assert has_element?(view, "#flash-info", "already in your goal")
    end

    test "a bad level shows its error beside the field and the form shows the stored value", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      {:ok, view, _html} = live(conn, ~p"/goal")
      pick_role(view, "backend-engineer")
      id = skills["SQL"].id
      view |> form("#level-form-#{id}", %{"row" => %{"level" => "4"}}) |> render_change()

      render_hook(view, "set_level", %{"row" => %{"skill_id" => to_string(id), "level" => "9"}})

      assert has_element?(view, "#target-#{id}-error")
      assert has_element?(view, "#target-#{id}-4[checked]")
      refute has_element?(view, "#target-#{id}-5[checked]")
      assert Enum.find(Learners.list_goal_skills(scope), &(&1.skill_id == id)).target_level == 4
    end

    test "after a remove, focus goes to the next row's Remove, or the previous one at the end", %{
      conn: conn,
      scope: scope
    } do
      {:ok, view, _html} = live(conn, ~p"/goal")
      pick_role(view, "backend-engineer")
      ids = Enum.map(Learners.list_goal_skills(scope), & &1.skill_id)

      view |> element("#remove-#{Enum.at(ids, 1)}") |> render_click()
      assert_push_event(view, "sb:focus", %{to: "#remove-" <> next})
      assert next == to_string(Enum.at(ids, 2))

      view |> element("#remove-#{List.last(ids)}") |> render_click()
      assert_push_event(view, "sb:focus", %{to: "#remove-" <> previous})
      assert previous == to_string(Enum.at(ids, -2))
    end
  end

  test "a goal the coach sets elsewhere updates the open page and the shell", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    {:ok, view, _html} = live(conn, ~p"/goal")
    assert has_element?(view, "header #no-goal")

    docker = skills["Docker"].id

    {:ok, %{status: "saved"}} =
      Switchback.Coach.Tools.dispatch(scope, "set_goal", %{
        "kind" => "project",
        "title" => "Ship the API",
        "skills" => [%{"skill_id" => docker, "target_level" => 3}]
      })

    assert has_element?(view, "header #running-head", "Ship the API")
    assert has_element?(view, "#goal-title")
    assert has_element?(view, "#goal-skill-#{docker}")
  end
end
