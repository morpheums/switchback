defmodule SwitchbackWeb.Stages do
  @moduledoc "The stage marks the app shell shows: which stages are ticked and which tab carries the ribbon."

  @type facts :: %{profile?: boolean(), goal?: boolean(), path?: boolean()}
  @type marks :: %{done: [atom()], ribbon: atom()}

  @doc """
  The done ticks and the ribbon tab for the `active` page, from the learner's facts (DESIGN 3.2).

  Once a path exists, Gap analysis and Learning path are done and the ribbon is on Progress
  check. Before one it is on the next stage to open: Goal without a goal, Learning path from
  Gap analysis, else Gap analysis.
  """
  @spec marks(facts(), atom() | nil) :: marks()
  def marks(facts, active \\ nil) do
    done =
      for {stage, done?} <- [
            profile: facts.profile?,
            goal: facts.goal?,
            gap: facts.path?,
            path: facts.path?
          ],
          done?,
          do: stage

    ribbon =
      cond do
        facts.path? -> :progress
        not facts.goal? -> :goal
        active == :gap -> :path
        true -> :gap
      end

    %{done: done, ribbon: ribbon}
  end
end
