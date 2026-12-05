defmodule Switchback.Planning.LayoutTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  alias Switchback.Learners.{GoalSkill, ProfileSkill}
  alias Switchback.Planning
  alias Switchback.Planning.Layout
  alias Switchback.Skills.{Graph, Skill, Transfer}

  doctest Switchback.Planning.Layout

  @today ~D[2026-12-07]
  @names ~w(Elixir Phoenix OTP TypeScript Docker Git SQL Ecto Testing React Node Linux)

  defp graph do
    skills =
      @names
      |> Enum.with_index(1)
      |> Map.new(fn {name, id} ->
        kind = if id in [1, 4, 7], do: :language, else: :tool
        {id, %Skill{id: id, name: name, kind: kind, base_hours: 20.0}}
      end)

    %Graph{
      skills: skills,
      hard: %{2 => [1], 3 => [1], 8 => [1, 7]},
      recommended: %{5 => [3]},
      transfers: [
        %Transfer{from_id: 4, to_id: 1, percent: 20},
        %Transfer{from_id: 10, to_id: 2, percent: 15}
      ],
      parents: %{8 => 7, 2 => 1}
    }
  end

  defp holds(id, level), do: %ProfileSkill{skill_id: id, level: level}
  defp wants(id, level), do: %GoalSkill{skill_id: id, target_level: level}

  defp plan_for(profile, targets) do
    goal = %{skills: Enum.map(targets, fn {id, l} -> wants(id, l) end), target_stack: nil}
    Planning.plan(profile, goal, graph(), %{}, @today)
  end

  defp fixture do
    profile = [holds(4, 4), holds(10, 3), holds(5, 2), holds(6, 3), holds(11, 3), holds(12, 2)]
    {profile, plan_for(profile, [{1, 3}, {2, 3}, {3, 3}, {8, 2}, {7, 2}])}
  end

  defp overlap?(a, b) do
    a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
  end

  defp stops(layout), do: layout |> Map.fetch!(:nodes) |> Enum.filter(&(&1.kind == :stop))

  test "the 12-skill fixture has no overlapping node rectangles" do
    {profile, plan} = fixture()
    layout = Layout.build(plan, graph(), profile)

    pairs = for a <- layout.nodes, b <- layout.nodes, a.id < b.id, do: {a, b}
    assert pairs != []
    refute Enum.any?(pairs, fn {a, b} -> overlap?(a, b) end)
  end

  test "goal stops share one x and follow route order" do
    {profile, plan} = fixture()
    layout = Layout.build(plan, graph(), profile)

    assert layout |> stops() |> Enum.map(& &1.x) |> Enum.uniq() |> length() == 1
    assert Enum.map(stops(layout), & &1.skill_id) == Enum.map(plan.steps, & &1.skill_id)
    ys = Enum.map(stops(layout), & &1.y)
    assert ys == Enum.sort(ys)
  end

  test "known skills are grouped into family boxes on the left of the stops" do
    {profile, plan} = fixture()
    layout = Layout.build(plan, graph(), profile)
    stop_x = layout |> stops() |> hd() |> Map.fetch!(:x)

    assert layout.boxes != []
    known = Enum.filter(layout.nodes, &(&1.kind == :known))
    assert length(known) == 6
    assert Enum.all?(known, &(&1.x + &1.w < stop_x))

    for k <- known do
      box = Enum.find(layout.boxes, &(&1.id == k.family))
      assert k.x >= box.x and k.x + k.w <= box.x + box.w
      assert k.y >= box.y and k.y + k.h <= box.y + box.h
    end
  end

  test "edges carry route, hard and transfer types with percent on transfers" do
    {profile, plan} = fixture()
    layout = Layout.build(plan, graph(), profile)
    by_type = Enum.group_by(layout.edges, & &1.type)

    assert length(by_type.route) == length(plan.steps) - 1
    assert Enum.any?(by_type.hard)
    assert Enum.sort(Enum.map(by_type.transfer, & &1.percent)) == [15, 20]
    assert Enum.all?(by_type.transfer, &(length(&1.points) == 2 and is_tuple(&1.label_at)))
    assert Enum.all?(layout.edges, &String.starts_with?(&1.path, "M"))
  end

  test "hard prerequisite arrows bow out only a little" do
    {profile, plan} = fixture()
    layout = Layout.build(plan, graph(), profile, bow: 16)
    stop_right = layout |> stops() |> hd() |> then(&(&1.x + &1.w))

    for edge <- layout.edges, edge.type == :hard, {x, _y} <- edge.points do
      assert x <= stop_right + 16
    end
  end

  test "canvas parameters retune the geometry" do
    {profile, plan} = fixture()
    layout = Layout.build(plan, graph(), profile, width: 1200, row_h: 80, node_h: 50)

    assert layout.width == 1200
    assert layout.view_box == "0 0 1200 #{layout.height}"
    [a, b | _] = stops(layout)
    assert b.y - a.y == 80
    assert a.h == 50
  end

  test "an empty plan gives an empty layout" do
    layout = Layout.build(plan_for([], []), graph(), [])
    assert layout.nodes == []
    assert layout.edges == []
  end

  defp input_gen do
    ids = Enum.to_list(1..12)

    StreamData.tuple({
      StreamData.list_of(
        StreamData.tuple({StreamData.member_of(ids), StreamData.integer(1..5)}),
        max_length: 10
      ),
      StreamData.list_of(
        StreamData.tuple({StreamData.member_of(ids), StreamData.integer(1..5)}),
        max_length: 8
      )
    })
  end

  defp build({held, targets}) do
    profile = held |> Enum.uniq_by(&elem(&1, 0)) |> Enum.map(fn {id, l} -> holds(id, l) end)
    targets = Enum.uniq_by(targets, &elem(&1, 0))
    {profile, plan_for(profile, targets)}
  end

  property "the layout is deterministic and independent of input order" do
    check all(input <- input_gen(), seed <- StreamData.integer(1..1000)) do
      {profile, plan} = build(input)
      g = graph()
      base = Layout.build(plan, g, profile)

      shuffled_plan = %{
        plan
        | steps: shuffle(plan.steps, seed),
          gap_items: shuffle(plan.gap_items, seed + 1)
      }

      shuffled_graph = %{g | transfers: shuffle(g.transfers, seed)}

      assert base == Layout.build(plan, g, profile)
      assert base == Layout.build(shuffled_plan, shuffled_graph, shuffle(profile, seed + 2))

      assert :erlang.term_to_binary(base) ==
               :erlang.term_to_binary(
                 Layout.build(shuffled_plan, shuffled_graph, shuffle(profile, seed + 2))
               )
    end
  end

  property "no two node boxes overlap" do
    check all(input <- input_gen()) do
      {profile, plan} = build(input)
      nodes = Layout.build(plan, graph(), profile).nodes

      for a <- nodes, b <- nodes, a.id < b.id do
        refute overlap?(a, b)
      end
    end
  end

  property "goal stops sit in one column, strictly increasing in y, in route order" do
    check all(input <- input_gen()) do
      {profile, plan} = build(input)
      layout = Layout.build(plan, graph(), profile)
      column = stops(layout)

      assert column |> Enum.map(& &1.x) |> Enum.uniq() |> length() <= 1
      assert Enum.map(column, & &1.skill_id) == Enum.map(plan.steps, & &1.skill_id)
      ys = Enum.map(column, & &1.y)
      assert ys == ys |> Enum.uniq() |> Enum.sort()
    end
  end

  defp shuffle(list, seed), do: Enum.sort_by(list, &:erlang.phash2({&1, seed}))
end
