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

  test "the Goal | Gap analysis switch marks Goal current and links to Gap analysis", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, ~p"/goal")

    assert has_element?(view, "#goal-gap-switch #switch-goal[aria-current=page]")
    refute has_element?(view, "#switch-gap[aria-current]")
    assert has_element?(view, ~s(#switch-gap[href="/gap"]))

    view |> element("#switch-gap") |> render_click()
    assert_redirect(view, ~p"/gap")
  end

  defp pick_role(view, role, stack \\ "any") do
    view |> element("#template-#{role}") |> render_click()
    view |> element("#stack-choice-#{stack}") |> render_click()
  end

  defp set_target(view, id, level),
    do: view |> form("#level-form-#{id}", %{"row" => %{"level" => "#{level}"}}) |> render_change()

  defp stored_target(scope, id),
    do: Enum.find(Learners.list_goal_skills(scope), &(&1.skill_id == id)).target_level

  defp ids(view, selector) do
    view
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query(selector)
    |> LazyHTML.attribute("id")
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

  test "the lede names the home stack the goal is far from, and drops the phrase without one", %{
    conn: conn,
    learner: learner
  } do
    {:ok, view, _html} = live(conn, ~p"/goal")
    pick_role(view, "backend-engineer", "stack-elixir")
    assert has_element?(view, "#goal-home[data-home='TypeScript (Node.js)']")

    learner |> Ecto.Changeset.change(home_stack: nil) |> Repo.update!()
    {:ok, view, _html} = live(conn, ~p"/goal")
    assert has_element?(view, "#goal-title")
    refute has_element?(view, "#goal-home")
  end

  test "the skills card key lists only the families in use, and the dashed entry", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    Repo.update!(Ecto.Changeset.change(skills["Elixir"], kind: :language))
    {:ok, view, _html} = live(conn, ~p"/goal")
    pick_role(view, "backend-engineer", "stack-elixir")

    kinds = scope |> Learners.list_goal_skills() |> Enum.map(& &1.skill.kind) |> Enum.uniq()
    assert length(kinds) == 2

    for kind <- kinds, do: assert(has_element?(view, "#family-key [data-family=#{kind}]"))
    refute has_element?(view, "#family-key [data-family=framework]")
    assert has_element?(view, "#family-key [data-learn]")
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

  test "a target change stays a draft until Apply, which saves it with an Undo", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    {:ok, view, _html} = live(conn, ~p"/goal")
    pick_role(view, "backend-engineer")
    id = skills["SQL"].id
    before = stored_target(scope, id)
    refute has_element?(view, "#target-bar-#{id}")

    set_target(view, id, 2)

    assert has_element?(view, "#target-bar-#{id} #apply-target-#{id}")
    assert has_element?(view, "#target-#{id}-2[checked]")
    assert stored_target(scope, id) == before

    view |> form("#level-form-#{id}") |> render_submit()

    assert stored_target(scope, id) == 2
    refute has_element?(view, "#target-bar-#{id}")
    assert has_element?(view, "#goal-toast", "SQL")

    view |> element("#goal-toast-undo") |> render_click()
    assert stored_target(scope, id) == before
    assert has_element?(view, "#target-#{id}-#{before}[checked]")
  end

  test "Cancel drops a drafted target and keeps the saved level", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    {:ok, view, _html} = live(conn, ~p"/goal")
    pick_role(view, "backend-engineer")
    id = skills["SQL"].id
    before = stored_target(scope, id)
    set_target(view, id, 1)

    view |> element("#cancel-target-#{id}") |> render_click()

    refute has_element?(view, "#target-bar-#{id}")
    assert has_element?(view, "#target-#{id}-#{before}[checked]")
    assert stored_target(scope, id) == before
  end

  test "the goal skills are grouped under the stack and the role they came from", %{
    conn: conn,
    skills: skills
  } do
    {:ok, view, _html} = live(conn, ~p"/goal")
    pick_role(view, "backend-engineer", "stack-elixir")

    rows = ids(view, "#goal-skills tr")
    at = &Enum.find_index(rows, fn id -> id == &1 end)

    assert at.("goal-group-stack") < at.("goal-skill-#{skills["Elixir"].id}")
    assert at.("goal-skill-#{skills["Elixir"].id}") < at.("goal-group-role")
    assert at.("goal-group-role") < at.("goal-skill-#{skills["SQL"].id}")
  end

  test "a drafted target previews the path before Apply, and nothing is saved", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    {:ok, view, _html} = live(conn, ~p"/goal")
    pick_role(view, "backend-engineer")
    id = skills["Docker"].id
    refute has_element?(view, "#target-impact-#{id}")
    {:ok, now} = Switchback.Paths.current(scope)

    set_target(view, id, 1)

    {:ok, lower} = Switchback.Paths.preview_target(scope, id, 1)
    assert lower.total_hours < now.total_hours

    assert has_element?(
             view,
             "#target-impact-#{id}[data-hours-from='#{now.total_hours}'][data-hours-to='#{lower.total_hours}']"
           )

    assert has_element?(view, "#target-bar-#{id}")
    assert stored_target(scope, id) != 1

    view |> element("#cancel-target-#{id}") |> render_click()
    refute has_element?(view, "#target-impact-#{id}")
  end

  describe "choosing a template" do
    test "step 1 names the home stack and groups the language stacks by distance", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/goal")

      assert has_element?(view, "#home-stack-line a[href='/profile']")
      assert has_element?(view, "#stack-group-close #stack-tile-stack-python[data-match='0']")
      assert has_element?(view, "#stack-group-close #stack-tile-stack-php")
      assert has_element?(view, "#stack-group-medium #stack-tile-stack-go")
      assert has_element?(view, "#stack-group-far #stack-tile-stack-elixir")
      assert has_element?(view, "#stack-tile-stack-elixir [data-distance=far]")
      refute has_element?(view, "#stack-tiles #stack-tile-stack-typescript")
      refute has_element?(view, "#stack-tiles #template-stack-react")
      assert has_element?(view, "#step-role-later")
      refute has_element?(view, "#role-card")
    end

    test "roles and frameworks sit behind Other ways to set a goal", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/goal")

      assert length(ids(view, "#role-templates button")) == 8

      assert ids(view, "#framework-templates button") ==
               ~w(template-stack-react template-stack-vue template-stack-angular template-stack-svelte)

      assert has_element?(view, "#more-templates-toggle[aria-controls=more-templates]")
      assert has_element?(view, "#more-templates[hidden] #role-templates")
      assert has_element?(view, "#more-templates[hidden] #framework-templates")
      assert has_element?(view, "#more-templates[hidden] #manual-goal-form")
    end

    test "the search over Other ways narrows roles, frameworks and other stacks", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/goal")

      view |> form("#ways-search", %{"ways" => %{"q" => "react"}}) |> render_change()

      assert ids(view, "#more-templates button[data-match]") == ["template-stack-react"]

      view |> form("#ways-search", %{"ways" => %{"q" => "engineer"}}) |> render_change()

      assert length(ids(view, "#role-templates button")) == 7
      refute has_element?(view, "#framework-templates")
    end

    test "picking a stack collapses step 1 and offers the recommended role", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/goal")

      view |> element("#stack-tile-stack-elixir") |> render_click()

      refute has_element?(view, "#stack-tiles")
      assert has_element?(view, "#stack-done [data-distance=far]")
      assert has_element?(view, "#stack-done #change-stack")
      assert has_element?(view, "#role-card[data-role=backend-engineer] #set-stack-role")
      assert has_element?(view, "#stack-own")
      assert_push_event(view, "sb:focus", %{to: "#set-stack-role"})

      view |> element("#change-stack") |> render_click()

      assert has_element?(view, "#stack-tiles")
      refute has_element?(view, "#role-card")
    end

    test "Set my goal sets the role and the stack, and Elixir on its own sets the stack", %{
      conn: conn,
      scope: scope
    } do
      {:ok, view, _html} = live(conn, ~p"/goal")
      view |> element("#stack-tile-stack-elixir") |> render_click()

      view |> element("#set-stack-role") |> render_click()

      assert %{title: "Backend engineer · Elixir", kind: :role, target_stack: "Learn Elixir"} =
               Learners.get_goal(scope)

      refute has_element?(view, "#role-card")
      assert_push_event(view, "sb:focus", %{to: "#to-gap"})

      view |> element("#stack-tile-stack-go") |> render_click()
      view |> element("#stack-own") |> render_click()
      view |> element("#template-confirm-yes") |> render_click()

      assert %{title: "Learn Go", kind: :stack} = Learners.get_goal(scope)
    end

    test "Elixir offers Full-stack engineer with its Elixir base, and Set my goal sets it", %{
      conn: conn,
      scope: scope
    } do
      {:ok, view, _html} = live(conn, ~p"/goal")
      view |> element("#stack-tile-stack-elixir") |> render_click()
      view |> element("#stack-role-fullstack-engineer") |> render_click()

      assert has_element?(
               view,
               "#role-card[data-role=fullstack-engineer] #role-card-skills",
               "HTML"
             )

      refute has_element?(view, "#role-card-skills", "Node.js")

      view |> element("#set-stack-role") |> render_click()

      assert %{title: "Full-stack engineer · Elixir"} = Learners.get_goal(scope)
    end

    test "a stack no role template uses still has its own option as the way on", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/goal")

      view |> element("#stack-tile-stack-cpp") |> render_click()

      refute has_element?(view, "#role-card")
      assert has_element?(view, "#stack-own")
    end

    test "without a home stack every language stack is offered, with the fallback said plainly",
         %{conn: conn, learner: learner} do
      learner |> Ecto.Changeset.change(home_stack: nil) |> Repo.update!()
      {:ok, view, _html} = live(conn, ~p"/goal")

      assert has_element?(view, "#stack-fallback")
      refute has_element?(view, "#home-stack-line")
      assert length(ids(view, "#stack-group-all button")) == 16
      refute has_element?(view, "#stack-tiles [data-distance]")

      view |> element("#stack-tile-stack-elixir") |> render_click()
      assert has_element?(view, "#role-card[data-role=backend-engineer]")
    end

    test "the roles follow the profile, and each tile counts the skills already held", %{
      conn: conn,
      scope: scope
    } do
      for name <- ~w(JavaScript HTML CSS) do
        slug = String.downcase(name)
        skill = Repo.insert!(%Skill{name: name, slug: slug, kind: :tool, base_hours: 5.0})
        {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: skill.id, level: 3})
      end

      {:ok, view, _html} = live(conn, ~p"/goal")

      roles = ids(view, "#role-templates button")
      frontend = Enum.find_index(roles, &(&1 == "template-frontend-engineer"))
      backend = Enum.find_index(roles, &(&1 == "template-backend-engineer"))
      assert frontend < backend
      assert has_element?(view, "#template-frontend-engineer[data-match='3'][data-of='5']")
      assert has_element?(view, "#template-backend-engineer[data-match='0']")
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
      view |> element("#stack-tile-stack-elixir") |> render_click()
      view |> element("#stack-own") |> render_click()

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
    assert has_element?(view, "#manual-title-error")
    assert_push_event(view, "sb:focus", %{to: "#manual-title"})
  end

  test "a stack goal shows how far it is from the home stack", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/goal")

    view |> element("#stack-tile-stack-elixir") |> render_click()
    view |> element("#stack-own") |> render_click()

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

    test "a late Change stack or stack role, with no stack chosen, changes nothing", %{
      view: view,
      scope: scope
    } do
      before = Learners.list_goal_skills(scope)

      assert render_hook(view, "change_stack", %{}) =~ "goal-heading"

      assert render_hook(view, "set_stack_role", %{"role" => "frontend-engineer"}) =~
               "goal-heading"

      assert render_hook(view, "set_stack_role", %{}) =~ "goal-heading"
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

    test "once a path exists the continue field still points at the gap", %{
      conn: conn,
      scope: scope
    } do
      {:ok, view, _html} = live(conn, ~p"/goal")
      pick_role(view, "backend-engineer")
      {:ok, _} = Switchback.Paths.current_with_version(scope)

      {:ok, view, _html} = live(conn, ~p"/goal")

      assert has_element?(view, "section#continue-field #to-gap")
      refute has_element?(view, "#to-progress")
    end

    test "changing the goal once a path exists still sends focus to a gap button on the page", %{
      conn: conn,
      scope: scope
    } do
      {:ok, view, _html} = live(conn, ~p"/goal")
      pick_role(view, "backend-engineer")
      {:ok, _} = Switchback.Paths.current_with_version(scope)
      {:ok, view, _html} = live(conn, ~p"/goal")

      view |> element("#stack-tile-stack-go") |> render_click()
      view |> element("#stack-own") |> render_click()
      view |> element("#template-confirm-yes") |> render_click()

      assert_push_event(view, "sb:focus", %{to: "#to-gap"})
      assert has_element?(view, "section#continue-field #to-gap")
    end

    test "with no goal there is no Change goal toggle, the chooser is open and Choose a goal leads to it",
         %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/goal")

      refute has_element?(view, "#change-goal-toggle")
      refute has_element?(view, "#change-goal-panel[hidden]")
      assert has_element?(view, "section#continue-field #choose-goal")
      refute has_element?(view, "#to-gap")
    end

    test "with a goal Change goal starts collapsed and the gap is the next step", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/goal")

      pick_role(view, "backend-engineer")

      assert has_element?(view, "#change-goal-panel[hidden]")
      assert has_element?(view, "#change-goal-toggle[aria-expanded=false]")
      assert has_element?(view, "#change-goal-toggle[aria-controls=change-goal-panel]")
      refute has_element?(view, "#choose-goal")
      assert has_element?(view, "#to-gap")
    end

    test "the goal skills are one table with a Have to need line per skill", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: skills["SQL"].id, level: 2})
      {:ok, view, _html} = live(conn, ~p"/goal")
      pick_role(view, "backend-engineer")
      sql = skills["SQL"].id
      docker = skills["Docker"].id

      assert has_element?(view, "table#goal-table caption")
      assert has_element?(view, "#goal-skill-#{sql} [data-part=meter][data-held='2']")
      assert has_element?(view, "#goal-skill-#{docker} [data-part=meter][data-held='0']")
      assert has_element?(view, "#goal-skill-#{docker} [data-sub=new]")

      assert has_element?(
               view,
               "#goal-skill-#{sql} [data-part=meter][data-target='#{stored_target(scope, sql)}']"
             )
    end

    test "a drafted target shows what it was, and a saved one shows nothing", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      {:ok, view, _html} = live(conn, ~p"/goal")
      pick_role(view, "backend-engineer")
      id = skills["SQL"].id
      saved = stored_target(scope, id)
      draft = if saved == 5, do: 4, else: saved + 1

      refute has_element?(view, "#target-was-#{id}")
      set_target(view, id, draft)

      assert has_element?(view, "#target-was-#{id}[data-was='#{saved}']")
      assert has_element?(view, "#goal-skill-#{id} [data-part=meter][data-target='#{draft}']")

      view |> element("#cancel-target-#{id}") |> render_click()
      refute has_element?(view, "#target-was-#{id}")
    end

    test "the lede counts the skills held at the level, part-way and new", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      {:ok, view, _html} = live(conn, ~p"/goal")
      pick_role(view, "backend-engineer")
      assert has_element?(view, "#goal-title[data-at='0'][data-part='0'][data-new='6']")

      for name <- ["SQL", "Git"] do
        id = skills[name].id

        {:ok, _} =
          Learners.put_profile_skill(scope, %{skill_id: id, level: stored_target(scope, id)})
      end

      docker = skills["Docker"].id
      {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: docker, level: 1})
      set_target(view, docker, 3)
      view |> form("#level-form-#{docker}") |> render_submit()
      {:ok, view, _html} = live(conn, ~p"/goal")

      assert has_element?(view, "#goal-title[data-at='2'][data-part='1'][data-new='3']")
      assert has_element?(view, "#goal-title [data-clause=part]", "Docker")

      for name <- ["REST API", "Microservices"] do
        {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: skills[name].id, level: 1})
      end

      {:ok, view, _html} = live(conn, ~p"/goal")

      assert has_element?(view, "#goal-title[data-at='2'][data-part='3'][data-new='1']")
      assert has_element?(view, "#goal-title [data-clause=part]", "3 are part-way")
    end

    test "a goal skill already held is refused, so a stale event cannot reset its level", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      {:ok, view, _html} = live(conn, ~p"/goal")
      pick_role(view, "backend-engineer")
      id = skills["SQL"].id
      set_target(view, id, 5)
      view |> form("#level-form-#{id}") |> render_submit()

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
      set_target(view, id, 4)
      view |> form("#level-form-#{id}") |> render_submit()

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
