defmodule Switchback.Planning.EstimateTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  alias Switchback.Planning.Estimate

  doctest Switchback.Planning.Estimate

  @overlay "priv/data/skill_overlay.json" |> File.read!() |> Jason.decode!()

  defp transfer(from, to),
    do: Enum.find(@overlay["transfers"], &(&1["from"] == from and &1["to"] == to))

  defp added_hours(name), do: Enum.find(@overlay["added"], &(&1["name"] == name))["base_hours"]

  defp credit(name, level, percent), do: %{skill_name: name, level: level, percent: percent}

  describe "reference page arithmetic" do
    test "far stack with credit: 28 h base + 7 h far - 7 h = 28 h" do
      e = Estimate.estimate(70, 0, 3, distance: :far, credit: credit("TypeScript", 4, 20))

      assert {e.base, e.distance_addition, e.credit.hours, e.total} == {28, 7, 7, 28}
      assert e.reason == "28 h base + 7 h for a far stack - 7 h, you know TypeScript at level 4"
    end

    test "credit only: 23 h base - 9 h = 14 h" do
      e = Estimate.estimate(57.5, 0, 3, credit: credit("Express.js", 3, 40))

      assert {e.base, e.distance_addition, e.credit.hours, e.total} == {23, 0, 9, 14}
      assert e.reason == "23 h base - 9 h, you know Express.js at level 3"
    end

    test "no credit: 6 h base, nothing you know shortens it" do
      e = Estimate.estimate(24, 0, 2)

      assert {e.base, e.credit, e.total} == {6, nil, 6}
      assert e.reason == "6 h base. Nothing you know shortens it."
    end

    test "a credit that rounds to no hours is named, not denied" do
      e = Estimate.estimate(20, 0, 1, credit: credit("TypeScript", 4, 10))

      assert {e.base, e.credit, e.total} == {2, nil, 2}

      assert e.reason ==
               "2 h base. You know TypeScript at level 4, which saves less than an hour."
    end

    test "small credit: 6 h base - 2 h = 4 h" do
      e = Estimate.estimate(24, 0, 2, credit: credit("REST API", 4, 30))

      assert {e.base, e.credit.hours, e.total} == {6, 2, 4}
      assert e.reason == "6 h base - 2 h, you know REST API at level 4"
    end

    test "partial level: Docker 0 to 3 is 8 h, 2 to 3 is 3 h" do
      assert Estimate.estimate(20, 0, 3).total == 8
      assert Estimate.estimate(20, 2, 3).total == 3
    end
  end

  describe "real overlay data" do
    test "Express.js to Phoenix uses the authored 40 percent" do
      %{"percent" => percent} = transfer("Express.js", "Phoenix")

      e =
        Estimate.estimate(added_hours("Phoenix"), 0, 3, credit: credit("Express.js", 3, percent))

      assert {e.base, e.credit.hours, e.total} == {16, 6, 10}
    end

    test "Python to Elixir at a far stack stands in for the missing TypeScript pair" do
      assert transfer("TypeScript", "Elixir") == nil
      %{"percent" => percent} = transfer("Python", "Elixir")

      e =
        Estimate.estimate(added_hours("Elixir"), 0, 3,
          distance: :far,
          credit: credit("Python", 4, percent)
        )

      assert {e.base, e.distance_addition, e.credit.hours, e.total} == {24, 6, 6, 24}
    end
  end

  describe "edges" do
    test "held at target is 0 hours with no credit line" do
      e = Estimate.estimate(60, 3, 3, distance: :far, credit: credit("X", 4, 50))
      assert {e.base, e.credit, e.total} == {0, nil, 0}
    end

    test "a skill still needed costs at least 1 h" do
      assert Estimate.estimate(1, 0, 1).total == 1
      assert Estimate.estimate(20, 0, 3, credit: credit("X", 5, 90)).total >= 1
    end

    test "credit grows with held level up to level 3" do
      hours =
        for l <- 1..4, do: Estimate.estimate(100, 0, 5, credit: credit("X", l, 40)).credit.hours

      assert hours == Enum.sort(hours)
      assert Enum.at(hours, 2) == Enum.at(hours, 3)
    end

    test "logged minutes reduce the hours and never go below 0" do
      assert Estimate.estimate(20, 0, 3, logged_minutes: 180).total == 5
      assert Estimate.estimate(20, 0, 3, logged_minutes: 100_000).total == 0
    end

    test "an unknown distance adds nothing" do
      assert Estimate.estimate(20, 0, 3, distance: :unknown).distance_addition == 0
    end
  end

  describe "properties" do
    defp inputs do
      gen all(
            base <- StreamData.float(min: 1.0, max: 200.0),
            target <- StreamData.integer(1..5),
            held <- StreamData.integer(0..5),
            pct <- StreamData.integer(1..90),
            lvl <- StreamData.integer(1..5)
          ) do
        {base, held, target, credit("X", lvl, pct)}
      end
    end

    property "hours are never negative" do
      check all(
              {base, held, target, c} <- inputs(),
              logged <- StreamData.integer(0..100_000)
            ) do
        assert Estimate.estimate(base, held, target, credit: c, logged_minutes: logged).total >= 0
      end
    end

    property "holding more level never costs more" do
      check all({base, held, target, c} <- inputs()) do
        more = min(held + 1, 5)
        a = Estimate.estimate(base, held, target, credit: c).total
        b = Estimate.estimate(base, more, target, credit: c).total
        assert b <= a
      end
    end

    property "a far stack never costs less than the same stack" do
      check all({base, held, target, c} <- inputs()) do
        same = Estimate.estimate(base, held, target, distance: :same, credit: c).total
        far = Estimate.estimate(base, held, target, distance: :far, credit: c).total
        assert far >= same
      end
    end

    property "the printed breakdown adds up to the total, even where the 1 h floor caps the credit" do
      check all(
              {base, held, target, c} <- inputs(),
              distance <- StreamData.member_of([:same, :close, :far])
            ) do
        e = Estimate.estimate(base, held, target, distance: distance, credit: c)
        credit_hours = if e.credit, do: e.credit.hours, else: 0
        assert e.total == e.base + e.distance_addition - credit_hours
      end
    end
  end
end
