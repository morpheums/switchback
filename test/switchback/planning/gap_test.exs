defmodule Switchback.Planning.GapTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  alias Switchback.Learners.{GoalSkill, ProfileSkill}
  alias Switchback.Planning.{Gap, GapItem}
  alias Switchback.Skills.{Graph, Skill}

  doctest Switchback.Planning.Gap
  doctest Switchback.Planning.GapItem

  defp graph(ids, hard) do
    %Graph{
      skills: Map.new(ids, &{&1, %Skill{id: &1, name: "S#{&1}"}}),
      hard: hard,
      recommended: %{},
      transfers: [],
      parents: %{}
    }
  end

  defp held(id, level), do: %ProfileSkill{skill_id: id, level: level}

  defp goal(id, target, opts \\ []),
    do: struct!(%GoalSkill{skill_id: id, target_level: target}, opts)

  defp by_skill(items), do: Map.new(items, &{&1.skill_id, &1})

  test "classifies missing, partial and held" do
    g = graph([1, 2, 3], %{})
    items = Gap.analyze([held(2, 2), held(3, 4)], [goal(1, 3), goal(2, 4), goal(3, 4)], g)
    map = by_skill(items)

    assert %GapItem{status: :missing, held_level: 0, target_level: 3} = map[1]
    assert %GapItem{status: :partial, held_level: 2, target_level: 4} = map[2]
    assert %GapItem{status: :held, held_level: 4, target_level: 4} = map[3]
  end

  test "adds missing hard prerequisites transitively, labelled auto_added" do
    g = graph([1, 2, 3], %{1 => [2], 2 => [3]})
    map = [] |> Gap.analyze([goal(1, 3)], g) |> by_skill()

    assert Map.keys(map) == [1, 2, 3]
    assert %GapItem{auto_added: true, status: :missing, skill_name: "S2"} = map[2]
    assert map[3].auto_added
    assert map[2].reason =~ "S1"
    refute map[1].auto_added
  end

  test "a held prerequisite is not added" do
    g = graph([1, 2], %{1 => [2]})
    assert [%GapItem{skill_id: 1}] = Gap.analyze([held(2, 1)], [goal(1, 3)], g)
  end

  test "a removed goal skill is neither listed nor re-added as a prerequisite" do
    g = graph([1, 2, 3], %{1 => [2], 2 => [3]})
    items = Gap.analyze([], [goal(1, 3), goal(2, 3, removed: true)], g)

    assert Enum.map(items, & &1.skill_id) == [1]
  end

  test "a goal skill that is also a prerequisite keeps its own target and label" do
    g = graph([1, 2], %{1 => [2]})
    map = [] |> Gap.analyze([goal(1, 3), goal(2, 5)], g) |> by_skill()

    assert %GapItem{target_level: 5, auto_added: false} = map[2]
  end

  test "cycles in the graph terminate" do
    g = graph([1, 2], %{1 => [2], 2 => [1]})
    assert [1, 2] = [] |> Gap.analyze([goal(1, 2)], g) |> Enum.map(& &1.skill_id)
  end

  defp scenario do
    gen all(
          n <- integer(2..12),
          edges <- list_of(tuple({integer(1..n), integer(1..n)}), max_length: 25),
          held_ids <- list_of(tuple({integer(1..n), integer(1..5)}), max_length: n),
          goals <- list_of(tuple({integer(1..n), integer(1..5), boolean()}), max_length: n)
        ) do
      hard =
        for {a, b} <- edges, a > b, reduce: %{} do
          acc -> Map.update(acc, a, [b], &[b | &1])
        end

      held_skills = held_ids |> Map.new() |> Enum.map(fn {id, l} -> held(id, l) end)
      goal_skills = Enum.map(goals, fn {id, t, rm} -> goal(id, t, removed: rm) end)
      {graph(Enum.to_list(1..n), hard), held_skills, goal_skills}
    end
  end

  property "never lists a removed skill unless another live row needs it" do
    check all({g, profile, goals} <- scenario()) do
      live = for %{removed: false, skill_id: id} <- goals, into: MapSet.new(), do: id
      removed = for %{removed: true, skill_id: id} <- goals, into: MapSet.new(), do: id

      ids = g |> then(&Gap.analyze(profile, goals, &1)) |> MapSet.new(& &1.skill_id)

      assert MapSet.intersection(ids, MapSet.difference(removed, live)) == MapSet.new()
    end
  end

  property "every hard prerequisite of a needed skill is present, held or removed" do
    check all({g, profile, goals} <- scenario()) do
      items = Gap.analyze(profile, goals, g)
      present = MapSet.new(items, & &1.skill_id)
      owned = MapSet.new(profile, & &1.skill_id)
      removed = for %{removed: true, skill_id: id} <- goals, into: MapSet.new(), do: id

      for item <- items, pre <- Map.get(g.hard, item.skill_id, []) do
        assert pre in present or pre in owned or pre in removed
      end
    end
  end

  property "analysis ignores input order: goal skills first, then prerequisites, each by id" do
    check all({g, profile, goals} <- scenario()) do
      items = Gap.analyze(profile, goals, g)
      assert items == Gap.analyze(Enum.reverse(profile), Enum.reverse(goals), g)

      {own, auto} = Enum.split_while(items, &(not &1.auto_added))
      assert Enum.all?(auto, & &1.auto_added)
      assert Enum.map(own, & &1.skill_id) == Enum.sort(Enum.map(own, & &1.skill_id))
      assert Enum.map(auto, & &1.skill_id) == Enum.sort(Enum.map(auto, & &1.skill_id))
    end
  end

  describe "counts/1" do
    test "tallies the items by what the learner holds, and the total" do
      items = [
        %{status: :held},
        %{status: :partial},
        %{status: :missing},
        %{status: :missing}
      ]

      assert Gap.counts(items) == %{total: 4, held: 1, partial: 1, new: 2}
      assert Gap.counts([]) == %{total: 0, held: 0, partial: 0, new: 0}
    end
  end
end
