defmodule Switchback.Planning.Gap do
  @moduledoc """
  Holds the learner's skills against the goal and adds missing hard prerequisites.

  Pure: loaded structs in, `%GapItem{}` list out, no Repo and no HTTP. Items still to learn carry
  their `Switchback.Planning.SkipCredit`.
  """

  alias Switchback.Planning.{GapItem, SkipCredit}
  alias Switchback.Skills.Graph

  @prerequisite_target 2

  @doc """
  Gap items for the goal skills that are not removed, then the automatic prerequisites.

  Each group is sorted by skill id. A prerequisite the learner already holds, or removed from
  the goal, is never added. Goal skills are never relabelled as automatic.

      iex> alias Switchback.Skills.{Graph, Skill}
      iex> alias Switchback.Learners.GoalSkill
      iex> graph = %Graph{
      ...>   skills: %{1 => %Skill{id: 1, name: "Phoenix"}, 2 => %Skill{id: 2, name: "Elixir"}},
      ...>   hard: %{1 => [2]}, recommended: %{}, transfers: [], parents: %{}
      ...> }
      iex> items = Switchback.Planning.Gap.analyze([], [%GoalSkill{skill_id: 1, target_level: 3}], graph)
      iex> Enum.map(items, &{&1.skill_name, &1.status, &1.auto_added})
      [{"Phoenix", :missing, false}, {"Elixir", :missing, true}]
  """
  @spec analyze([struct()], [struct()], Graph.t()) :: [GapItem.t()]
  def analyze(profile_skills, goal_skills, %Graph{} = graph) do
    held = Map.new(profile_skills, &{&1.skill_id, &1.level})
    removed = for %{removed: true, skill_id: id} <- goal_skills, into: MapSet.new(), do: id

    wanted =
      goal_skills
      |> Enum.reject(& &1.removed)
      |> Enum.group_by(& &1.skill_id)
      |> Map.new(fn {id, rows} -> {id, Enum.max_by(rows, & &1.target_level)} end)

    blocked = MapSet.union(removed, MapSet.new(Map.keys(wanted)))

    own =
      wanted
      |> Enum.sort_by(&elem(&1, 0))
      |> Enum.map(fn {id, row} -> item(id, held, row.target_level, false, nil, graph) end)

    auto =
      wanted
      |> Map.keys()
      |> Enum.sort()
      |> Enum.reduce(%{}, &collect_prerequisites(&1, &2, held, blocked, graph))
      |> Enum.sort_by(&elem(&1, 0))
      |> Enum.map(fn {id, from} ->
        item(id, held, @prerequisite_target, true, reason(from, graph), graph)
      end)

    own ++ auto
  end

  @doc "How many of `items` the learner holds, is part-way on, or has yet to learn."
  @spec counts([%{status: atom()}]) :: %{
          total: non_neg_integer(),
          held: non_neg_integer(),
          partial: non_neg_integer(),
          new: non_neg_integer()
        }
  def counts(items) do
    by = Enum.frequencies_by(items, & &1.status)

    %{
      total: length(items),
      held: by[:held] || 0,
      partial: by[:partial] || 0,
      new: by[:missing] || 0
    }
  end

  defp collect_prerequisites(id, found, held, blocked, graph) do
    graph.hard
    |> Map.get(id, [])
    |> Enum.sort()
    |> Enum.reduce(found, fn pre, acc ->
      cond do
        Map.has_key?(acc, pre) or MapSet.member?(blocked, pre) -> acc
        Map.get(held, pre, 0) > 0 -> acc
        true -> collect_prerequisites(pre, Map.put(acc, pre, id), held, blocked, graph)
      end
    end)
  end

  defp item(id, held, target, auto?, reason, graph) do
    level = Map.get(held, id, 0)
    credit = if level < target, do: SkipCredit.best(id, held, graph)

    %GapItem{
      skill_id: id,
      skill_name: name(graph, id),
      held_level: level,
      target_level: target,
      status: GapItem.status(level, target),
      auto_added: auto?,
      reason: reason,
      skip_credit: credit
    }
  end

  defp reason(from, graph), do: "Hard prerequisite of #{name(graph, from)}"

  defp name(graph, id) do
    case Map.fetch(graph.skills, id) do
      {:ok, skill} -> skill.name
      :error -> nil
    end
  end
end
