defmodule SwitchbackWeb.ApiJSON do
  @moduledoc "JSON for the profile, gap and path documents: only what the pages show, as explicit field lists."

  alias Switchback.Paths

  def profile(%{profile: rows}) do
    %{
      total: length(rows),
      unconfirmed: Enum.count(rows, &(not &1.confirmed)),
      skills: Enum.map(rows, &profile_skill/1)
    }
  end

  def gap(%{goal: nil}), do: %{goal: nil, counts: nil, total_hours: 0, saved_hours: 0, rows: []}

  def gap(%{goal: goal, plan: plan, route: route}) do
    by = Enum.frequencies_by(plan.gap_items, & &1.status)

    %{
      goal: goal(goal),
      counts: %{
        total: length(plan.gap_items),
        held: by[:held] || 0,
        partial: by[:partial] || 0,
        new: by[:missing] || 0
      },
      total_hours: plan.total_hours,
      saved_hours: route.saves,
      rows: Enum.map(route.rows, &gap_row/1)
    }
  end

  def path(%{goal: nil, minutes: minutes}),
    do: %{goal: nil, minutes_per_day: minutes, finish_date: nil, total_hours: 0, steps: []}

  def path(%{goal: goal, plan: plan, minutes: minutes}) do
    slots = Paths.path_steps(plan)

    %{
      goal: goal(goal),
      minutes_per_day: minutes,
      finish_date: plan.finish_date,
      total_hours: plan.total_hours,
      total_sessions: plan.total_sessions,
      weeks: plan.weeks,
      steps:
        for({slot, number} <- Enum.with_index(slots, 1), do: step(slot, number, plan.estimates))
    }
  end

  defp goal(goal), do: %{kind: goal.kind, title: goal.title}

  defp profile_skill(row) do
    %{
      skill_id: row.skill_id,
      name: row.skill.name,
      kind: row.skill.kind,
      level: row.level,
      years: row.years,
      last_used_on: row.last_used_on,
      source: row.source,
      evidence: row.evidence,
      confirmed: row.confirmed
    }
  end

  defp gap_row(row) do
    %{
      number: row.number,
      skill: skill_ref(row.skill),
      status: row.status,
      auto_added: row.auto?,
      held: row.held,
      target: row.target,
      hours: row.hours,
      saves: row.saves,
      reason: row.reason,
      needs_first: Enum.map(row.needs_first, &Map.put(skill_ref(&1), :number, &1.number)),
      helper: row.helper && Map.put(skill_ref(row.helper), :level, row.helper.level)
    }
  end

  defp skill_ref(skill), do: %{skill_id: skill.skill_id, name: skill.name, kind: skill.kind}

  defp step(slot, number, estimates) do
    step = slot.step

    %{
      number: number,
      skill_id: step.skill_id,
      name: step.skill_name,
      held: step.held_level,
      target: step.target_level,
      auto_added: step.auto_added,
      reason: step.reason,
      hours: hours(estimates[step.skill_id]),
      sessions: slot.sessions,
      start_date: slot.start_date,
      end_date: slot.end_date
    }
  end

  defp hours(%{total: total}), do: total
  defp hours(nil), do: 0
end
