defmodule Switchback.Planning.DiffTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  alias Switchback.Planning.{Diff, GapItem, Plan, Step}

  doctest Switchback.Planning.Diff

  defp step(id, pos, opts \\ []) do
    %Step{
      skill_id: id,
      skill_name: "S#{id}",
      position: pos,
      reason: "r",
      auto_added: Keyword.get(opts, :auto, false)
    }
  end

  defp plan(ids, opts \\ []) do
    steps = ids |> Enum.with_index(1) |> Enum.map(fn {id, i} -> step(id, i) end)

    %Plan{
      steps: steps,
      gap_items: Keyword.get(opts, :gap, []),
      finish_date: Keyword.get(opts, :finish, ~D[2027-01-10]),
      total_hours: Keyword.get(opts, :hours, 10)
    }
  end

  test "first plan: everything is added" do
    diff = Diff.between(nil, plan([1, 2]))
    assert Enum.map(diff.added, & &1.skill_id) == [1, 2]
    assert diff.kept == [] and diff.removed == [] and diff.moved == []
    assert diff.finish_shift_days == nil
    assert diff.hours_delta == 10
  end

  test "equal plans give an empty diff" do
    diff = Diff.between(plan([1, 2, 3]), plan([1, 2, 3]))
    assert Diff.empty?(diff)
    assert length(diff.kept) == 3
    assert diff.finish_shift_days == 0 and diff.hours_delta == 0
  end

  test "removal does not make later steps count as moved" do
    diff = Diff.between(plan([1, 2, 3]), plan([1, 3]))
    assert [%{skill_id: 2}] = diff.removed
    assert Enum.map(diff.kept, & &1.skill_id) == [1, 3]
    assert diff.moved == []
  end

  test "a swap reports moves with from, to and a direction" do
    diff = Diff.between(plan([1, 2, 3]), plan([1, 3, 2]))

    assert [%{skill_id: 3, from: 3, to: 2, reason: r}] =
             Enum.filter(diff.moved, &(&1.skill_id == 3))

    assert r =~ "earlier"
    assert Enum.any?(diff.moved, &(&1.skill_id == 2 and &1.reason =~ "later"))
  end

  test "describe numbers a move as the path does and never gives two steps one number" do
    diff = Diff.between(plan([1, 2, 3]), plan([3, 1, 2]))

    assert Diff.describe(diff, %{3 => 1, 2 => 2}) == "S3 moved to step 1, S2 moved to step 2."

    swap = Diff.between(plan([1, 2]), plan([2, 1]))
    assert Diff.describe(swap, %{}) == "only steps you already know moved."
  end

  test "added reasons depend on auto_added" do
    new = %{plan([1, 2]) | steps: [step(1, 1), step(2, 2, auto: true)]}
    diff = Diff.between(plan([1]), new)
    assert [%{skill_id: 2, reason: r}] = diff.added
    assert r =~ "needs it"
  end

  test "removed because the learner now knows it" do
    gap = [
      %GapItem{skill_id: 2, skill_name: "S2", held_level: 3, target_level: 3, status: :held}
    ]

    diff = Diff.between(plan([1, 2]), plan([1], gap: gap))
    assert [%{reason: "removed: you already know it at level 3"}] = diff.removed
  end

  test "finish date and hours shift are signed" do
    diff =
      Diff.between(
        plan([1], finish: ~D[2027-01-10], hours: 10),
        plan([1], finish: ~D[2027-01-08], hours: 7)
      )

    assert diff.finish_shift_days == -2
    assert diff.hours_delta == -3
    refute Diff.empty?(diff)
  end

  defp plan_gen do
    StreamData.map(StreamData.list_of(StreamData.integer(1..8), max_length: 8), fn ids ->
      plan(Enum.uniq(ids))
    end)
  end

  property "a plan diffed against itself has only kept items" do
    check all(p <- plan_gen()) do
      diff = Diff.between(p, p)
      assert diff.added == [] and diff.removed == [] and diff.moved == []
      assert length(diff.kept) == length(p.steps)
    end
  end

  property "every new step appears exactly once as kept, added or moved" do
    check all(old <- StreamData.one_of([StreamData.constant(nil), plan_gen()]), new <- plan_gen()) do
      diff = Diff.between(old, new)
      seen = Enum.map(diff.kept ++ diff.added ++ diff.moved, & &1.skill_id)
      assert Enum.sort(seen) == Enum.sort(Enum.map(new.steps, & &1.skill_id))
      old_ids = if old, do: Enum.map(old.steps, & &1.skill_id), else: []
      new_ids = Enum.map(new.steps, & &1.skill_id)
      assert Enum.sort(Enum.map(diff.removed, & &1.skill_id)) == Enum.sort(old_ids -- new_ids)
    end
  end

  describe "credit changes" do
    defp gap(percent, basis, reason \\ "r") do
      credit = %{percent: percent, basis: basis, reason: reason}

      %GapItem{
        skill_id: 1,
        skill_name: "Ecto",
        held_level: 0,
        target_level: 3,
        status: :missing,
        skip_credit: credit
      }
    end

    test "plans that differ only by a check report one change" do
      old = plan([1], gap: [gap(30, "generic")])
      new = plan([1], gap: [gap(45, "checked", "shown in a check")])
      diff = Diff.between(old, new)

      assert [%{skill_id: 1, skill_name: "Ecto", from_percent: 30, to_percent: 45} = change] =
               diff.credit_changes

      assert change.reason == "shown in a check"
      assert Diff.describe_credit(change) == "Ecto: skip 30% to 45% after a check"
      assert Diff.describe(diff, %{}) =~ "Ecto: skip 30% to 45% after a check"
      refute Diff.empty?(diff)
    end

    test "clearing a check reports the way back, and equal credits report nothing" do
      generic = plan([1], gap: [gap(30, "generic")])
      checked = plan([1], gap: [gap(45, "checked")])

      assert [%{from_percent: 45, to_percent: 30} = back] =
               Diff.between(checked, generic).credit_changes

      assert Diff.describe_credit(back) == "Ecto: skip 45% to 30% after clearing its check"
      assert Diff.between(generic, generic).credit_changes == []
      assert Diff.between(nil, checked).credit_changes == []
    end
  end
end
