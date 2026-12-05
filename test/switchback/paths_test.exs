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
end
