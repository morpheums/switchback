defmodule Switchback.Paths.VersionsTest do
  use Switchback.DataCase, async: false

  alias Switchback.{Learners, Paths}
  alias Switchback.Learners.Scope
  alias Switchback.Paths.PlanVersion
  alias Switchback.Planning.Diff
  alias Switchback.Skills.Skill

  setup do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)

    elixir =
      Repo.insert!(%Skill{name: "Elixir", slug: "elixir", kind: :language, base_hours: 30.0})

    {:ok, _} = set_goal(scope, elixir, 3)
    {:ok, _} = Learners.set_time_budget(scope, %{minutes_per_day: 60, weekdays: [1, 2, 3]})
    %{scope: scope, elixir: elixir}
  end

  defp set_goal(scope, skill, level) do
    Learners.set_goal(scope, %{
      kind: :project,
      title: "Ship",
      skills: [%{skill_id: skill.id, target_level: level}]
    })
  end

  defp version_count(scope), do: length(Paths.versions(scope))

  test "no goal gives {:error, :no_goal}" do
    {:ok, learner} = Learners.create_learner()
    assert {:error, :no_goal} = Paths.current_with_version(Scope.for_learner(learner))
  end

  test "calling it twice with no change stores one version", %{scope: scope} do
    assert {:ok, %{version: first}} = Paths.current_with_version(scope)
    assert {:ok, %{version: second}} = Paths.current_with_version(scope)
    assert first.number == 1
    assert second.id == first.id
    assert version_count(scope) == 1
  end

  test "a change stores a second version with a non-empty diff", %{scope: scope, elixir: elixir} do
    {:ok, %{version: first}} = Paths.current_with_version(scope)
    {:ok, _} = set_goal(scope, elixir, 5)

    assert {:ok, %{version: second, diff: diff}} = Paths.current_with_version(scope)
    assert second.number == first.number + 1
    refute Diff.empty?(diff)
    assert version_count(scope) == 2
  end

  test "logging a session is progress, not a new version", %{scope: scope} do
    {:ok, _} = Paths.current_with_version(scope)
    {:ok, _} = Paths.record_session(scope, ~D[2026-12-07])
    {:ok, _} = Paths.current_with_version(scope)
    assert version_count(scope) == 1
  end

  test "a budget change stores a new version", %{scope: scope} do
    {:ok, _} = Paths.current_with_version(scope)
    {:ok, _} = Learners.set_time_budget(scope, %{minutes_per_day: 20, weekdays: [1, 2, 3]})
    {:ok, _} = Paths.current_with_version(scope)
    assert version_count(scope) == 2
  end

  test "a subscriber receives the broadcast after a change", %{scope: scope, elixir: elixir} do
    :ok = Paths.subscribe(scope)
    {:ok, %{version: first}} = Paths.current_with_version(scope)
    assert_receive {:plan_changed, %PlanVersion{number: 1}}

    {:ok, _} = Paths.current_with_version(scope)
    refute_receive {:plan_changed, _}

    {:ok, _} = set_goal(scope, elixir, 5)
    {:ok, %{version: second}} = Paths.current_with_version(scope)
    assert_receive {:plan_changed, %PlanVersion{id: id}}
    assert id == second.id
    assert second.id != first.id
  end

  test "store_version broadcasts by default and stays quiet with broadcast: false", %{
    scope: scope
  } do
    {:ok, %{plan: plan}} = Paths.current_with_version(scope)
    :ok = Paths.subscribe(scope)

    assert {:ok, %{number: 2}} = Paths.store_version(scope, plan, "quiet", broadcast: false)
    refute_receive {:plan_changed, _}

    assert {:ok, %{number: 3} = loud} = Paths.store_version(scope, plan, "loud")
    assert_receive {:plan_changed, ^loud}
  end

  test "a version needs a positive number and a cause", %{scope: scope} do
    {:ok, %{plan: plan}} = Paths.current_with_version(scope)
    id = scope.learner.id

    assert PlanVersion.build(id, 1, plan, "plan changed").valid?
    refute PlanVersion.build(id, 0, plan, "plan changed").valid?
    refute PlanVersion.build(id, 1, plan, "").valid?
  end

  test "versions returns only the newest up to the limit", %{scope: scope, elixir: elixir} do
    {:ok, _} = Paths.current_with_version(scope)
    {:ok, _} = set_goal(scope, elixir, 5)
    {:ok, _} = Paths.current_with_version(scope)

    assert [%{number: 2}] = Paths.versions(scope, limit: 1)
  end

  test "has_path? is true once a path is stored and never for another learner", %{scope: scope} do
    {:ok, other} = Learners.create_learner()
    refute Paths.has_path?(scope)

    {:ok, _} = Paths.current_with_version(scope)
    assert Paths.has_path?(scope)
    refute Paths.has_path?(Scope.for_learner(other))
  end

  test "stage_facts reports the profile and the stored path separately", %{
    scope: scope,
    elixir: elixir
  } do
    assert Paths.stage_facts(scope) == %{profile?: false, path?: false}

    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: elixir.id, level: 2})
    assert Paths.stage_facts(scope) == %{profile?: true, path?: false}

    {:ok, _} = Paths.current_with_version(scope)
    assert Paths.stage_facts(scope) == %{profile?: true, path?: true}
  end

  test "a change to one learner's plan is not broadcast to another learner", %{
    scope: scope,
    elixir: elixir
  } do
    {:ok, other} = Learners.create_learner()
    :ok = Paths.subscribe(Scope.for_learner(other))

    test_pid = self()

    listener =
      start_supervised!(
        {Task,
         fn ->
           :ok = Paths.subscribe(scope)
           send(test_pid, :listening)

           receive do
             {:plan_changed, version} -> send(test_pid, {:owner_got, version.id})
           end
         end}
      )

    assert_receive :listening
    {:ok, _} = set_goal(scope, elixir, 5)
    {:ok, %{version: version}} = Paths.current_with_version(scope)

    ref = Process.monitor(listener)
    assert_receive {:owner_got, id}
    assert id == version.id
    assert_receive {:DOWN, ^ref, :process, ^listener, _}
    refute_receive {:plan_changed, _}
  end

  test "a snapshot round-trips through the database unchanged", %{scope: scope} do
    {:ok, %{plan: plan, version: version}} = Paths.current_with_version(scope)
    [stored] = Paths.versions(scope)
    assert stored.id == version.id
    assert stored.snapshot == PlanVersion.content(plan)
  end

  test "a snapshot with a skip credit keeps its atom keys", %{scope: scope, elixir: elixir} do
    gap = %Switchback.Planning.GapItem{
      skill_id: elixir.id,
      skill_name: "Elixir",
      held_level: 0,
      target_level: 3,
      status: :missing,
      skip_credit: %{skill_name: "Ruby", level: 2, percent: 30}
    }

    plan = %Switchback.Planning.Plan{gap_items: [gap], finish_date: ~D[2027-01-10]}
    {:ok, version} = Paths.store_version(scope, plan, "test")
    [stored] = Paths.versions(scope)
    assert stored.id == version.id
    assert stored.snapshot == plan
  end

  test "a checked credit is restored with its keys and values intact", %{
    scope: scope,
    elixir: elixir
  } do
    credit = %{
      skill_id: 9,
      skill_name: "Ruby",
      level: 2,
      percent: 45,
      source: "transfer",
      reason: "r",
      basis: "checked",
      verdict: "shown",
      check_source: "coach",
      generic_percent: 30
    }

    gap = %Switchback.Planning.GapItem{
      skill_id: elixir.id,
      skill_name: "Elixir",
      held_level: 0,
      target_level: 3,
      status: :missing,
      skip_credit: credit
    }

    plan = %Switchback.Planning.Plan{gap_items: [gap], finish_date: ~D[2027-01-10]}
    {:ok, _} = Paths.store_version(scope, plan, "test")
    [stored] = Paths.versions(scope)

    assert [%{skip_credit: %{basis: "checked", verdict: "shown", generic_percent: 30}}] =
             stored.snapshot.gap_items

    assert stored.snapshot == plan
  end

  test "a version stored before checks existed compares equal to the same generic credit", %{
    elixir: elixir
  } do
    old = %{
      skill_id: 9,
      skill_name: "Ruby",
      level: 2,
      percent: 30,
      source: "transfer",
      reason: "r"
    }

    new =
      Map.merge(old, %{basis: "generic", verdict: nil, check_source: nil, generic_percent: 30})

    plan = fn credit ->
      gap = %Switchback.Planning.GapItem{
        skill_id: elixir.id,
        skill_name: "Elixir",
        held_level: 0,
        target_level: 3,
        status: :missing,
        skip_credit: credit
      }

      %Switchback.Planning.Plan{gap_items: [gap], finish_date: ~D[2027-01-10]}
    end

    assert PlanVersion.comparable(plan.(old)) == PlanVersion.comparable(plan.(new))

    refute PlanVersion.comparable(plan.(old)) ==
             PlanVersion.comparable(plan.(%{new | basis: "checked", percent: 45}))
  end

  test "another learner's versions are never visible", %{scope: scope} do
    {:ok, _} = Paths.current_with_version(scope)
    {:ok, other} = Learners.create_learner()
    assert Paths.versions(Scope.for_learner(other)) == []
  end

  test "the history names the author of each version", %{scope: scope, elixir: elixir} do
    {:ok, _} = Paths.current_with_version(scope)
    {:ok, _} = set_goal(scope, elixir, 4)
    {:ok, %{version: coach}} = Paths.current_with_version(scope, author: :coach)
    {:ok, _} = set_goal(scope, elixir, 5)
    {:ok, %{version: editor}} = Paths.current_with_version(scope, author: :editor)
    {:ok, _} = set_goal(scope, elixir, 3)
    {:ok, %{version: you}} = Paths.current_with_version(scope)

    assert {coach.author, editor.author, you.author} == {:coach, :editor, :you}

    notes = Map.new(Paths.history(scope), &{&1.number, &1.note})
    assert notes[coach.number] =~ "By the coach."
    assert notes[editor.number] =~ "By your coding agent."
    assert notes[you.number] =~ "By you."
  end

  test "store_version takes the author and defaults to you", %{scope: scope} do
    {:ok, %{plan: plan}} = Paths.current_with_version(scope)
    {:ok, one} = Paths.store_version(scope, plan, "test")
    {:ok, two} = Paths.store_version(scope, plan, "test", author: :coach)
    assert {one.author, two.author} == {:you, :coach}
  end

  test "author is never cast by the version changeset", %{scope: scope} do
    {:ok, %{plan: plan}} = Paths.current_with_version(scope)
    changeset = PlanVersion.changeset(PlanVersion.build(1, 1, plan, "c"), %{author: "coach"})
    assert Ecto.Changeset.get_field(changeset, :author) == :you
  end
end
