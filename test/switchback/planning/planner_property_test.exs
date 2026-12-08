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
          subset <- list_of(boolean(), length: n),
          held <- list_of(integer(0..5), length: n),
          hard_pairs = for({dependent, prereqs} <- hard, pre <- prereqs, do: {dependent, pre}),
          waive_hard <- list_of(boolean(), length: length(hard_pairs)),
          other_waivers <- list_of(tuple({member_of(ids), member_of(ids)}), max_length: 6)
        ) do
      chosen = for {id, true} <- Enum.zip(ids, subset), do: id
      chosen = if chosen == [], do: [1], else: chosen
      levels = ids |> Enum.zip(held) |> Map.new()
      waivers = for({pair, true} <- Enum.zip(hard_pairs, waive_hard), do: pair) ++ other_waivers

      {build_graph(ids, hard, recommended), items(chosen, levels),
       Enum.take(preferences, div(n, 2)), waivers}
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

  defp shuffle_of(ids) do
    map(list_of(integer(), length: length(ids)), fn keys ->
      ids |> Enum.zip(keys) |> Enum.sort_by(&elem(&1, 1)) |> Enum.map(&elem(&1, 0))
    end)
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

  defp items(ids, levels) do
    Enum.map(ids, fn id ->
      %GapItem{
        skill_id: id,
        skill_name: "S#{id}",
        held_level: levels[id],
        target_level: 3,
        status: GapItem.status(levels[id], 3)
      }
    end)
  end

  property "the order always respects hard prerequisites" do
    check all({graph, items, prefs, waivers} <- scenario()) do
      steps = Planner.plan(items, graph, prefs, waivers)
      position = Map.new(steps, &{&1.skill_id, &1.position})

      assert Enum.sort(Map.keys(position)) == Enum.sort(Enum.map(items, & &1.skill_id))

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
    check all({graph, items, prefs, waivers} <- scenario()) do
      assert Planner.plan(items, graph, prefs, waivers) ==
               Planner.plan(items, graph, prefs, waivers)
    end
  end

  property "the order of the input does not change the plan" do
    check all({graph, items, prefs, waivers} <- scenario(), seed <- integer()) do
      shuffled = Enum.sort_by(items, &:erlang.phash2({&1.skill_id, seed}))

      assert Planner.plan(shuffled, graph, prefs, waivers) ==
               Planner.plan(items, graph, prefs, waivers)
    end
  end
end
