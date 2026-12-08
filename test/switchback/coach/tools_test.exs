defmodule Switchback.Coach.ToolsTest do
  use Switchback.DataCase, async: false

  alias Switchback.Coach.{Tools, ToolSpecs}
  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Skills
  alias Switchback.Skills.{Prerequisite, Skill}

  setup do
    {:ok, learner} = Learners.create_learner()
    {:ok, other} = Learners.create_learner()

    elixir = skill("Elixir", "elixir")
    phoenix = skill("Phoenix", "phoenix")
    ecto = skill("Ecto", "ecto")

    Repo.insert!(%Prerequisite{skill_id: phoenix.id, requires_id: elixir.id, strength: :hard})
    Repo.insert!(%Prerequisite{skill_id: ecto.id, requires_id: elixir.id, strength: :recommended})

    %{
      scope: Scope.for_learner(learner),
      other: Scope.for_learner(other),
      elixir: elixir,
      phoenix: phoenix,
      ecto: ecto
    }
  end

  defp skill(name, slug, attrs \\ %{}) do
    Repo.insert!(struct(%Skill{name: name, slug: slug, kind: :language, base_hours: 10.0}, attrs))
  end

  defp goal(scope, skills) do
    rows = for s <- skills, do: %{skill_id: s.id, target_level: 3}
    {:ok, _} = Learners.set_goal(scope, %{kind: :project, title: "Ship", skills: rows})
  end

  test "the strict specs stay within the API's cap of 16 union-typed parameters" do
    unions =
      for spec <- ToolSpecs.specs(),
          {_name, prop} <- spec.input_schema.properties,
          is_list(Map.get(prop, :type)) or Map.has_key?(prop, :anyOf),
          do: prop

    assert length(unions) <= 16
  end

  test "specs are strict objects with every property required, and carry no other key" do
    for spec <- ToolSpecs.specs() do
      assert Map.keys(spec) |> Enum.sort() == [:description, :input_schema, :name, :strict]
      assert spec.strict == true
      schema = spec.input_schema
      assert schema.additionalProperties == false
      assert Enum.sort(schema.required) == schema.properties |> Map.keys() |> Enum.sort()
    end
  end

  test "read_overview shows profile, goal, budget and path", %{scope: scope, elixir: elixir} do
    goal(scope, [elixir])
    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: elixir.id, level: 1})

    assert {:ok, result} = Tools.dispatch(scope, "read_overview", %{})
    assert [%{skill_id: id, level: 1}] = result.profile
    assert id == elixir.id
    assert result.goal.title == "Ship"
    assert result.budget.minutes_per_day == 20
    assert [%{skill_id: ^id}] = result.path
  end

  describe "read_overview facts for the Progress and Gap starters" do
    setup %{scope: scope, elixir: elixir} do
      goal(scope, [elixir])
      :ok
    end

    test "a step carries its hours and sessions, and the schedule the finish date", %{
      scope: scope,
      elixir: elixir
    } do
      assert {:ok, %{path: [step], schedule: schedule}} =
               Tools.dispatch(scope, "read_overview", %{})

      assert step.skill_id == elixir.id
      assert step.hours_left == 4
      assert step.sessions_done == 0
      assert step.sessions_planned == 12
      assert schedule.hours_left == 4
      assert schedule.open_sessions_planned == 12
      assert {:ok, _} = Date.from_iso8601(schedule.finish_date)
    end

    test "logged minutes count as sessions done", %{scope: scope, elixir: elixir} do
      input = %{"skill_id" => elixir.id, "minutes" => 60}
      assert {:ok, _} = Tools.dispatch(scope, "record_progress", input)

      assert {:ok, %{path: [step], schedule: schedule}} =
               Tools.dispatch(scope, "read_overview", %{})

      assert step.sessions_done == 3
      assert schedule.open_sessions_done == 3
      assert schedule.days_with_a_session == 1
    end

    test "the schedule totals are named for open steps and leave a finished step out", %{
      scope: scope,
      elixir: elixir,
      phoenix: phoenix
    } do
      goal(scope, [elixir, phoenix])
      input = %{"skill_id" => elixir.id, "minutes" => 60}
      assert {:ok, _} = Tools.dispatch(scope, "record_progress", input)
      {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: elixir.id, level: 3})

      assert {:ok, %{path: [finished, open], schedule: schedule}} =
               Tools.dispatch(scope, "read_overview", %{})

      assert finished.skill_id == elixir.id
      assert finished.sessions_done == nil
      assert schedule.open_sessions_done == open.sessions_done
      assert schedule.open_sessions_planned == open.sessions_planned
      assert schedule.open_sessions_planned > 0
    end

    test "another learner's progress never shows", %{scope: scope, other: other, elixir: elixir} do
      goal(other, [elixir])

      {:ok, _} =
        Tools.dispatch(other, "record_progress", %{"skill_id" => elixir.id, "minutes" => 60})

      assert {:ok, %{schedule: %{open_sessions_done: 0, days_with_a_session: 0}}} =
               Tools.dispatch(scope, "read_overview", %{})
    end

    test "the schedule names the study days behind and the next session, on a pinned clock", %{
      scope: scope,
      elixir: elixir
    } do
      Switchback.DemoClock.restore_on_exit()
      monday = ~D[2030-01-07]
      Application.put_env(:switchback, :clock_offset_days, Date.diff(monday, Date.utc_today()))
      assert Switchback.Clock.today() == monday

      {:ok, _} =
        Learners.set_time_budget(scope, %{minutes_per_day: 30, weekdays: [1, 2, 3, 4, 5]})

      assert {:ok, %{schedule: %{study_days_behind: 0, next_session: "2030-01-08"}}} =
               Tools.dispatch(scope, "read_overview", %{})

      {:ok, _} = Switchback.Paths.record_minutes(scope, elixir.id, 30, ~D[2030-01-02])

      assert {:ok, %{schedule: %{study_days_behind: 2, next_session: "2030-01-08"}}} =
               Tools.dispatch(scope, "read_overview", %{})
    end

    test "the step list stays bounded", %{scope: scope} do
      many = for n <- 1..45, do: skill("Skill #{n}", "skill-#{n}")
      goal(scope, many)

      assert {:ok, %{path: path}} = Tools.dispatch(scope, "read_overview", %{})
      assert length(path) == 40
    end
  end

  test "read_overview without a goal still answers", %{scope: scope} do
    assert {:ok, %{goal: nil, path: []}} = Tools.dispatch(scope, "read_overview", %{})
  end

  test "search_skills finds shared skills", %{scope: scope} do
    assert {:ok, %{skills: [%{name: "Phoenix"}]}} =
             Tools.dispatch(scope, "search_skills", %{"query" => "phoen"})
  end

  test "update_profile set takes its source from the :source option", %{
    scope: scope,
    elixir: elixir
  } do
    input = %{"action" => "set", "skill_id" => elixir.id, "level" => 3, "years" => 2.0}
    assert {:ok, %{status: "saved"}} = Tools.dispatch(scope, "update_profile", input, source: :cv)

    assert [%{source: :cv}] = Learners.list_profile(scope)
  end

  test "update_profile set confirms the row only on basis answer after the person replied", %{
    scope: scope,
    elixir: elixir,
    phoenix: phoenix
  } do
    set = fn skill, basis, opts ->
      input = %{"action" => "set", "skill_id" => skill.id, "level" => 3, "basis" => basis}
      assert {:ok, %{status: "saved"}} = Tools.dispatch(scope, "update_profile", input, opts)
    end

    set.(elixir, "answer", replied: true)
    set.(phoenix, "coach", replied: true)

    assert [%{source: :answer, confirmed: true}, %{source: :coach, confirmed: false}] =
             Learners.list_profile(scope)
  end

  test "a set with basis answer before any reply stays an estimate", %{
    scope: scope,
    elixir: elixir
  } do
    input = %{"action" => "set", "skill_id" => elixir.id, "level" => 3, "basis" => "answer"}

    for opts <- [[], [replied: false]] do
      assert {:ok, %{status: "saved"}} = Tools.dispatch(scope, "update_profile", input, opts)
      assert [%{source: :coach, confirmed: false}] = Learners.list_profile(scope)
    end
  end

  test "a CV read stays an estimate even when the model says answer", %{
    scope: scope,
    elixir: elixir
  } do
    input = %{"action" => "set", "skill_id" => elixir.id, "level" => 3, "basis" => "answer"}
    assert {:ok, _} = Tools.dispatch(scope, "update_profile", input, source: :cv, replied: true)

    assert [%{source: :cv, confirmed: false}] = Learners.list_profile(scope)
  end

  test "an inferred change to a confirmed level makes it an estimate again", %{
    scope: scope,
    elixir: elixir
  } do
    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: elixir.id, level: 2}, confirm: true)
    input = %{"action" => "set", "skill_id" => elixir.id, "level" => 4, "basis" => "coach"}
    Tools.dispatch(scope, "update_profile", input)

    assert [%{level: 4, source: :coach, confirmed: false}] = Learners.list_profile(scope)
  end

  test "update_profile removes a skill", %{scope: scope, elixir: elixir, ecto: ecto} do
    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: elixir.id, level: 2})
    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: ecto.id, level: 2})

    assert {:ok, _} =
             Tools.dispatch(scope, "update_profile", %{
               "action" => "remove",
               "skill_id" => ecto.id
             })

    assert [%{skill_id: id}] = Learners.list_profile(scope)
    assert id == elixir.id
  end

  test "the coach cannot confirm a level without an answer", %{scope: scope, elixir: elixir} do
    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: elixir.id, level: 2})

    update = Enum.find(ToolSpecs.specs(), &(&1.name == "update_profile"))
    assert update.input_schema.properties.action.enum == ["set", "remove"]

    for action <- ["confirm", "confirm_all"] do
      input = %{"action" => action, "skill_id" => elixir.id}
      assert {:error, _} = Tools.dispatch(scope, "update_profile", input)
    end

    assert [%{confirmed: false}] = Learners.list_profile(scope)
  end

  test "set_goal from a stack template needs no stack", %{scope: scope} do
    input = %{"template" => "stack-elixir", "stack" => nil}
    assert {:ok, %{status: "saved"}} = Tools.dispatch(scope, "set_goal", input)
    assert Learners.get_goal(scope).template_key == "stack-elixir"
  end

  test "set_goal with a role and no stack asks for one and keeps the old goal", %{
    scope: scope,
    elixir: elixir
  } do
    goal(scope, [elixir])

    for input <- [
          %{"template" => "backend-engineer"},
          %{"template" => "backend-engineer", "stack" => ""}
        ] do
      assert {:error, message} = Tools.dispatch(scope, "set_goal", input)
      assert message =~ "offer_replies"
      for s <- Skills.role_stacks("backend-engineer"), do: assert(message =~ s.slug)
    end

    assert Learners.get_goal(scope).title == "Ship"
  end

  test "set_goal refuses a stack on a non-role template and names each role's stacks", %{
    scope: scope
  } do
    input = %{"template" => "stack-elixir", "stack" => "stack-elixir"}

    assert {:error, message} = Tools.dispatch(scope, "set_goal", input)
    assert message =~ "only combine with role templates"
    assert message =~ "backend-engineer"
    for s <- Skills.role_stacks("backend-engineer"), do: assert(message =~ s.slug)
    assert Learners.get_goal(scope) == nil
  end

  test "set_goal with stack any saves the plain role", %{scope: scope} do
    input = %{"template" => "backend-engineer", "stack" => "any"}

    assert {:ok, %{status: "saved", title: "Backend engineer"}} =
             Tools.dispatch(scope, "set_goal", input)

    assert %{template_key: "backend-engineer", target_stack: nil} = Learners.get_goal(scope)
  end

  test "the set_goal spec lists each role's stacks from the templates, recommended first" do
    spec = Enum.find(ToolSpecs.specs(), &(&1.name == "set_goal"))
    text = spec.input_schema.properties.stack.description

    for %{kind: :role, slug: role} <- Skills.list_templates() do
      [first | _] = slugs = Enum.map(Skills.role_stacks(role), & &1.slug)
      assert text =~ "#{role}: #{first}"
      for slug <- slugs, do: assert(text =~ slug)
    end
  end

  test "set_goal combines a role with a stack template", %{scope: scope, elixir: elixir} do
    input = %{"template" => "backend-engineer", "stack" => "stack-elixir"}

    assert {:ok, %{status: "saved", title: "Backend engineer · Elixir"}} =
             Tools.dispatch(scope, "set_goal", input)

    assert %{template_key: "backend-engineer+stack-elixir", target_stack: "Learn Elixir"} =
             Learners.get_goal(scope)

    assert elixir.id in Enum.map(Learners.list_goal_skills(scope), & &1.skill_id)
  end

  test "set_goal sets Full-stack engineer · Elixir", %{scope: scope} do
    input = %{"template" => "fullstack-engineer", "stack" => "stack-elixir"}

    assert {:ok, %{status: "saved", title: "Full-stack engineer · Elixir"}} =
             Tools.dispatch(scope, "set_goal", input)

    assert Learners.get_goal(scope).template_key == "fullstack-engineer+stack-elixir"
  end

  test "set_goal refuses a stack that is not on the role's list and names the role's stacks", %{
    scope: scope,
    elixir: elixir
  } do
    goal(scope, [elixir])
    input = %{"template" => "frontend-engineer", "stack" => "stack-elixir"}

    assert {:error, message} = Tools.dispatch(scope, "set_goal", input)
    for s <- Skills.role_stacks("frontend-engineer"), do: assert(message =~ s.slug)
    assert Learners.get_goal(scope).title == "Ship"
  end

  test "set_goal from explicit skills", %{scope: scope, elixir: elixir} do
    input = %{
      "kind" => "project",
      "title" => "Ship it",
      "skills" => [%{"skill_id" => elixir.id, "target_level" => 4}]
    }

    assert {:ok, %{status: "saved"}} = Tools.dispatch(scope, "set_goal", input)
    assert [%{target_level: 4}] = Learners.list_goal_skills(scope)
  end

  test "adjust_goal adds and removes a goal skill", %{scope: scope, elixir: elixir, ecto: ecto} do
    goal(scope, [elixir])

    add = %{"action" => "add", "skill_id" => ecto.id, "target_level" => 2}
    assert {:ok, %{status: "added"}} = Tools.dispatch(scope, "adjust_goal", add)
    assert length(Learners.list_goal_skills(scope)) == 2

    remove = %{"action" => "remove", "skill_id" => ecto.id, "target_level" => nil}
    assert {:ok, %{status: "removed"}} = Tools.dispatch(scope, "adjust_goal", remove)
    assert length(Learners.list_goal_skills(scope)) == 1
  end

  test "add_custom_skill creates a skill owned by the session learner", %{
    scope: scope,
    other: other
  } do
    input = %{"name" => "Our Billing API", "kind" => "tool", "base_hours" => 6, "category" => nil}
    assert {:ok, %{skill_id: id}} = Tools.dispatch(scope, "add_custom_skill", input)

    assert %Skill{learner_id: owner} = Repo.get!(Skill, id)
    assert owner == scope.learner.id
    assert {:ok, _} = Switchback.Skills.fetch_skill(scope, id)
    assert {:error, :not_found} = Switchback.Skills.fetch_skill(other, id)
  end

  test "reorder moves a free skill and stores the preference", %{
    scope: scope,
    elixir: elixir,
    ecto: ecto
  } do
    other_free = skill("Rust", "rust")
    goal(scope, [elixir, ecto, other_free])

    input = %{"skill_id" => other_free.id, "position" => 1, "insist" => false}
    assert {:ok, %{status: "moved"}} = Tools.dispatch(scope, "reorder", input)
    assert Switchback.Learners.get_learner(scope.learner.id).order_preferences != []
  end

  test "a tool that changes the plan tells the open pages", %{
    scope: scope,
    elixir: elixir,
    ecto: ecto
  } do
    other_free = skill("Rust", "rust")
    goal(scope, [elixir, ecto, other_free])
    {:ok, _} = Switchback.Paths.current_with_version(scope)
    :ok = Switchback.Paths.subscribe(scope)

    input = %{"skill_id" => other_free.id, "position" => 1, "insist" => false}
    assert {:ok, %{status: "moved"}} = Tools.dispatch(scope, "reorder", input)
    assert_receive {:plan_changed, _version}
  end

  test "a tool that changes nothing writes no new plan version", %{scope: scope, elixir: elixir} do
    goal(scope, [elixir])
    {:ok, %{version: version}} = Switchback.Paths.current_with_version(scope)
    :ok = Switchback.Paths.subscribe(scope)

    same = %{"minutes_per_day" => 20, "weekdays" => [1, 2, 3, 4, 5]}
    assert {:ok, _} = Tools.dispatch(scope, "set_time_budget", same)

    assert {:ok, %{version: ^version}} = Switchback.Paths.current_with_version(scope)
    assert [_one] = Switchback.Paths.history(scope)
    refute_received {:plan_changed, _}
  end

  test "a failed plan-version write after the commit still returns the tool's result", %{
    scope: scope,
    elixir: elixir
  } do
    goal(scope, [elixir])

    Repo.query!(
      "CREATE TRIGGER refuse_versions BEFORE INSERT ON plan_versions BEGIN SELECT RAISE(ABORT, 'disk full'); END"
    )

    input = %{"minutes_per_day" => 45, "weekdays" => [1, 3]}

    log =
      ExUnit.CaptureLog.capture_log(fn ->
        assert {:ok, %{minutes_per_day: 45}} = Tools.dispatch(scope, "set_time_budget", input)
      end)

    assert log =~ "plan version not stored"
    assert log =~ "Exqlite.Error"
    refute log =~ "disk full"
    assert Learners.get_learner(scope.learner.id).minutes_per_day == 45
  end

  test "reorder refuses against a hard prerequisite with the chain", %{
    scope: scope,
    elixir: elixir,
    phoenix: phoenix
  } do
    goal(scope, [elixir, phoenix])

    input = %{"skill_id" => phoenix.id, "position" => 1, "insist" => true}

    assert {:ok, %{status: "refused", chain: [_, _ | _], routes: [_ | _]}} =
             Tools.dispatch(scope, "reorder", input)

    assert Switchback.Learners.get_learner(scope.learner.id).order_preferences == []
  end

  test "reorder pushes back once, then complies when insisted", %{
    scope: scope,
    elixir: elixir,
    ecto: ecto
  } do
    goal(scope, [elixir, ecto])

    input = %{"skill_id" => ecto.id, "position" => 1, "insist" => false}

    assert {:ok, %{status: "pushback", reason: _, alternative: %{position: _}}} =
             Tools.dispatch(scope, "reorder", input)

    assert {:ok, %{status: "moved"}} =
             Tools.dispatch(scope, "reorder", %{input | "insist" => true})
  end

  test "reorder of a skill outside the path is an error", %{
    scope: scope,
    elixir: elixir,
    phoenix: phoenix
  } do
    goal(scope, [elixir])
    input = %{"skill_id" => phoenix.id, "position" => 1, "insist" => false}

    assert {:error, "that skill is not in the learning path"} =
             Tools.dispatch(scope, "reorder", input)
  end

  test "set_time_budget validates through the UI changeset", %{scope: scope} do
    input = %{"minutes_per_day" => 45, "weekdays" => [1, 3]}

    assert {:ok, %{minutes_per_day: 45, weekdays: [1, 3]}} =
             Tools.dispatch(scope, "set_time_budget", input)

    assert {:error, message} =
             Tools.dispatch(scope, "set_time_budget", %{"minutes_per_day" => 5, "weekdays" => [1]})

    assert message =~ "minutes_per_day"
    assert Switchback.Learners.get_learner(scope.learner.id).minutes_per_day == 45
  end

  test "record_progress logs today's minutes on a skill and a repeat replaces them", %{
    scope: scope,
    elixir: elixir
  } do
    today = Switchback.Clock.today()
    input = %{"skill_id" => elixir.id, "minutes" => 20}

    assert {:ok, %{status: "recorded", minutes: 20}} =
             Tools.dispatch(scope, "record_progress", input)

    assert {:ok, _} = Tools.dispatch(scope, "record_progress", %{input | "minutes" => 35})

    assert [%{minutes: 35}] =
             Repo.all(
               from s in Switchback.Paths.SessionLog,
                 where: s.learner_id == ^scope.learner.id and s.on == ^today
             )
  end

  test "record_progress with a null skill_id logs today's skill and names it", %{
    scope: scope,
    elixir: elixir,
    phoenix: phoenix
  } do
    goal(scope, [elixir, phoenix])
    input = %{"skill_id" => nil, "minutes" => 20, "evidence" => nil}

    assert {:ok, %{status: "recorded", skill_id: id, skill: "Elixir", minutes: 20}} =
             Tools.dispatch(scope, "record_progress", input)

    assert id == elixir.id
  end

  test "record_progress with a null skill_id and no path asks for the skill", %{scope: scope} do
    input = %{"skill_id" => nil, "minutes" => 20, "evidence" => nil}
    assert {:error, message} = Tools.dispatch(scope, "record_progress", input)
    assert message =~ "skill_id"
    assert Repo.all(Switchback.Paths.SessionLog) == []
  end

  test "record_progress stores the coach as source with the note, and refuses a long note", %{
    scope: scope,
    elixir: elixir
  } do
    input = %{"skill_id" => elixir.id, "minutes" => 20, "evidence" => "GenServer counter passes"}
    assert {:ok, %{status: "recorded"}} = Tools.dispatch(scope, "record_progress", input)

    assert [%{source: :coach, evidence: "GenServer counter passes"}] =
             Repo.all(Switchback.Paths.SessionLog)

    long = %{input | "evidence" => String.duplicate("x", 301)}
    assert {:error, message} = Tools.dispatch(scope, "record_progress", long)
    assert message =~ "evidence"
  end

  test "record_progress refuses an evidence that is not a string", %{scope: scope, elixir: elixir} do
    input = %{"skill_id" => elixir.id, "minutes" => 20, "evidence" => 42}
    assert {:error, message} = Tools.dispatch(scope, "record_progress", input)
    assert message =~ "evidence"
    assert Repo.all(Switchback.Paths.SessionLog) == []
  end

  test "record_progress without a note, or with a null one, stores none", %{
    scope: scope,
    elixir: elixir
  } do
    input = %{"skill_id" => elixir.id, "minutes" => 20, "evidence" => nil}
    assert {:ok, _} = Tools.dispatch(scope, "record_progress", input)
    assert [%{source: :coach, evidence: nil}] = Repo.all(Switchback.Paths.SessionLog)
  end

  test "the record_progress spec lists evidence as a required nullable string" do
    spec = Enum.find(ToolSpecs.specs(), &(&1.name == "record_progress"))
    assert "evidence" in Enum.map(spec.input_schema.required, &to_string/1)
    assert %{type: ["string", "null"], maxLength: 300} = spec.input_schema.properties.evidence
  end

  test "record_progress refuses bad minutes and skills the learner cannot see", %{
    scope: scope,
    other: other,
    elixir: elixir
  } do
    assert {:error, message} =
             Tools.dispatch(scope, "record_progress", %{"skill_id" => elixir.id, "minutes" => 0})

    assert message =~ "minutes"

    mine =
      Repo.insert!(%Skill{
        name: "Mine",
        slug: "mine",
        kind: :tool,
        base_hours: 2.0,
        learner_id: other.learner.id
      })

    assert {:error, _} =
             Tools.dispatch(scope, "record_progress", %{"skill_id" => mine.id, "minutes" => 10})
  end

  test "search_skills finds the learner's own custom skills and not another's", %{
    scope: scope,
    other: other
  } do
    {:ok, _} =
      Switchback.Skills.create_custom_skill(scope, %{name: "Zigzag", kind: :tool, base_hours: 3})

    assert {:ok, %{skills: [%{name: "Zigzag"}]}} =
             Tools.dispatch(scope, "search_skills", %{"query" => "zigzag"})

    assert {:ok, %{skills: []}} = Tools.dispatch(other, "search_skills", %{"query" => "zigzag"})
  end

  test "offer_replies returns bounded reply buttons", %{scope: scope} do
    assert {:ok, %{replies: ["Yes", "No"]}} =
             Tools.dispatch(scope, "offer_replies", %{"replies" => ["Yes", "No"]})

    assert {:error, _} = Tools.dispatch(scope, "offer_replies", %{"replies" => []})

    five = for n <- 1..5, do: "r#{n}"
    assert {:ok, %{replies: ^five}} = Tools.dispatch(scope, "offer_replies", %{"replies" => five})

    assert {:error, _} =
             Tools.dispatch(scope, "offer_replies", %{"replies" => five ++ ["r6"]})
  end

  test "offer_replies kind years sends one reply per rubric line, whatever the model wrote", %{
    scope: scope
  } do
    years = [
      "Under 1 year, tutorials only",
      "1-2 years, side projects",
      "2-4 years, shipped real work",
      "4-7 years, owned a system",
      "7+ years, others rely on me"
    ]

    for replies <- [nil, [], ["Under 1 year", "1-2 years", "2-4 years", "4+ years"]] do
      assert {:ok, %{replies: ^years}} =
               Tools.dispatch(scope, "offer_replies", %{"kind" => "years", "replies" => replies})
    end
  end

  test "unknown tool name is an error and never creates an atom", %{scope: scope} do
    name = "no_such_tool_#{System.unique_integer([:positive])}"
    assert {:error, message} = Tools.dispatch(scope, name, %{})
    assert message =~ "unknown tool"
    assert_raise ArgumentError, fn -> String.to_existing_atom(name) end
  end

  test "failure row 9: invalid tool input returns an error and changes nothing", %{
    scope: scope,
    elixir: elixir
  } do
    bad = [
      {"update_profile", %{"action" => "set", "skill_id" => elixir.id, "level" => 9}},
      {"update_profile", %{"action" => "explode"}},
      {"update_profile", "not a map"},
      {"set_goal", %{"kind" => "project", "title" => String.duplicate("x", 500), "skills" => []}},
      {"search_skills", %{"query" => String.duplicate("a", 500)}},
      {"adjust_goal", %{"action" => "add", "skill_id" => "abc", "target_level" => 2}},
      {"add_custom_skill", %{"name" => "", "kind" => "bogus", "base_hours" => -1}}
    ]

    for {name, input} <- bad do
      assert {:error, message} = Tools.dispatch(scope, name, input)
      assert is_binary(message)
    end

    assert Learners.list_profile(scope) == []
    assert Learners.get_goal(scope) == nil
    assert Repo.aggregate(from(s in Skill, where: not is_nil(s.learner_id)), :count) == 0
  end

  test "a failing multi-row call changes nothing", %{scope: scope, elixir: elixir} do
    goal(scope, [elixir])

    input = %{
      "kind" => "project",
      "title" => "New",
      "skills" => [
        %{"skill_id" => elixir.id, "target_level" => 2},
        %{"skill_id" => 999_999, "target_level" => 2}
      ]
    }

    assert {:error, _} = Tools.dispatch(scope, "set_goal", input)
    assert Learners.get_goal(scope).title == "Ship"
  end

  test "scope: a learner id in the input cannot reach another learner", %{
    scope: scope,
    other: other,
    elixir: elixir
  } do
    input = %{
      "action" => "set",
      "skill_id" => elixir.id,
      "level" => 2,
      "learner_id" => other.learner.id
    }

    Tools.dispatch(scope, "update_profile", input)
    assert Learners.list_profile(other) == []
    assert [_] = Learners.list_profile(scope)

    Tools.dispatch(scope, "set_time_budget", %{
      "minutes_per_day" => 90,
      "weekdays" => [2],
      "learner_id" => other.learner.id
    })

    assert Learners.get_learner(other.learner.id).minutes_per_day == 20
  end

  test "a foreign custom skill id is refused everywhere", %{scope: scope, other: other} do
    foreign = skill("Secret", "secret-skill", %{learner_id: other.learner.id})

    calls = [
      {"update_profile", %{"action" => "set", "skill_id" => foreign.id, "level" => 2}},
      {"adjust_goal", %{"action" => "add", "skill_id" => foreign.id, "target_level" => 2}},
      {"reorder", %{"skill_id" => foreign.id, "position" => 1, "insist" => false}},
      {"set_goal",
       %{
         "kind" => "project",
         "title" => "X",
         "skills" => [%{"skill_id" => foreign.id, "target_level" => 2}]
       }}
    ]

    for {name, input} <- calls do
      assert {:error, _} = Tools.dispatch(scope, name, input)
    end

    assert Learners.list_profile(scope) == []
    assert Learners.get_goal(scope) == nil
    assert {:ok, %{skills: []}} = Tools.dispatch(scope, "search_skills", %{"query" => "secret"})
  end

  test "update_profile set whitelists what the model sends", %{scope: scope, elixir: elixir} do
    base = %{"action" => "set", "skill_id" => elixir.id, "level" => 3}

    for bad <- [
          %{"level" => 9},
          %{"level" => "3"},
          %{"years" => -1},
          %{"years" => "lots"},
          %{"evidence" => String.duplicate("x", 301)}
        ] do
      assert {:error, _} = Tools.dispatch(scope, "update_profile", Map.merge(base, bad))
    end

    forged = Map.merge(base, %{"source" => "manual", "confirmed" => true, "confidence" => 100})
    assert {:ok, _} = Tools.dispatch(scope, "update_profile", forged)

    assert [%{level: 3, source: :coach, confirmed: false, confidence: 80}] =
             Learners.list_profile(scope)
  end

  test "import_from_github reads the account into the scope's learner only", %{
    scope: scope,
    other: other
  } do
    Repo.insert!(%Skill{name: "React.js", slug: "react", kind: :framework, base_hours: 20.0})
    Switchback.GitHubFixtures.stub()

    input = %{
      "username" => Switchback.GitHubFixtures.username(),
      "learner_id" => other.learner.id
    }

    assert {:ok, %{status: "imported", added: added}} =
             Tools.dispatch(scope, "import_from_github", input)

    assert added >= 1
    assert [%{source: :github}] = Learners.list_profile(scope)
    assert Learners.list_profile(other) == []
  end

  test "import_from_github turns a GitHub failure into a message for the model", %{scope: scope} do
    Switchback.GitHubFixtures.stub()

    assert {:error, message} =
             Tools.dispatch(scope, "import_from_github", %{"username" => "no-such-user-xyz"})

    assert message =~ "No GitHub user"
    assert {:error, _} = Tools.dispatch(scope, "import_from_github", %{"username" => 5})
  end

  describe "the skip check" do
    setup %{scope: scope} do
      ruby = skill("Ruby", "ruby")
      target = skill("Rust", "rust")
      Repo.insert!(%Switchback.Skills.Transfer{from_id: ruby.id, to_id: target.id, percent: 30})
      {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: ruby.id, level: 3})
      goal(scope, [target])
      {:ok, _} = Switchback.Paths.current_with_version(scope)
      %{target: target, code: %{"language" => "Elixir", "code" => "Enum.map([1], & &1)"}}
    end

    defp show(scope, target, code, extra \\ %{}) do
      input = Map.merge(%{"skill_id" => target.id, "caption" => "What does this do?"}, code)
      Tools.dispatch(scope, "show_code", Map.merge(input, extra))
    end

    defp check(scope, target, message, opts \\ [], input \\ %{}) do
      input =
        Map.merge(
          %{
            "skill_id" => target.id,
            "verdict" => "shown",
            "question" => "What does it do?",
            "answer_quote" => "maps over the list",
            "reason" => "Named the behaviour."
          },
          input
        )

      opts = Keyword.merge([replied: true, message: message, last_shown: target.id], opts)
      Tools.dispatch(scope, "record_skip_check", input, opts)
    end

    defp credit(scope, target) do
      {:ok, plan} = Switchback.Paths.current(scope)
      Enum.find(plan.gap_items, &(&1.skill_id == target.id)).skip_credit
    end

    test "show_code shows parsed Elixir and records nothing", %{
      scope: scope,
      target: target,
      code: code
    } do
      assert {:ok, %{label: "Elixir · parsed", code: shown}} = show(scope, target, code)
      assert shown == code["code"]
      assert Learners.list_skip_checks(scope) == []
    end

    test "show_code labels other languages as not checked", %{scope: scope, target: target} do
      code = %{"language" => "Ruby", "code" => "def (("}
      assert {:ok, %{label: "Ruby · not checked"}} = show(scope, target, code)
    end

    test "show_code refuses a step with no skip credit or one that is not open", %{
      scope: scope,
      code: code,
      elixir: elixir
    } do
      assert {:error, message} = show(scope, elixir, code)
      assert message =~ "open step with a skip credit"
    end

    test "show_code for a learner with no goal says to set one first", %{
      other: other,
      target: target,
      code: code
    } do
      assert {:error, message} = show(other, target, code)
      assert message =~ "no goal yet"
    end

    test "failure row 16: Elixir that does not parse is an error and nothing is shown", %{
      scope: scope,
      target: target
    } do
      code = %{"language" => "elixir", "code" => "def broken(, do: end end"}
      assert {:error, message} = show(scope, target, code)
      assert message =~ "does not parse"
      assert Learners.list_skip_checks(scope) == []
    end

    test "failure row 15: a quote that is not in the reply records nothing", %{
      scope: scope,
      target: target
    } do
      before = Switchback.Paths.versions(scope)

      assert {:error, message} =
               check(scope, target, "I think it prints a list", [], %{
                 "answer_quote" => "maps over the list"
               })

      assert message =~ "words from the learner's reply"
      assert Learners.list_skip_checks(scope) == []
      assert Switchback.Paths.versions(scope) == before
    end

    test "failure row 17: a starter records nothing", %{scope: scope, target: target} do
      assert {:error, message} = check(scope, target, "it maps over the list", replied: false)
      assert message =~ "not replied"
      assert Learners.list_skip_checks(scope) == []
    end

    test "failure row 17: a skill other than the last shown records nothing", %{
      scope: scope,
      target: target,
      elixir: elixir
    } do
      assert {:error, message} =
               check(scope, target, "it maps over the list", last_shown: elixir.id)

      assert message =~ "last showed"
      assert {:error, _} = check(scope, target, "it maps over the list", last_shown: nil)
      assert Learners.list_skip_checks(scope) == []
    end

    test "a shown check is recorded by the coach and the new plan version is the coach's", %{
      scope: scope,
      target: target
    } do
      generic = credit(scope, target)

      assert {:ok, %{status: "recorded", verdict: "shown"}} =
               check(scope, target, "It maps over the list, adding nothing")

      assert [%{verdict: :shown, source: :coach, answer: "maps over the list"}] =
               Learners.list_skip_checks(scope)

      assert credit(scope, target).percent == generic.percent + 15
      assert [%{author: :coach}, %{author: :you}] = Switchback.Paths.versions(scope)
    end

    test "the I don't know reply is recorded as not shown whatever the model sent", %{
      scope: scope,
      target: target
    } do
      reply = Switchback.Coach.SkipCheck.dont_know()

      assert {:ok, %{verdict: "not_shown"}} =
               check(scope, target, reply, [], %{"answer_quote" => reply, "verdict" => "shown"})

      assert [%{verdict: :not_shown}] = Learners.list_skip_checks(scope)
    end

    test "a skip check quote of 400 characters is recorded and 501 is refused", %{
      scope: scope,
      target: target
    } do
      long = String.duplicate("word ", 80)

      assert {:ok, %{status: "recorded"}} =
               check(scope, target, long, [], %{"answer_quote" => long})

      assert [%{answer: answer}] = Learners.list_skip_checks(scope)
      assert String.length(answer) == 399

      too_long = String.duplicate("w", 501)

      assert {:error, message} =
               check(scope, target, too_long, [], %{"answer_quote" => too_long})

      assert message =~ "answer_quote must be 1 to 500"
    end

    test "show_code refuses a step whose level already meets the target", %{
      scope: scope,
      target: target,
      code: code
    } do
      {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: target.id, level: 3})
      assert {:error, message} = show(scope, target, code)
      assert message =~ "open step with a skip credit"
    end

    test "adjust_goal stores its plan version by the coach", %{
      scope: scope,
      ecto: ecto
    } do
      assert {:ok, _} =
               Tools.dispatch(scope, "adjust_goal", %{
                 "action" => "add",
                 "skill_id" => ecto.id,
                 "target_level" => 3
               })

      assert [%{author: :coach} | _] = Switchback.Paths.versions(scope)
    end
  end
end
