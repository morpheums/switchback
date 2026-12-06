defmodule Switchback.Intake.EvidenceTest do
  use ExUnit.Case, async: true

  alias Switchback.Intake.{Evidence, Signals}
  alias Switchback.Tiers

  @today ~D[2025-01-20]

  defp sig(repos, since, last), do: %{repos: repos, since: since, last_used: last}

  defp one(signal), do: Evidence.build(%{"Elixir" => signal}, @today) |> hd()

  test "more repos over more years give a higher level, never above 4" do
    low = one(sig(1, ~D[2024-12-01], ~D[2025-01-10]))
    mid = one(sig(5, ~D[2022-01-01], ~D[2025-01-10]))
    high = one(sig(14, ~D[2019-01-01], ~D[2025-01-17]))
    assert low.level < mid.level
    assert mid.level < high.level
    assert high.level <= 4
  end

  test "recency lowers the level for stale skills" do
    fresh = one(sig(14, ~D[2016-01-01], ~D[2025-01-10]))
    stale = one(sig(14, ~D[2016-01-01], ~D[2021-01-10]))
    assert stale.level < fresh.level
    assert stale.level >= 1
  end

  test "years are whole years from first to last use, at least 1" do
    assert one(sig(14, ~D[2019-01-20], ~D[2025-01-17])).years == 6
    assert one(sig(1, ~D[2025-01-01], ~D[2025-01-10])).years == 1
  end

  test "the evidence sentence names counts and dates, with repo dates as a hint, never years" do
    e = one(sig(14, ~D[2019-03-01], ~D[2025-01-17]))
    assert e.evidence == "14 repos since 2019, last push 3 days ago"
    refute e.evidence =~ "year"

    assert one(sig(1, ~D[2024-03-01], ~D[2025-01-20])).evidence ==
             "1 repo since 2024, last push today"

    assert one(sig(2, ~D[2022-03-01], ~D[2024-09-20])).evidence =~ "last push 4 months ago"
    assert one(sig(2, ~D[2018-03-01], ~D[2022-09-20])).evidence =~ "last push 2 years ago"
  end

  test "the sentence says it includes private repos only for skills a private repo gave" do
    repo = fn language, private ->
      %{
        "language" => language,
        "private" => private,
        "created_at" => "2024-03-01T00:00:00Z",
        "pushed_at" => "2025-01-20T00:00:00Z"
      }
    end

    rows =
      [repo.("Elixir", false), repo.("Go", true), repo.("Go", false)]
      |> Signals.collect()
      |> Evidence.build(@today)
      |> Map.new(&{&1.skill, &1.evidence})

    assert rows["Golang"] == "2 repos since 2024, last push today, includes private repos"
    refute rows["Elixir"] =~ "private"
  end

  test "missing dates are handled in the sentence and level" do
    e = one(sig(3, nil, nil))
    assert e.evidence == "3 repos"
    assert e.last_used == nil
    assert e.level in 1..4
  end

  test "confidence grows with repos and falls with age, within 0 to 100" do
    a = one(sig(1, ~D[2024-12-01], ~D[2025-01-10])).confidence
    b = one(sig(12, ~D[2019-01-01], ~D[2025-01-10])).confidence
    c = one(sig(12, ~D[2019-01-01], ~D[2020-01-10])).confidence
    assert a < b
    assert c < b
    assert Enum.all?([a, b, c], &(&1 in 0..100))
  end

  test "build returns one row per skill, strongest first" do
    rows =
      Evidence.build(
        %{
          "Go" => sig(1, ~D[2024-01-01], ~D[2025-01-01]),
          "Python" => sig(9, ~D[2018-01-01], ~D[2025-01-01])
        },
        @today
      )

    assert Enum.map(rows, & &1.skill) == ["Python", "Go"]
    assert hd(rows).last_used == ~D[2025-01-01]
  end

  describe "home_stack/1" do
    defp repos(langs),
      do:
        Enum.map(
          langs,
          &%{"language" => &1, "fork" => false, "pushed_at" => "2024-01-01T00:00:00Z"}
        )

    test "picks the dominant language and maps it to a tiers-table stack" do
      assert Evidence.home_stack(repos(["TypeScript", "TypeScript", "Python"])) ==
               "TypeScript (Node.js)"

      assert Evidence.home_stack(repos(["C++", "C++", "Go"])) == "C / C++"
      assert Evidence.home_stack(repos(["C#", "C#", "Go"])) == "C# (.NET)"
      assert Evidence.home_stack(repos(["Elixir", "Elixir"])) == "Elixir"
    end

    test "ignores forks and languages the tiers table lacks" do
      rs =
        repos(["HTML", "HTML", "HTML", "Rust"]) ++
          [%{"language" => "Go", "fork" => true}] ++ repos([nil])

      assert Evidence.home_stack(rs) == "Rust"
    end

    test "returns nil when nothing matches and every result is a tiers stack" do
      assert Evidence.home_stack([]) == nil
      assert Evidence.home_stack(repos(["HTML", "CSS"])) == nil
      assert Evidence.home_stack(nil) == nil

      for l <- [
            "TypeScript",
            "JavaScript",
            "Python",
            "Java",
            "Kotlin",
            "Swift",
            "Dart",
            "Go",
            "Rust",
            "Ruby",
            "PHP",
            "Scala",
            "Clojure",
            "Elixir",
            "C",
            "C++",
            "C#"
          ] do
        assert Evidence.home_stack(repos([l])) in Tiers.stacks()
      end
    end

    test "ties go to the most recently pushed language" do
      rs = [
        %{"language" => "Go", "pushed_at" => "2023-01-01T00:00:00Z"},
        %{"language" => "Python", "pushed_at" => "2024-01-01T00:00:00Z"}
      ]

      assert Evidence.home_stack(rs) == "Python"
    end
  end
end
