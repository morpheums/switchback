defmodule Switchback.Coach.Overview do
  @moduledoc "The read_overview tool's result: profile, goal, time budget, path rows and schedule."

  alias Switchback.{Clock, Learners, Paths}
  alias Switchback.Learners.Scope

  @max_path_rows 40

  @doc "The scope's learner at a glance, as a small JSON-friendly map."
  @spec build(Scope.t()) :: map()
  def build(%Scope{} = scope) do
    learner = Learners.refresh_learner(scope)
    goal = Learners.get_goal(scope)
    path = path_view(scope)

    %{
      profile: Enum.map(Learners.list_profile(scope), &profile_row/1),
      goal: goal && goal_view(scope, goal),
      budget: %{minutes_per_day: learner.minutes_per_day, weekdays: learner.weekdays},
      path: path.steps,
      schedule: path.schedule
    }
  end

  defp profile_row(row) do
    %{
      skill_id: row.skill_id,
      name: row.skill.name,
      level: row.level,
      years: row.years,
      source: row.source,
      confirmed: row.confirmed
    }
  end

  defp goal_view(scope, goal) do
    skills =
      for g <- Learners.list_goal_skills(scope),
          do: %{skill_id: g.skill_id, name: g.skill.name, target_level: g.target_level}

    %{kind: goal.kind, title: goal.title, target_stack: goal.target_stack, skills: skills}
  end

  defp path_view(scope) do
    case Paths.current(scope) do
      {:ok, plan} -> plan_view(scope, plan)
      {:error, :no_goal} -> %{steps: [], schedule: nil}
    end
  end

  defp plan_view(scope, plan) do
    progress = Paths.progress(scope, Clock.today(), plan)
    rows = Map.new(progress.rows, &{&1.id, &1})

    steps =
      for step <- Enum.take(plan.steps, @max_path_rows) do
        row = Map.get(rows, step.skill_id)

        %{
          position: step.position,
          skill_id: step.skill_id,
          name: step.skill_name,
          held_level: step.held_level,
          target_level: step.target_level,
          hours_left: row && row.slot.hours,
          sessions_done: row && row.done,
          sessions_planned: row && row.planned
        }
      end

    done = Enum.sum_by(progress.rows, & &1.done)
    planned = Enum.sum_by(progress.rows, & &1.planned)

    schedule = %{
      finish_date: iso(plan.finish_date),
      hours_left: plan.total_hours,
      open_sessions_done: done,
      open_sessions_planned: planned,
      days_with_a_session: length(progress.days),
      study_days_behind: progress.behind,
      next_session: iso(progress.next_session)
    }

    %{steps: steps, schedule: schedule}
  end

  defp iso(nil), do: nil
  defp iso(date), do: Date.to_iso8601(date)
end
