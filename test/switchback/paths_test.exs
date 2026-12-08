defmodule Switchback.PathsTest do
  use Switchback.DataCase, async: false

  alias Switchback.{Learners, Paths}
  alias Switchback.Learners.Scope
  alias Switchback.Planning.Plan
  alias Switchback.Skills.Skill

  setup do
    {:ok, learner} = Learners.create_learner()
    %{scope: Scope.for_learner(learner)}
  end

  test "no goal gives {:error, :no_goal}", %{scope: scope} do
    assert {:error, :no_goal} = Paths.current(scope)
  end

  test "a learner with a goal gets a plan from their own data", %{scope: scope} do
    elixir =
      Repo.insert!(%Skill{name: "Elixir", slug: "elixir", kind: :language, base_hours: 30.0})

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :project,
        title: "Ship",
        skills: [%{skill_id: elixir.id, target_level: 3}]
      })

    {:ok, _} = Learners.set_time_budget(scope, %{minutes_per_day: 60, weekdays: [1, 2, 3]})

    assert {:ok, %Plan{steps: [step], schedule: schedule}} = Paths.current(scope)
    assert step.skill_id == elixir.id
    assert schedule.total_sessions > 0

    assert Enum.all?(
             Enum.flat_map(schedule.steps, & &1.dates),
             &(Date.day_of_week(&1) in [1, 2, 3])
           )
  end

  test "without a GitHub import the plan counts the distance from the stack the profile shows",
       %{scope: scope} do
    csharp = Repo.insert!(%Skill{name: "C#", slug: "csharp", kind: :language, base_hours: 30.0})

    elixir =
      Repo.insert!(%Skill{name: "Elixir", slug: "elixir", kind: :language, base_hours: 30.0})

    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: csharp.id, level: 5})

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :project,
        title: "Ship",
        target_stack: "Elixir",
        skills: [%{skill_id: elixir.id, target_level: 3}]
      })

    assert {:ok, %Plan{estimates: estimates}} = Paths.current(scope)
    assert estimates[elixir.id].distance == :far
  end

  describe "preview_completion/2" do
    setup %{scope: scope} do
      [one, two] =
        for {name, hours} <- [{"One", 100.0}, {"Two", 50.0}] do
          Repo.insert!(%Skill{
            name: name,
            slug: String.downcase(name),
            kind: :tool,
            base_hours: hours
          })
        end

      {:ok, _} =
        Learners.set_goal(scope, %{
          kind: :project,
          title: "Ship",
          skills: [%{skill_id: one.id, target_level: 3}, %{skill_id: two.id, target_level: 3}]
        })

      {:ok, _} =
        Learners.set_time_budget(scope, %{minutes_per_day: 60, weekdays: [1, 2, 3, 4, 5]})

      %{one: one, two: two}
    end

    test "marking a step done gives an earlier finish and fewer hours, and writes nothing", %{
      scope: scope,
      one: one,
      two: two
    } do
      {:ok, now} = Paths.current(scope)
      assert {:ok, after_done} = Paths.preview_completion(scope, one.id)

      assert Date.compare(after_done.finish_date, now.finish_date) == :lt
      assert after_done.total_hours == now.total_hours - now.estimates[one.id].total

      assert Enum.map(
               Enum.filter(after_done.steps, &Switchback.Planning.Step.open?/1),
               & &1.skill_id
             ) == [two.id]

      assert Learners.list_profile(scope) == []
      assert Paths.versions(scope) == []
    end

    test "refuses a skill that is not a step", %{scope: scope, two: two} do
      assert {:error, :not_a_step} = Paths.preview_completion(scope, two.id + 100)

      {:ok, other} = Learners.create_learner()
      assert {:error, :no_goal} = Paths.preview_completion(Scope.for_learner(other), two.id)
    end
  end

  describe "preview_target/3" do
    setup %{scope: scope} do
      elixir =
        Repo.insert!(%Skill{name: "Elixir", slug: "elixir", kind: :language, base_hours: 100.0})

      {:ok, _} =
        Learners.set_goal(scope, %{
          kind: :project,
          title: "Ship",
          skills: [%{skill_id: elixir.id, target_level: 4}]
        })

      {:ok, _} =
        Learners.set_time_budget(scope, %{minutes_per_day: 60, weekdays: [1, 2, 3, 4, 5]})

      %{elixir: elixir}
    end

    test "a lower target gives fewer hours and an earlier finish, and writes nothing", %{
      scope: scope,
      elixir: elixir
    } do
      {:ok, now} = Paths.current(scope)

      assert {:ok, lower} = Paths.preview_target(scope, elixir.id, 2)

      assert lower.total_hours < now.total_hours
      assert Date.compare(lower.finish_date, now.finish_date) == :lt
      assert {:ok, ^now} = Paths.current(scope)
      assert [%{target_level: 4}] = Learners.list_goal_skills(scope)
      assert Paths.versions(scope) == []
    end

    test "target_impact/3 pairs the hours and finish date now with the changed ones", %{
      scope: scope,
      elixir: elixir
    } do
      {:ok, now} = Paths.current(scope)
      {:ok, lower} = Paths.preview_target(scope, elixir.id, 2)

      assert {:ok, %{hours: hours, finish: finish}} = Paths.target_impact(scope, elixir.id, 2)
      assert hours == {now.total_hours, lower.total_hours}
      assert finish == {now.finish_date, lower.finish_date}
      assert {:error, :not_in_goal} = Paths.target_impact(scope, elixir.id + 1, 2)
    end

    test "the saved level previews as the current plan", %{scope: scope, elixir: elixir} do
      {:ok, now} = Paths.current(scope)
      assert {:ok, ^now} = Paths.preview_target(scope, elixir.id, 4)
    end

    test "refuses a learner without a goal and a skill outside the goal", %{
      scope: scope,
      elixir: elixir
    } do
      assert {:error, :not_in_goal} = Paths.preview_target(scope, elixir.id + 1, 2)

      {:ok, other} = Learners.create_learner()
      assert {:error, :no_goal} = Paths.preview_target(Scope.for_learner(other), elixir.id, 2)
    end
  end

  test "a custom skill of the learner is planned, so the graph carries it", %{scope: scope} do
    custom =
      Repo.insert!(%Skill{
        name: "Internal tool",
        slug: "internal-tool",
        kind: :tool,
        base_hours: 6.0,
        learner_id: scope.learner.id
      })

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :project,
        title: "Ship",
        skills: [%{skill_id: custom.id, target_level: 2}]
      })

    assert {:ok, %Plan{steps: [step]}} = Paths.current(scope)
    assert step.skill_id == custom.id
  end

  test "a recorded check lowers the step's hours and clearing it restores the generic credit", %{
    scope: scope
  } do
    ruby = Repo.insert!(%Skill{name: "Ruby", slug: "ruby", kind: :language, base_hours: 40.0})

    elixir =
      Repo.insert!(%Skill{name: "Elixir", slug: "elixir2", kind: :language, base_hours: 40.0})

    Repo.insert!(%Switchback.Skills.Transfer{from_id: ruby.id, to_id: elixir.id, percent: 30})
    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: ruby.id, level: 3})

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :project,
        title: "Ship",
        skills: [%{skill_id: elixir.id, target_level: 3}]
      })

    hours = fn ->
      {:ok, plan} = Paths.current(scope)
      {plan.estimates[elixir.id].total, hd(plan.gap_items).skip_credit}
    end

    {generic_hours, generic} = hours.()
    assert generic && generic.basis == "generic"

    {:ok, _} =
      Learners.record_skip_check(scope, %{
        skill_id: elixir.id,
        verdict: :shown,
        question: "q",
        answer: "a",
        reason: "r"
      })

    {checked_hours, checked} = hours.()
    assert checked.basis == "checked"
    assert checked.percent == generic.percent + 15
    assert checked_hours < generic_hours

    {:ok, _} = Learners.clear_skip_check(scope, elixir.id)
    assert hours.() == {generic_hours, generic}
  end

  describe "clear_skip_check/2 and restore_skip_check/2" do
    setup %{scope: scope} do
      ruby = Repo.insert!(%Skill{name: "Ruby", slug: "ruby", kind: :language, base_hours: 40.0})

      elixir =
        Repo.insert!(%Skill{name: "Elixir", slug: "elixir2", kind: :language, base_hours: 40.0})

      Repo.insert!(%Switchback.Skills.Transfer{from_id: ruby.id, to_id: elixir.id, percent: 30})
      {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: ruby.id, level: 3})

      {:ok, _} =
        Learners.set_goal(scope, %{
          kind: :project,
          title: "Ship",
          skills: [%{skill_id: elixir.id, target_level: 3}]
        })

      {:ok, _} =
        Learners.record_skip_check(scope, %{
          skill_id: elixir.id,
          verdict: :shown,
          question: "q",
          answer: "a",
          reason: "r"
        })

      {:ok, _} = Paths.current_with_version(scope, author: :coach)
      %{skill_id: elixir.id}
    end

    test "clearing deletes the check and stores one :you version", %{scope: scope, skill_id: id} do
      before = length(Paths.versions(scope))

      assert {:ok, %{skill_id: ^id}} = Paths.clear_skip_check(scope, id)

      assert Learners.list_skip_checks(scope) == []
      versions = Paths.versions(scope)
      assert length(versions) == before + 1
      assert hd(versions).author == :you
    end

    test "restoring puts the check back and stores one :you version", %{
      scope: scope,
      skill_id: id
    } do
      {:ok, check} = Paths.clear_skip_check(scope, id)
      before = length(Paths.versions(scope))

      assert {:ok, %{skill_id: ^id}} = Paths.restore_skip_check(scope, check)

      assert [%{skill_id: ^id}] = Learners.list_skip_checks(scope)
      versions = Paths.versions(scope)
      assert length(versions) == before + 1
      assert hd(versions).author == :you
    end

    test "restoring for a learner with no goal rolls the check back", %{
      scope: scope,
      skill_id: id
    } do
      {:ok, check} = Paths.clear_skip_check(scope, id)
      {:ok, other} = Learners.create_learner()
      other = Scope.for_learner(other)

      assert {:error, :no_goal} = Paths.restore_skip_check(other, check)
      assert Learners.list_skip_checks(other) == []
      assert Paths.versions(other) == []
    end

    test "clearing a check that is not there changes nothing", %{scope: scope, skill_id: id} do
      {:ok, _} = Paths.clear_skip_check(scope, id)
      before = length(Paths.versions(scope))

      assert {:error, :not_found} = Paths.clear_skip_check(scope, id)
      assert length(Paths.versions(scope)) == before
    end
  end

  describe "pruning stale order waivers on read" do
    test "a refused write is logged by kind and the plan still loads", %{scope: scope} do
      [x, y] =
        for {name, slug} <- [{"Elixir", "elixir"}, {"Ecto", "ecto"}],
            do: Repo.insert!(%Skill{name: name, slug: slug, kind: :language, base_hours: 10.0})

      {:ok, _} =
        Learners.set_goal(scope, %{
          kind: :project,
          title: "Ship",
          skills: [%{skill_id: x.id, target_level: 3}, %{skill_id: y.id, target_level: 3}]
        })

      {:ok, _} = Learners.set_time_budget(scope, %{minutes_per_day: 60, weekdays: [1, 2, 3]})
      {:ok, _} = Learners.set_order(scope, [x.id, y.id], [[x.id, y.id]])

      Repo.query!(
        "CREATE TRIGGER refuse_learner_writes BEFORE UPDATE ON learners BEGIN SELECT RAISE(ABORT, 'disk full'); END"
      )

      log =
        ExUnit.CaptureLog.capture_log(fn ->
          assert {:ok, %{plan: %Plan{}}} = Paths.current_with_version(scope)
        end)

      assert log =~ "stale waivers not pruned"
      assert log =~ "Exqlite.Error"
      refute log =~ "disk full"
    end
  end
end
