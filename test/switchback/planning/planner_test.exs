defmodule Switchback.Planning.PlannerTest do
  use ExUnit.Case, async: true

  alias Switchback.Planning.{GapItem, Planner, Step}
  alias Switchback.Skills.{Graph, Skill}

  doctest Switchback.Planning.Planner

  @names %{1 => "SQL", 2 => "Ecto", 3 => "Phoenix", 4 => "OTP", 5 => "Elixir"}

  defp graph(hard, recommended \\ %{}) do
    %Graph{
      skills: Map.new(@names, fn {id, name} -> {id, %Skill{id: id, name: name}} end),
      hard: hard,
      recommended: recommended,
      transfers: [],
      parents: %{}
    }
  end

  defp item(id, opts \\ []) do
    held = Keyword.get(opts, :held, 0)

    %GapItem{
      skill_id: id,
      skill_name: @names[id],
      held_level: held,
      target_level: 3,
      status: GapItem.status(held, 3),
      auto_added: Keyword.get(opts, :auto, false),
      reason: Keyword.get(opts, :reason)
    }
  end

  defp ids(steps), do: Enum.map(steps, & &1.skill_id)

  # Phoenix needs Ecto and OTP; Ecto needs SQL and Elixir; OTP needs Elixir.
  defp chain_graph, do: graph(%{3 => [2, 4], 2 => [1, 5], 4 => [5]})

  describe "plan/3" do
    test "orders prerequisites before dependents, ties by skill id" do
      steps = Planner.plan(Enum.map(1..5, &item/1), chain_graph(), [])

      assert ids(steps) == [1, 5, 2, 4, 3]
      assert Enum.map(steps, & &1.position) == [1, 2, 3, 4, 5]
      assert %Step{skill_name: "SQL"} = hd(steps)
    end

    test "recommended order comes before preferences" do
      g = graph(%{}, %{3 => [5]})
      steps = Planner.plan([item(3), item(5)], g, [3, 5])

      assert ids(steps) == [5, 3]
    end

    test "preferences order otherwise free skills" do
      steps = Planner.plan([item(1), item(4), item(5)], graph(%{}), [5, 4])

      assert ids(steps) == [5, 4, 1]
    end

    test "preferences cannot break a hard prerequisite" do
      assert [5, 4] == [item(4), item(5)] |> Planner.plan(chain_graph(), [4, 5]) |> ids()
    end

    test "every step has a reason that names what it follows" do
      steps = Planner.plan(Enum.map(1..5, &item/1), chain_graph(), [])
      reasons = Map.new(steps, &{&1.skill_id, &1.reason})

      assert reasons[3] == "After Ecto, OTP, which it needs"
      assert reasons[4] == "After Elixir, which it needs"
      assert reasons[1] == "Nothing else in your path has to come before it"
      assert Enum.all?(steps, &(&1.reason != ""))
    end

    test "recommended and preference reasons" do
      g = graph(%{}, %{3 => [5]})
      [first, second] = Planner.plan([item(3), item(5)], g, [5])

      assert second.reason == "After Elixir, which is recommended first"
      assert first.reason == "You asked for it early"
    end

    test "auto-added prerequisites keep why they were added" do
      [step] =
        Planner.plan([item(1, auto: true, reason: "Hard prerequisite of Ecto")], graph(%{}), [])

      assert step.auto_added
      assert step.reason =~ "Hard prerequisite of Ecto."
    end

    test "prerequisites outside the path are ignored" do
      assert [3] == [item(3)] |> Planner.plan(chain_graph(), []) |> ids()
    end

    test "a hard cycle gives a defined result and says so" do
      g = graph(%{1 => [2], 2 => [1], 3 => [1]})
      steps = Planner.plan([item(1), item(2), item(3)], g, [])

      assert ids(steps) == [1, 2, 3]
      assert Enum.at(steps, 0).reason =~ "loop"
    end

    test "a recommended cycle still orders everything" do
      g = graph(%{}, %{1 => [2], 2 => [1]})
      assert [1, 2] == [item(2), item(1)] |> Planner.plan(g, []) |> ids()
    end

    test "duplicate items collapse and empty input is empty" do
      assert [] == Planner.plan([], graph(%{}), [])
      assert [1] == [item(1), item(1)] |> Planner.plan(graph(%{}), []) |> ids()
    end
  end

  describe "classify_move/5" do
    setup do
      steps = Planner.plan(Enum.map(1..5, &item/1), chain_graph(), [])
      {:ok, steps: steps}
    end

    test "a move that keeps every prerequisite is allowed", %{steps: steps} do
      assert :allowed = Planner.classify_move(steps, 4, 3, chain_graph())
      assert :allowed = Planner.classify_move(steps, 1, 1, chain_graph())
    end

    test "moving a skill before a hard prerequisite is refused with the chain", %{steps: steps} do
      assert {:refused, chain, routes} = Planner.classify_move(steps, 3, 1, chain_graph())

      assert [%{skill_id: 3, name: "Phoenix"}, %{skill_id: 2, name: "Ecto"} | _] = chain
      assert List.last(chain).skill_id in [1, 5]

      assert [
               %{action: :mark_known, skill_id: prerequisite},
               %{action: :drop_skill, skill_id: 3, skill_name: "Phoenix"}
             ] = routes

      assert prerequisite == List.last(chain).skill_id
    end

    test "moving a prerequisite after its dependent is refused", %{steps: steps} do
      assert {:refused, chain, _routes} = Planner.classify_move(steps, 5, 5, chain_graph())

      assert hd(chain).skill_id in [2, 4]
      assert List.last(chain).skill_id == 5
    end

    test "a transitive prerequisite counts", %{steps: steps} do
      assert {:refused, chain, _} = Planner.classify_move(steps, 3, 2, chain_graph())
      assert List.last(chain).skill_id in [1, 2, 4, 5]
    end

    test "insisting does not override a hard prerequisite", %{steps: steps} do
      assert {:refused, _, _} = Planner.classify_move(steps, 3, 1, chain_graph(), insist: true)
    end

    test "against a recommended order: one pushback with reason and alternative" do
      g = graph(%{}, %{3 => [5]})
      steps = Planner.plan([item(3), item(5)], g, [])

      assert {:pushback, reason, alt} = Planner.classify_move(steps, 3, 1, g)
      assert reason =~ "Phoenix"
      assert reason =~ "Elixir"
      assert %{skill_id: 3, position: 2, text: text} = alt
      assert text =~ "position 2"
    end

    test "a recommended dependent moved ahead of what it follows is pushed back too" do
      g = graph(%{}, %{3 => [5]})
      steps = Planner.plan([item(3), item(5)], g, [])

      assert {:pushback, _reason, %{skill_id: 5, position: 1}} =
               Planner.classify_move(steps, 5, 2, g)
    end

    test "insisting is complied with for a recommended order" do
      g = graph(%{}, %{3 => [5]})
      steps = Planner.plan([item(3), item(5)], g, [])

      assert :allowed = Planner.classify_move(steps, 3, 1, g, insist: true)
    end

    test "unknown skill is an error and out-of-range positions are clamped", %{steps: steps} do
      assert {:error, :not_in_path} = Planner.classify_move(steps, 99, 1, chain_graph())
      assert :allowed = Planner.classify_move(steps, 1, 0, chain_graph())
      assert {:refused, _, _} = Planner.classify_move(steps, 5, 99, chain_graph())
    end

    test "a prerequisite already at its target never refuses or pushes back a move" do
      g = graph(%{3 => [1, 4]}, %{3 => [5]})
      steps = Planner.plan([item(1, held: 3), item(3), item(4), item(5, held: 3)], g, [])
      assert ids(steps) == [1, 4, 5, 3]

      assert :allowed = Planner.classify_move(steps, 3, 3, g)
      assert :allowed = Planner.classify_move(steps, 1, 4, g)
      assert :allowed = Planner.classify_move(steps, 5, 4, g)

      assert {:refused, [%{skill_id: 3}, %{skill_id: 4}],
              [%{action: :mark_known, skill_id: 4} | _]} =
               Planner.classify_move(steps, 3, 1, g)
    end

    test "a step the learner moves past a finished prerequisite lands where they put it" do
      items = [item(1), item(2, held: 3), item(3)]

      for g <- [graph(%{3 => [2]}), graph(%{}, %{3 => [2]})] do
        steps = Planner.plan(items, g, [])
        assert ids(steps) == [1, 2, 3]
        assert :allowed = Planner.classify_move(steps, 3, 1, g)

        preferences = steps |> Planner.move(3, 1) |> ids()

        assert [3, 1] ==
                 for(s <- Planner.plan(items, g, preferences), Step.open?(s), do: s.skill_id)
      end
    end

    test "a hard chain through a finished step still counts, and its route is the open end" do
      g = graph(%{3 => [2], 2 => [4]})
      steps = Planner.plan([item(2, held: 3), item(3), item(4)], g, [])
      assert ids(steps) == [4, 2, 3]

      assert {:refused, chain, [%{action: :mark_known, skill_id: 4} | _]} =
               Planner.classify_move(steps, 3, 1, g)

      assert Enum.map(chain, & &1.skill_id) == [3, 2, 4]
    end

    test "a hard cycle in the data does not loop", %{steps: steps} do
      g = graph(%{1 => [2], 2 => [1]})
      assert {:refused, chain, _} = Planner.classify_move(steps, 1, 5, g)
      assert Enum.map(chain, & &1.skill_id) == [2, 1]
    end
  end

  describe "order waivers" do
    test "a waiver drops exactly its recommended edge and the learner's order then wins" do
      g = graph(%{}, %{3 => [5, 4]})
      items = Enum.map([3, 4, 5], &item/1)

      assert ids(Planner.plan(items, g, [3, 4, 5])) == [4, 5, 3]
      assert ids(Planner.plan(items, g, [3, 4, 5], [{3, 5}])) == [4, 3, 5]
    end

    test "a waiver never overrides a hard prerequisite" do
      g = graph(%{3 => [5]}, %{3 => [5]})
      assert ids(Planner.plan([item(3), item(5)], g, [3, 5], [{3, 5}])) == [5, 3]
    end

    test "live_waivers keeps only waivers whose edge is still recommended and in the path" do
      g = graph(%{}, %{3 => [5], 2 => [1]})
      waivers = [{3, 5}, {2, 1}, {4, 5}]

      assert Planner.live_waivers(waivers, [1, 2, 3, 5], g) == [{3, 5}, {2, 1}]
      assert Planner.live_waivers(waivers, [2, 3, 5], g) == [{3, 5}]
    end

    test "broken_edges lists the recommended edges an order puts the wrong way round" do
      g = graph(%{}, %{3 => [5], 4 => [3]})
      assert Planner.broken_edges([3, 5, 4], g) == [{3, 5}]
    end
  end

  describe "move/3" do
    test "moves a step and renumbers" do
      steps = Planner.plan(Enum.map(1..5, &item/1), chain_graph(), [])
      moved = Planner.move(steps, 4, 3)

      assert ids(moved) == [1, 5, 4, 2, 3]
      assert Enum.map(moved, & &1.position) == [1, 2, 3, 4, 5]
      assert Enum.find(moved, &(&1.skill_id == 4)).reason == "You moved it here"
    end
  end
end
