defmodule Switchback.Coach.Walkthrough do
  @moduledoc """
  The levels check (D18): the fixed first message that sends the coach through the learner's
  estimated skills, and the signal that carries the Skill profile button to the coach on the
  same transport (one browser tab). The system prompt stays fixed; the instructions live here.
  """

  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Skills

  @shown "Check my levels with the coach"
  @max_skills 15
  @max_evidence 200

  @doc "What the learner sees as their message."
  @spec shown() :: String.t()
  def shown, do: @shown

  @doc "The message sent to the coach, or `:none` when no estimate remains."
  @spec starter(Scope.t()) :: {:ok, String.t()} | :none
  def starter(%Scope{} = scope) do
    names = Skills.level_names()

    case scope
         |> Learners.list_profile()
         |> Enum.reject(& &1.confirmed)
         |> Enum.take(@max_skills) do
      [] -> :none
      rows -> {:ok, text(Enum.map(rows, &line(&1, names)))}
    end
  end

  defp text(lines) do
    """
    #{@shown}. These skills are estimates until I confirm them:
    #{Enum.join(lines, "\n")}

    Go through them one at a time. For each: state the estimate and the rubric line it would \
    meet, and ask how many years I have used it and what I built where I have not said. Call \
    update_profile with basis answer only after I confirm the level or give a different one in \
    my reply. If I do not confirm a skill, change nothing for it. Keep each question short.\
    """
  end

  defp line(row, names) do
    evidence = row.evidence |> to_string() |> String.slice(0, @max_evidence)
    name = Enum.at(names, row.level - 1)
    base = "- #{row.skill.name} (skill_id #{row.skill_id}): estimate level #{row.level}, #{name}"
    if evidence == "", do: base, else: base <> ". Evidence: " <> evidence
  end

  @doc "Asks the coach on `transport` to start the check."
  @spec request(pid()) :: :ok | {:error, term()}
  def request(transport),
    do: Phoenix.PubSub.broadcast(Switchback.PubSub, topic(transport), :check_levels)

  @doc "Tells the pages on `transport` that a coach run ended, so they can reload what it may have changed."
  @spec run_ended(pid()) :: :ok | {:error, term()}
  def run_ended(transport),
    do: Phoenix.PubSub.broadcast(Switchback.PubSub, topic(transport), :coach_run_ended)

  @doc "Subscribes the calling process to level-check requests and run endings on this transport."
  @spec subscribe(pid()) :: :ok | {:error, term()}
  def subscribe(transport), do: Phoenix.PubSub.subscribe(Switchback.PubSub, topic(transport))

  defp topic(transport), do: "coach_walkthrough:" <> inspect(transport)
end
