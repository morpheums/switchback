defmodule Switchback.Coach.SessionBrief do
  @moduledoc "Today's session for a coding agent, as plain text built from the learner's data. No model call."

  alias Switchback.{Clock, Learners, Paths, Skills}
  alias Switchback.Learners.Scope

  @max_skills 6
  @max_skips 8

  @rules """
  Rules for this session:
  1. Coach, do not solve: the learner writes the code.
  2. Set one small exercise with tests in a scratch folder under `/tmp/switchback/`, not in their project or home folder. Write the tests with today's skill's own test tooling (for example ExUnit for Elixir, a psql script for SQL); use the learner's home stack only when the skill has none.
  3. Open the exercise and its test file in the editor window they are in, never a new one (VS Code: `code -r <file>`), then give them the folder's path and the test command.
  4. Give hints before answers.
  5. Run the tests with them.
  6. Then call record_progress with a one-line note.
  7. Send short notes only, never source code.\
  """

  @doc "The brief for the scope's learner."
  @spec build(Scope.t()) :: String.t()
  def build(%Scope{} = scope) do
    learner = Learners.refresh_learner(scope)
    names = Skills.level_names()

    [who(scope, learner, names), today(scope, learner, names), @rules]
    |> Enum.join("\n\n")
  end

  defp who(scope, learner, names) do
    skills =
      scope
      |> Learners.list_profile()
      |> Enum.sort_by(&{-&1.level, &1.skill.name})
      |> Enum.take(@max_skills)
      |> Enum.map_join(", ", &"#{&1.skill.name} (#{level_name(names, &1.level)})")

    stack = if learner.home_stack in [nil, ""], do: "no home stack set", else: learner.home_stack
    known = if skills == "", do: "no skills on their profile yet", else: skills
    "The learner: #{stack}. Strongest skills: #{known}."
  end

  defp today(scope, learner, names) do
    case Paths.current(scope) do
      {:error, :no_goal} ->
        "Today: the learner has no goal yet, so there is no session. Ask them to set a goal in Switchback first."

      {:ok, plan} ->
        case Paths.today(scope, Clock.today(), plan) do
          %{session: nil} ->
            "Today: no open step is left on the path, so there is no session."

          %{session: session} = state ->
            [session_text(session, state, learner, names), skips(plan)]
            |> Enum.reject(&is_nil/1)
            |> Enum.join("\n\n")
        end
    end
  end

  defp session_text(session, state, learner, names) do
    step = session.step
    skill = step.skill_name

    base =
      "Today's skill: #{skill} (skill_id #{step.skill_id}). Session #{session.number} of #{session.planned}, " <>
        "#{learner.minutes_per_day} minutes, aiming for level #{session.level_after}, #{level_name(names, session.level_after)}."

    if state.day_off?,
      do: base <> " Today is not a study day, so only coach if the learner asks.",
      else: base
  end

  defp skips(plan) do
    lines =
      for slot <- Paths.path_steps(plan),
          credit = plan.estimates[slot.step.skill_id] && plan.estimates[slot.step.skill_id].credit,
          credit != nil do
        "- #{Map.get(credit, :reason, "Skip about #{credit.percent}% of #{slot.step.skill_name}")} (#{basis(credit)})"
      end

    case Enum.take(lines, @max_skips) do
      [] -> nil
      shown -> "The learner may skip part of:\n" <> Enum.join(shown, "\n")
    end
  end

  defp basis(credit) do
    if Map.get(credit, :basis) == "checked", do: "checked", else: "generic estimate"
  end

  defp level_name(names, level), do: Enum.at(names, level - 1, "level #{level}")
end
