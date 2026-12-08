defmodule Switchback.Planning do
  @moduledoc """
  The learning path as a pure function of the learner's data.

  `plan/5` composes gap, estimate, order and schedule. The same input always gives the same
  plan, and nothing here reads the database or the clock; `Switchback.Paths` loads the data.
  """

  alias Switchback.Planning.{Estimate, Gap, Plan, Planner, Schedule, SkipCredit}
  alias Switchback.Skills.Graph
  alias Switchback.Tiers

  @type goal :: %{skills: [struct()], target_stack: String.t() | nil}

  @doc """
  The plan for `profile` (profile skills) towards `goal`, scheduled from `today`.

  `goal` is `%{skills: [goal skills], target_stack: stack or nil}`. `prefs` is a map with
  optional `:minutes_per_day`, `:weekdays`, `:order_preferences`, `:order_waivers` (`[{dependent, prerequisite}]`), `:home_stack` and
  `:logged_minutes` (`%{skill_id => minutes}`) and `:skip_checks`
  (`%{skill_id => %{verdict:, source:}}`), applied once to the gap items' skip credit right
  after the gap analysis, so every consumer sees the same credit.

  The distance factor applies only to a language step, from the home stack to the goal's
  target stack, as in the reference page where only the Elixir step shows the far-stack hours.
  Skip credit comes from `Switchback.Planning.SkipCredit`: authored transfers first, then the
  taxonomy, then the stack tiers.
  """
  @spec plan([struct()], goal(), Graph.t(), map(), Date.t()) :: Plan.t()
  def plan(profile, %{skills: goal_skills} = goal, %Graph{} = graph, prefs, %Date{} = today) do
    gap_items =
      profile
      |> Gap.analyze(goal_skills, graph)
      |> apply_checks(Map.get(prefs, :skip_checks, %{}))

    steps =
      Planner.plan(
        gap_items,
        graph,
        Map.get(prefs, :order_preferences, []),
        Map.get(prefs, :order_waivers, [])
      )

    items = Map.new(gap_items, &{&1.skill_id, &1})
    distance = distance(Map.get(prefs, :home_stack), Map.get(goal, :target_stack))
    logged = Map.get(prefs, :logged_minutes, %{})

    estimates =
      Map.new(steps, fn step ->
        {step.skill_id, estimate(step, items[step.skill_id], graph, distance, logged)}
      end)

    schedule_opts = Keyword.new(Map.take(prefs, [:minutes_per_day, :weekdays]))

    schedule =
      Schedule.build(Enum.map(steps, &{&1, estimates[&1.skill_id].total}), today, schedule_opts)

    %Plan{
      gap_items: gap_items,
      steps: steps,
      finish_date: schedule.finish_date,
      total_hours: estimates |> Map.values() |> Enum.sum_by(& &1.total),
      total_sessions: schedule.total_sessions,
      weeks: schedule.weeks,
      schedule: schedule,
      estimates: estimates
    }
  end

  defp apply_checks(items, checks) do
    Enum.map(items, fn item ->
      case Map.fetch(checks, item.skill_id) do
        {:ok, check} ->
          %{item | skip_credit: SkipCredit.check(item.skip_credit, check, item.skill_name)}

        :error ->
          item
      end
    end)
  end

  defp distance(home, target) when is_binary(home) and is_binary(target),
    do: Tiers.distance(home, target)

  defp distance(_home, _target), do: :same

  defp estimate(step, item, graph, distance, logged) do
    skill = Map.get(graph.skills, step.skill_id)
    language? = skill != nil and skill.kind == :language

    Estimate.estimate(
      (skill && skill.base_hours) || 0,
      step.held_level,
      step.target_level,
      distance: if(language?, do: distance, else: :same),
      credit: item.skip_credit,
      logged_minutes: Map.get(logged, step.skill_id, 0)
    )
  end
end
