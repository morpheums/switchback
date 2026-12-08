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
  @shown_bonus 15
  @shown_cap 90
  @not_shown_floor 1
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
          reason: String.t(),
          basis: String.t(),
          verdict: String.t() | nil,
          check_source: String.t() | nil,
          generic_percent: 1..90
        }

  @type check :: %{verdict: :shown | :partly | :not_shown, source: :coach | :editor}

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

  @doc """
  Adjusts an existing `credit` for a skill check on `target_name`; nil stays nil, so a check
  never creates a credit.

  `:shown` adds #{@shown_bonus} points, capped at #{@shown_cap}. `:partly` leaves the percent
  unchanged. `:not_shown` halves it, rounding down, never below #{@not_shown_floor}. The
  adjustment always starts from `generic_percent`, so checking twice gives the same credit.
  `verdict` and `check_source` are stored as strings so a stored version restores unchanged.

      iex> credit = %{skill_id: 2, skill_name: "PostgreSQL", level: 3, percent: 30,
      ...>   source: "transfer", reason: "r", generic_percent: 30}
      iex> shown = Switchback.Planning.SkipCredit.check(credit, %{verdict: :shown, source: :coach}, "Ecto")
      iex> {shown.percent, shown.basis, shown.verdict, shown.generic_percent}
      {45, "checked", "shown", 30}
      iex> shown.reason
      "Skip about 45% of Ecto: shown in a check (30% from PostgreSQL at level 3)"
      iex> Switchback.Planning.SkipCredit.check(%{credit | percent: 85, generic_percent: 85}, %{verdict: :shown, source: :coach}, "Ecto").percent
      90
      iex> Switchback.Planning.SkipCredit.check(%{credit | percent: 5, generic_percent: 5}, %{verdict: :not_shown, source: :editor}, "Ecto").percent
      2
      iex> Switchback.Planning.SkipCredit.check(%{credit | percent: 1, generic_percent: 1}, %{verdict: :not_shown, source: :editor}, "Ecto").percent
      1
      iex> Switchback.Planning.SkipCredit.check(nil, %{verdict: :shown, source: :coach}, "Ecto")
      nil
  """
  @spec check(t() | nil, check(), String.t()) :: t() | nil
  def check(nil, _check, _target_name), do: nil

  def check(%{generic_percent: generic} = credit, %{verdict: verdict, source: source}, name) do
    percent = adjust(verdict, generic)
    label = verdict_label(verdict)

    Map.merge(credit, %{
      percent: percent,
      basis: "checked",
      verdict: Atom.to_string(verdict),
      check_source: Atom.to_string(source),
      reason:
        "Skip about #{percent}% of #{name}: #{label} in a check " <>
          "(#{generic}% from #{credit.skill_name} at level #{credit.level})"
    })
  end

  defp adjust(:shown, percent), do: min(percent + @shown_bonus, @shown_cap)
  defp adjust(:partly, percent), do: percent
  defp adjust(:not_shown, percent), do: max(div(percent, 2), @not_shown_floor)

  defp verdict_label(:shown), do: "shown"
  defp verdict_label(:partly), do: "partly shown"
  defp verdict_label(:not_shown), do: "not shown"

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
      basis: "generic",
      verdict: nil,
      check_source: nil,
      generic_percent: percent,
      reason: "Skip about #{percent}% of #{target}: you know #{name} at level #{level}#{suffix}"
    }
  end
end
