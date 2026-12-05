defmodule Switchback.Planning.PlannerPropertyTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  alias Switchback.Planning.{GapItem, Planner}
  alias Switchback.Skills.{Graph, Skill}

  # An edge always points from a higher id to a lower one, so the graph is acyclic.
  defp scenario do
    gen all(
          n <- integer(2..12),
          ids = Enum.to_list(1..n),
          hard <- edges(ids),
          recommended <- edges(ids),
          preferences <- shuffle_of(ids),
          subset <- list_of(boolean(), length: n)
        ) do
      chosen = for {id, true} <- Enum.zip(ids, subset), do: id
      chosen = if chosen == [], do: [1], else: chosen
      {build_graph(ids, hard, recommended), chosen, Enum.take(preferences, div(n, 2))}
    end
  end

  defp edges(ids) do
    gen all(pairs <- list_of(tuple({member_of(ids), member_of(ids)}), max_length: 20)) do
      pairs
      |> Enum.filter(fn {a, b} -> a > b end)
      |> Enum.group_by(&elem(&1, 0), &elem(&1, 1))
      |> Map.new(fn {k, v} -> {k, Enum.uniq(v)} end)
    end
  end

  defp shuffle_of(ids),
    do: map(constant(ids), &Enum.shuffle/1) |> then(&bind(integer(), fn s -> seeded(&1, s) end))

  defp seeded(gen, seed) do
    map(gen, fn list -> Enum.sort_by(list, &:erlang.phash2({&1, seed})) end)
  end

  defp build_graph(ids, hard, recommended) do
    %Graph{
      skills: Map.new(ids, &{&1, %Skill{id: &1, name: "S#{&1}"}}),
      hard: hard,
      recommended: recommended,
      transfers: [],
      parents: %{}
    }
  end

  defp items(ids) do
    Enum.map(ids, fn id ->
      %GapItem{
        skill_id: id,
        skill_name: "S#{id}",
        held_level: 0,
        target_level: 3,
        status: :missing
      }
    end)
  end

  property "the order always respects hard prerequisites" do
    check all({graph, chosen, prefs} <- scenario()) do
      steps = Planner.plan(items(chosen), graph, prefs)
      position = Map.new(steps, &{&1.skill_id, &1.position})

      assert Enum.sort(Map.keys(position)) == Enum.sort(chosen)

      for {skill, prereqs} <- graph.hard,
          Map.has_key?(position, skill),
          pre <- prereqs,
          Map.has_key?(position, pre) do
        assert position[pre] < position[skill]
      end

      assert Enum.all?(steps, &(&1.reason != ""))
    end
  end

  property "planning twice gives the same plan" do
    check all({graph, chosen, prefs} <- scenario()) do
      assert Planner.plan(items(chosen), graph, prefs) ==
               Planner.plan(items(chosen), graph, prefs)
    end
  end

  property "the order of the input does not change the plan" do
    check all({graph, chosen, prefs} <- scenario(), seed <- integer()) do
      shuffled = Enum.sort_by(items(chosen), &:erlang.phash2({&1.skill_id, seed}))

      assert Planner.plan(shuffled, graph, prefs) == Planner.plan(items(chosen), graph, prefs)
    end
  end
end
