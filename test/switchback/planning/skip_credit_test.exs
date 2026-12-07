defmodule Switchback.Planning.SkipCreditTest do
  use ExUnit.Case, async: true
  doctest Switchback.Planning.SkipCredit

  alias Switchback.Learners.{GoalSkill, ProfileSkill}
  alias Switchback.Planning
  alias Switchback.Planning.{Gap, Layout, SkipCredit}
  alias Switchback.Skills.{Graph, Skill, Transfer}

  @today ~D[2026-12-07]

  @skills [
    {1, "MySQL", :tool, nil},
    {2, "PostgreSQL", :tool, nil},
    {3, "SQL", :practice, nil},
    {4, "SQLite", :tool, 3},
    {5, "Elixir", :language, nil},
    {6, "Clojure", :language, nil},
    {7, "Rust", :language, nil},
    {8, "Query tuning", :practice, 1},
    {9, "Indexing", :practice, 1},
    {10, "Fortran", :language, nil}
  ]

  defp graph(transfers \\ []) do
    skills =
      Map.new(@skills, fn {id, name, kind, _parent} ->
        {id, %Skill{id: id, name: name, kind: kind, base_hours: 40.0}}
      end)

    parents = for {id, _, _, parent} <- @skills, parent, into: %{}, do: {id, parent}

    %Graph{
      skills: skills,
      hard: %{},
      recommended: %{},
      transfers: transfers,
      parents: Map.merge(parents, %{2 => 3, 1 => 3})
    }
  end

  defp transfer(from, to, percent), do: %Transfer{from_id: from, to_id: to, percent: percent}

  describe "sources" do
    test "an authored transfer names the known skill, its level and the percentage" do
      credit = SkipCredit.best(1, %{2 => 4}, graph([transfer(2, 1, 40)]))

      assert %{skill_id: 2, skill_name: "PostgreSQL", level: 4, percent: 40, source: "transfer"} =
               credit

      assert credit.reason == "Skip about 40% of MySQL: you know PostgreSQL at level 4"
    end

    test "the taxonomy credits a parent, a child and a sibling, the parent most" do
      g = graph()

      assert %{skill_id: 3, source: "taxonomy"} = parent = SkipCredit.best(2, %{3 => 3}, g)
      assert %{skill_id: 2, source: "taxonomy"} = child = SkipCredit.best(3, %{2 => 3}, g)
      assert %{skill_id: 2, source: "taxonomy"} = sibling = SkipCredit.best(1, %{2 => 3}, g)
      assert parent.percent > child.percent
      assert child.percent > sibling.percent
      assert sibling.reason =~ "you know PostgreSQL at level 3"
    end

    test "a language credits another language by how close their stacks are" do
      g = graph()
      close = SkipCredit.best(5, %{6 => 3}, g)
      far = SkipCredit.best(5, %{7 => 3}, g)

      assert %{skill_id: 6, source: "tier"} = close
      assert %{skill_id: 7, source: "tier"} = far
      assert close.percent > far.percent
    end

    test "stacks the tiers table does not know give no credit" do
      assert SkipCredit.best(5, %{10 => 4}, graph()) == nil
    end

    test "tiers apply to languages only" do
      assert SkipCredit.best(1, %{5 => 4}, graph()) == nil
    end

    test "nothing known, or a level of 0, gives no credit" do
      assert SkipCredit.best(1, %{}, graph([transfer(2, 1, 40)])) == nil
      assert SkipCredit.best(1, %{2 => 0}, graph([transfer(2, 1, 40)])) == nil
    end
  end

  describe "precedence" do
    test "an authored transfer beats a taxonomy link even when the link scores higher" do
      g = graph([transfer(4, 1, 10)])

      assert %{skill_id: 4, source: "transfer", percent: 10} =
               SkipCredit.best(1, %{2 => 3, 4 => 1}, g)
    end

    test "the taxonomy beats the stack tiers" do
      g = %{graph() | parents: %{5 => 6}}
      assert %{skill_id: 6, source: "taxonomy"} = SkipCredit.best(5, %{6 => 3, 7 => 5}, g)
    end

    test "within a source the highest percent times capped level wins, the lowest id on a tie" do
      g = graph([transfer(2, 1, 20), transfer(4, 1, 30)])
      assert %{skill_id: 4} = SkipCredit.best(1, %{2 => 5, 4 => 3}, g)
      assert %{skill_id: 2} = SkipCredit.best(1, %{2 => 3, 4 => 2}, g)

      tie = graph([transfer(2, 1, 30), transfer(4, 1, 30)])
      assert %{skill_id: 2} = SkipCredit.best(1, %{2 => 3, 4 => 3}, tie)
      assert %{skill_id: 2} = SkipCredit.best(1, %{2 => 4, 4 => 5}, tie)
    end
  end

  describe "in the plan" do
    defp plan(profile, goal_skills, g),
      do:
        Planning.plan(
          Enum.map(profile, fn {id, l} -> %ProfileSkill{skill_id: id, level: l} end),
          %{
            skills:
              Enum.map(goal_skills, fn {id, l} -> %GoalSkill{skill_id: id, target_level: l} end),
            target_stack: nil
          },
          g,
          %{},
          @today
        )

    test "a taxonomy credit shortens the estimate and the gap item carries it" do
      with = plan([{2, 4}], [{1, 3}], graph())
      without = plan([], [{1, 3}], graph())
      credit = with.estimates[1].credit

      assert [%{skip_credit: %{source: "taxonomy", skill_id: 2}}] = with.gap_items
      assert with.estimates[1].total == without.estimates[1].total - credit.hours
      assert with.estimates[1].reason =~ "you know PostgreSQL at level 4"
    end

    test "the route row names the helper the credit carries, not one re-derived from transfers" do
      g = graph()
      profile = [%ProfileSkill{skill_id: 2, level: 4}]
      layout = Layout.build(plan([{2, 4}], [{1, 3}], g), g, profile)

      assert %{skill_id: 2, name: "PostgreSQL", level: 4, percent: 15} =
               hd(layout.rows).helper
    end

    test "a goal skill held at target is skipped, with no gap credit to compute" do
      g = graph([transfer(2, 1, 40)])
      profile = [%ProfileSkill{skill_id: 1, level: 3}, %ProfileSkill{skill_id: 2, level: 4}]
      items = Gap.analyze(profile, [%GoalSkill{skill_id: 1, target_level: 3}], g)

      assert [%{status: :held, skip_credit: nil}] = items
      layout = Layout.build(plan([{1, 3}, {2, 4}], [{1, 3}], g), g, profile)
      assert layout.rows == []
      assert [%{skill_id: 1}] = layout.skipped
    end
  end

  describe "check/3" do
    defp checked(percent, verdict, source \\ :coach) do
      credit = SkipCredit.best(1, %{2 => 3}, graph([transfer(2, 1, percent)]))
      SkipCredit.check(credit, %{verdict: verdict, source: source}, "MySQL")
    end

    test "shown adds 15 points and caps at 90" do
      assert %{percent: 45, generic_percent: 30, basis: "checked", verdict: "shown"} =
               checked(30, :shown)

      assert checked(80, :shown).percent == 90
    end

    test "partly keeps the percent but is still marked checked" do
      assert %{percent: 30, basis: "checked", verdict: "partly"} = checked(30, :partly)
    end

    test "not shown halves, rounding down, and never goes below 1" do
      assert checked(45, :not_shown).percent == 22
      assert checked(2, :not_shown).percent == 1
      assert checked(1, :not_shown).percent == 1
    end

    test "the checked reason names the target, the verdict and the generic credit" do
      credit = checked(30, :shown, :editor)

      assert credit.reason ==
               "Skip about 45% of MySQL: shown in a check (30% from PostgreSQL at level 3)"

      assert credit.check_source == "editor"
      assert credit.skill_id == 2
    end

    test "a generic credit says so" do
      assert %{basis: "generic", verdict: nil, generic_percent: 30} =
               SkipCredit.best(1, %{2 => 3}, graph([transfer(2, 1, 30)]))
    end

    test "a check never creates a credit, and checking twice changes nothing more" do
      assert SkipCredit.check(nil, %{verdict: :shown, source: :coach}, "MySQL") == nil
      once = checked(30, :shown)
      assert SkipCredit.check(once, %{verdict: :shown, source: :coach}, "MySQL") == once
    end

    test "in the plan, a check reaches the gap item and the estimate once" do
      g = graph([transfer(2, 1, 30)])
      goal = %{skills: [%GoalSkill{skill_id: 1, target_level: 3}], target_stack: nil}
      held = [%ProfileSkill{skill_id: 2, level: 3}]
      prefs = %{skip_checks: %{1 => %{verdict: :shown, source: :coach}}}
      plan = Planning.plan(held, goal, g, prefs, @today)

      assert [%{skip_credit: %{percent: 45, basis: "checked"}}] = plan.gap_items
      assert plan.estimates[1].credit.percent == 45
    end
  end
end
