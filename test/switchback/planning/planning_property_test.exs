defmodule Switchback.Planning.PlanningPropertyTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  alias Switchback.Learners.{GoalSkill, ProfileSkill}
  alias Switchback.Planning
  alias Switchback.Planning.Plan
  alias Switchback.Skills.{Graph, Skill, Transfer}

  @today ~D[2026-12-07]

  defp graph do
    skills =
      Map.new(
        [
          {1, "Elixir", :language, 70.0},
          {2, "Phoenix", :framework, 40.0},
          {3, "OTP", :practice, 20.0},
          {4, "TypeScript", :language, 60.0},
          {5, "Docker", :tool, 16.0}
        ],
        fn {id, name, kind, hours} ->
          {id, %Skill{id: id, name: name, kind: kind, base_hours: hours}}
        end
      )

    %Graph{
      skills: skills,
      hard: %{2 => [1], 3 => [1]},
      recommended: %{5 => [3]},
      transfers: [%Transfer{from_id: 4, to_id: 1, percent: 20}],
      parents: %{}
    }
  end

  defp goal(skills, stack), do: %{skills: skills, target_stack: stack}
  defp wants(id, level), do: %GoalSkill{skill_id: id, target_level: level}
  defp holds(id, level), do: %ProfileSkill{skill_id: id, level: level}

  defp weekdays_gen,
    do: StreamData.map(StreamData.list_of(StreamData.integer(1..7), min_length: 1), &Enum.uniq/1)

  defp waiver_gen do
    StreamData.one_of([
      StreamData.member_of([{2, 1}, {3, 1}, {5, 3}]),
      StreamData.tuple({StreamData.integer(1..5), StreamData.integer(1..5)})
    ])
  end

  defp check_gen do
    StreamData.fixed_map(%{
      verdict: StreamData.member_of([:shown, :partly, :not_shown]),
      source: StreamData.member_of([:coach, :editor])
    })
  end

  property "planning the same input twice gives equal plans" do
    check all(
            targets <-
              StreamData.list_of(
                StreamData.tuple({StreamData.integer(1..5), StreamData.integer(1..5)}),
                max_length: 6
              ),
            held <-
              StreamData.list_of(
                StreamData.tuple({StreamData.integer(1..5), StreamData.integer(1..5)}),
                max_length: 5
              ),
            minutes <- StreamData.integer(10..240),
            weekdays <- weekdays_gen(),
            order <- StreamData.list_of(StreamData.integer(1..5), max_length: 5),
            stack <- StreamData.member_of([nil, "Elixir", "Go"]),
            logged <- StreamData.integer(0..600),
            waivers <- StreamData.list_of(waiver_gen(), max_length: 4),
            checks <- StreamData.map_of(StreamData.integer(1..5), check_gen(), max_length: 3)
          ) do
      prefs = %{
        minutes_per_day: minutes,
        weekdays: weekdays,
        order_preferences: Enum.uniq(order),
        order_waivers: waivers,
        skip_checks: checks,
        home_stack: "TypeScript (Node.js)",
        logged_minutes: %{1 => logged}
      }

      held_rows = Enum.map(Enum.uniq_by(held, &elem(&1, 0)), fn {id, l} -> holds(id, l) end)

      wanted =
        goal(Enum.map(Enum.uniq_by(targets, &elem(&1, 0)), fn {id, l} -> wants(id, l) end), stack)

      assert %Plan{} = first = Planning.plan(held_rows, wanted, graph(), prefs, @today)
      assert first == Planning.plan(held_rows, wanted, graph(), prefs, @today)
    end
  end

  defp check_totals(percent, held_level, target, verdict) do
    g = %{graph() | transfers: [%Transfer{from_id: 4, to_id: 1, percent: percent}]}
    held = [holds(4, held_level)]
    wanted = goal([wants(1, target)], nil)
    plain = Planning.plan(held, wanted, g, %{}, @today)
    checks = %{skip_checks: %{1 => %{verdict: verdict, source: :coach}}}
    checked = Planning.plan(held, wanted, g, checks, @today)

    assert [%{skip_credit: %{basis: "checked"}}] = checked.gap_items
    {plain.estimates[1].total, checked.estimates[1].total}
  end

  property "a :shown check never raises a step's hours" do
    check all(
            percent <- StreamData.integer(1..90),
            held <- StreamData.integer(1..5),
            target <- StreamData.integer(1..5)
          ) do
      {plain, checked} = check_totals(percent, held, target, :shown)
      assert checked <= plain
    end
  end

  property "a :not_shown check never lowers a step's hours" do
    check all(
            percent <- StreamData.integer(1..90),
            held <- StreamData.integer(1..5),
            target <- StreamData.integer(1..5)
          ) do
      {plain, checked} = check_totals(percent, held, target, :not_shown)
      assert checked >= plain
    end
  end

  describe "plan/5" do
    test "the far-stack addition lands only on the language step of a far target stack" do
      prefs = %{home_stack: "TypeScript (Node.js)"}
      plan = Planning.plan([], goal([wants(2, 3)], "Elixir"), graph(), prefs, @today)
      hours = Map.new(plan.estimates, fn {id, e} -> {id, e.distance_addition} end)

      assert hours[1] > 0
      assert hours[2] == 0
      assert Enum.find(plan.steps, &(&1.skill_id == 1)).auto_added
    end

    test "no far-stack addition without a target stack" do
      plan = Planning.plan([], goal([wants(2, 3)], nil), graph(), %{}, @today)
      assert Enum.all?(plan.estimates, fn {_id, e} -> e.distance_addition == 0 end)
    end

    test "a held transfer source gives the needed skill a credit" do
      plan = Planning.plan([holds(4, 4)], goal([wants(1, 3)], nil), graph(), %{}, @today)
      assert %{skill_name: "TypeScript", level: 4, percent: 20} = plan.estimates[1].credit
      assert [%{skip_credit: %{skill_name: "TypeScript"}}] = plan.gap_items
    end

    test "totals match the schedule" do
      plan = Planning.plan([], goal([wants(1, 3)], nil), graph(), %{}, @today)
      assert plan.total_hours == Enum.sum(for {_id, e} <- plan.estimates, do: e.total)
      assert plan.total_sessions == plan.schedule.total_sessions
      assert plan.finish_date == plan.schedule.finish_date
      assert Enum.map(plan.steps, & &1.position) == Enum.to_list(1..length(plan.steps))
    end

    test "logged minutes shorten a step" do
      base = Planning.plan([], goal([wants(1, 3)], nil), graph(), %{}, @today)

      logged =
        Planning.plan(
          [],
          goal([wants(1, 3)], nil),
          graph(),
          %{logged_minutes: %{1 => 600}},
          @today
        )

      assert logged.estimates[1].total == base.estimates[1].total - 10
    end
  end
end
