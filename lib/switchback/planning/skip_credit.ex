defmodule Switchback.Planning.SkipCredit do
  @moduledoc """
  The share of a skill a learner can skip because they know a related one.

  Sources, strongest first: authored transfer pairs, then the taxonomy (parent, child, sibling),
  then the stack tiers for one language to another. The first source with any known skill
  decides; inside it the highest percent times level (capped at 3) wins, lowest skill id on a
  tie. Pure: no Repo and no HTTP.
  """

  alias Switchback.Skills.Graph
  alias Switchback.Tiers

  @level_cap 3
  @taxonomy %{parent: 25, child: 20, sibling: 15}
  @tiers %{close: 15, medium: 10, far: 5}
  @labels %{
    parent: " (it builds on it)",
    child: " (it is part of it)",
    sibling: " (a close relative)",
    close: " (a close stack)",
    medium: " (a nearby stack)",
    far: " (a distant stack)"
  }

  @type t :: %{
          skill_id: pos_integer(),
          skill_name: String.t(),
          level: 1..5,
          percent: 1..90,
          source: String.t(),
          reason: String.t()
        }

  @doc """
  The best credit for `skill_id` given `held` (`%{skill_id => level}`), or nil.

      iex> alias Switchback.Skills.{Graph, Skill, Transfer}
      iex> skills = %{1 => %Skill{id: 1, name: "MySQL"}, 2 => %Skill{id: 2, name: "PostgreSQL"}}
      iex> graph = %Graph{skills: skills, hard: %{}, recommended: %{}, parents: %{},
      ...>   transfers: [%Transfer{from_id: 2, to_id: 1, percent: 40}]}
      iex> Switchback.Planning.SkipCredit.best(1, %{2 => 4}, graph).reason
      "Skip about 40% of MySQL: you know PostgreSQL at level 4"
  """
  @spec best(pos_integer(), %{pos_integer() => non_neg_integer()}, Graph.t()) :: t() | nil
  def best(skill_id, held, %Graph{} = graph) do
    target = Map.get(graph.skills, skill_id)

    [&transfers/4, &taxonomy/4, &tiers/4]
    |> Enum.find_value(fn source ->
      case source.(skill_id, target, held, graph) do
        [] -> nil
        candidates -> Enum.min_by(candidates, &rank(&1, held))
      end
    end)
    |> case do
      nil -> nil
      candidate -> credit(candidate, skill_id, held, graph)
    end
  end

  defp transfers(id, _target, held, graph) do
    for %{to_id: ^id, from_id: from, percent: percent} <- graph.transfers,
        known?(held, graph, from) do
      {from, percent, "transfer", nil}
    end
  end

  defp taxonomy(id, _target, held, graph) do
    for {from, _level} <- held,
        from != id,
        known?(held, graph, from),
        relation = relation(graph.parents, id, from) do
      {from, @taxonomy[relation], "taxonomy", relation}
    end
  end

  defp tiers(_id, %{kind: :language, name: name}, held, graph) when is_binary(name) do
    for {from, _level} <- held,
        known?(held, graph, from),
        %{kind: :language, name: from_name} <- [graph.skills[from]],
        tier = Tiers.distance(from_name, name),
        tier in [:close, :medium, :far] do
      {from, @tiers[tier], "tier", tier}
    end
  end

  defp tiers(_id, _target, _held, _graph), do: []

  defp relation(parents, id, from) do
    cond do
      parents[id] == from -> :parent
      parents[from] == id -> :child
      parents[from] != nil and parents[from] == parents[id] -> :sibling
      true -> nil
    end
  end

  defp known?(held, graph, from) do
    Map.get(held, from, 0) > 0 and match?(%{name: name} when is_binary(name), graph.skills[from])
  end

  defp rank({from, percent, _source, _label}, held),
    do: {-percent * min(Map.fetch!(held, from), @level_cap), from}

  defp credit({from, percent, source, label}, id, held, graph) do
    level = Map.fetch!(held, from)
    name = graph.skills[from].name
    target = (graph.skills[id] && graph.skills[id].name) || "this skill"
    suffix = if label, do: @labels[label], else: ""

    %{
      skill_id: from,
      skill_name: name,
      level: level,
      percent: percent,
      source: source,
      reason: "Skip about #{percent}% of #{target}: you know #{name} at level #{level}#{suffix}"
    }
  end
end
