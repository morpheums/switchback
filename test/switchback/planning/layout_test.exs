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
        icon = if id == 1, do: "elixir"
        {id, %Skill{id: id, name: name, kind: kind, base_hours: 20.0, icon: icon}}
      end)

    %Graph{
      skills: skills,
      hard: %{2 => [1], 3 => [1], 8 => [1, 7]},
      recommended: %{5 => [3]},
      transfers: [
        %Transfer{from_id: 4, to_id: 1, percent: 20},
        %Transfer{from_id: 10, to_id: 2, percent: 15}
      ],
      parents: %{8 => 7, 2 => 1, 4 => 12}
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
    plan = plan_for(profile, [{1, 3}, {2, 3}, {8, 2}, {7, 2}, {5, 3}, {6, 3}])
    {profile, plan, Layout.build(plan, graph(), profile)}
  end

  defp row(layout, id), do: Enum.find(layout.rows, &(&1.skill.skill_id == id))

  test "rows follow the route, numbered from 1, with only the unfinished steps" do
    {_profile, plan, layout} = fixture()

    assert Enum.map(layout.rows, & &1.number) == Enum.to_list(1..length(layout.rows))

    route =
      plan.steps |> Enum.filter(&(&1.held_level < &1.target_level)) |> Enum.map(& &1.skill_id)

    assert Enum.map(layout.rows, & &1.skill.skill_id) == route
    refute row(layout, 6)
  end

  test "needs-first lists the hard prerequisites that are steps, by step number" do
    {_profile, _plan, layout} = fixture()

    elixir = row(layout, 1)
    assert elixir.needs_first == []

    ecto = row(layout, 8)
    numbers = Enum.map(ecto.needs_first, & &1.number)
    assert ecto.needs_first |> Enum.map(& &1.skill_id) |> Enum.sort() == [1, 7]
    assert numbers == Enum.sort(numbers)
    assert Enum.all?(numbers, &(&1 < ecto.number))
  end

  test "a step is helped by the known skill behind its credit, with percent and family" do
    {_profile, plan, layout} = fixture()
    elixir = row(layout, 1)

    assert %{skill_id: 4, name: "TypeScript", level: 4, percent: 20, family: "Linux family"} =
             elixir.helper

    assert elixir.saves == plan.estimates[1].credit.hours
    assert row(layout, 2).helper.family == "Tool family"
    assert row(layout, 7).helper == nil
  end

  test "a helper carries where its credit comes from: generic until a check, then the check's source" do
    {profile, _plan, layout} = fixture()
    assert %{basis: "generic", verdict: nil, check_source: nil} = row(layout, 1).helper

    goal = %{skills: [wants(1, 3)], target_stack: nil}
    prefs = %{skip_checks: %{1 => %{verdict: :partly, source: :editor}}}
    checked = Planning.plan(profile, goal, graph(), prefs, @today)

    assert %{basis: "checked", verdict: "partly", check_source: "editor"} =
             Layout.build(checked, graph(), profile).rows |> hd() |> Map.fetch!(:helper)
  end

  test "a checked credit that rounds to no hours keeps its helper and says it was checked" do
    profile = [holds(4, 4)]
    goal = %{skills: [wants(1, 1)], target_stack: nil}
    prefs = %{skip_checks: %{1 => %{verdict: :not_shown, source: :coach}}}
    plan = Planning.plan(profile, goal, graph(), prefs, @today)
    layout = Layout.build(plan, graph(), profile)

    assert plan.estimates[1].credit == nil
    assert [%{saves: 0, carry: 0} = row] = layout.rows
    assert %{skill_id: 4, basis: "checked", verdict: "not_shown", percent: 10} = row.helper
    assert layout.unused == []
  end

  describe "estimate flags" do
    defp layout_for(profile, targets),
      do: Layout.build(plan_for(profile, targets), graph(), profile)

    defp profile_row(id, level, source, confirmed),
      do: %ProfileSkill{skill_id: id, level: level, source: source, confirmed: confirmed}

    test "a row says whether its held level and its helper's level are unconfirmed estimates" do
      layout =
        layout_for(
          [
            profile_row(4, 4, :github, false),
            profile_row(5, 2, :cv, false),
            profile_row(6, 3, :github, true)
          ],
          [{1, 3}, {5, 3}, {6, 3}]
        )

      assert %{estimate?: true, source: :github} = row(layout, 1).helper
      assert %{estimate?: false} = row(layout, 1)
      assert %{estimate?: true, held_source: :cv} = row(layout, 5)
      assert [%{skill_id: 6, estimate?: false}] = layout.skipped
    end

    test "a confirmed level is never flagged" do
      layout =
        layout_for([profile_row(4, 4, :github, true), profile_row(5, 2, :github, true)], [
          {1, 3},
          {5, 3}
        ])

      assert %{estimate?: false} = row(layout, 1).helper
      assert %{estimate?: false} = row(layout, 5)
      assert Layout.estimates(layout) == []
    end

    test "estimates lists only the levels the plan uses, each once, with its source" do
      layout =
        layout_for(
          [
            profile_row(4, 4, :github, false),
            profile_row(5, 2, :cv, false),
            profile_row(11, 3, :github, false)
          ],
          [{1, 3}, {2, 3}, {5, 3}]
        )

      found = layout |> Layout.estimates() |> Enum.sort_by(& &1.name)

      assert [
               %{name: "Docker", level: 2, source: :cv},
               %{name: "TypeScript", level: 4, source: :github}
             ] = found
    end
  end

  test "a part-way step saves the level already held and names no helper" do
    {_profile, _plan, layout} = fixture()
    docker = row(layout, 5)

    assert docker.status == :partial
    assert docker.helper == nil
    assert docker.saves == 5
  end

  test "skills already at target are skipped with what they would have cost" do
    {_profile, _plan, layout} = fixture()

    assert [%{skill_id: 6, level: 3, saves: 8}] = layout.skipped
  end

  test "known skills that help no step are counted apart" do
    {_profile, _plan, layout} = fixture()

    assert Enum.map(layout.unused, & &1.skill_id) == [12, 11]
    assert Enum.map(layout.unused, & &1.level) == [2, 3]
  end

  test "an empty plan gives no rows" do
    layout = Layout.build(plan_for([], []), graph(), [])
    assert %{rows: [], skipped: [], unused: [], saves: 0, hours: 0} = layout
  end

  defp input_gen do
    ids = Enum.to_list(1..12)
    pairs = StreamData.tuple({StreamData.member_of(ids), StreamData.integer(1..5)})

    StreamData.tuple(
      {StreamData.list_of(pairs, max_length: 10), StreamData.list_of(pairs, max_length: 8)}
    )
  end

  defp build({held, targets}) do
    profile = held |> Enum.uniq_by(&elem(&1, 0)) |> Enum.map(fn {id, l} -> holds(id, l) end)
    targets = Enum.uniq_by(targets, &elem(&1, 0))
    {profile, plan_for(profile, targets)}
  end

  property "the rows are independent of input order and their hours add up to the plan's" do
    check all(input <- input_gen(), seed <- StreamData.integer(1..1000)) do
      {profile, plan} = build(input)
      g = graph()
      layout = Layout.build(plan, g, profile)

      shuffled_plan = %{
        plan
        | steps: shuffle(plan.steps, seed),
          gap_items: shuffle(plan.gap_items, seed + 1)
      }

      shuffled = Layout.build(shuffled_plan, g, shuffle(profile, seed + 2))

      assert layout == shuffled
      assert layout.hours == Enum.sum_by(layout.rows, & &1.hours)
      assert Enum.map(layout.rows, & &1.number) == Enum.to_list(1..length(layout.rows)//1)
    end
  end

  defp shuffle(list, seed), do: Enum.sort_by(list, &:erlang.phash2({&1, seed}))

  test "path_rows joins each open slot to its layout row and names a neighbour a move would cross" do
    {_profile, plan, layout} = fixture()
    rows = Layout.path_rows(plan, layout)

    assert Enum.map(rows, & &1.id) == Enum.map(Layout.open_slots(plan), & &1.step.skill_id)
    assert Enum.map(rows, & &1.number) == Enum.to_list(1..length(rows))
    assert [%{current?: true}] = Enum.filter(rows, & &1.current?)
    assert [%{last?: true, number: last}] = Enum.filter(rows, & &1.last?)
    assert last == length(rows)
    assert Enum.any?(rows, &(&1.needs != []))

    for {above, below} <- Enum.zip(rows, tl(rows)) do
      crosses? = above.number in Enum.map(below.needs, & &1.number)
      assert below.up_hint == if(crosses?, do: above.step.skill_name)
      assert above.down_hint == if(crosses?, do: below.step.skill_name)
    end
  end

  test "known_split divides the hours from zero into have-the-level, part-way and carried-over" do
    {_profile, plan, layout} = fixture()
    split = Layout.known_split(layout)

    assert split.at == 8
    assert split.part == 5
    assert split.carry == Enum.sum_by(layout.rows, & &1.carry)
    assert split.zero == plan.total_hours + split.at + split.part + split.carry
    assert split.zero == layout.hours + layout.saves
    assert [%{skill_id: 6}] = split.at_skills
    assert Enum.all?(split.carry_rows, &(&1.carry > 0 and &1.helper))
  end
end
