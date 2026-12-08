defmodule Switchback.Coach.SessionBriefTest do
  use Switchback.DataCase, async: false

  alias Switchback.Clock
  alias Switchback.Coach.SessionBrief
  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Skills.{Skill, Transfer}

  setup do
    Req.Test.stub(Switchback.Coach.Anthropic, fn _conn ->
      flunk("the session brief must not call the model")
    end)

    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)
    ruby = skill("Ruby", "ruby")
    rust = skill("Rust", "rust")
    Repo.insert!(%Transfer{from_id: ruby.id, to_id: rust.id, percent: 30})
    %{scope: scope, ruby: ruby, rust: rust}
  end

  defp skill(name, slug),
    do: Repo.insert!(%Skill{name: name, slug: slug, kind: :language, base_hours: 10.0})

  defp with_goal(scope, ruby, rust) do
    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: ruby.id, level: 3})

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :project,
        title: "Ship",
        skills: [%{skill_id: rust.id, target_level: 3}]
      })
  end

  test "names today's skill, the session count, the minutes and a generic skip", %{
    scope: scope,
    ruby: ruby,
    rust: rust
  } do
    with_goal(scope, ruby, rust)
    brief = SessionBrief.build(scope)

    assert brief =~ "Today's skill: Rust (skill_id #{rust.id})"
    assert brief =~ ~r/Session 1 of \d+, 20 minutes, aiming for level 3/
    assert brief =~ "Ruby (Working)"
    assert brief =~ ~r/- Skip about 30% of Rust: you know Ruby.* \(generic estimate\)/
  end

  test "a skip credit from a check is labelled checked", %{scope: scope, ruby: ruby, rust: rust} do
    with_goal(scope, ruby, rust)

    {:ok, _} =
      Learners.record_skip_check(scope, %{
        skill_id: rust.id,
        source: :coach,
        verdict: :shown,
        question: "q",
        answer: "a",
        reason: "r"
      })

    brief = SessionBrief.build(scope)
    assert brief =~ ~r/- Skip about \d+% of Rust.* \(checked\)/
    refute brief =~ "generic estimate"
  end

  test "carries the seven agent rules, in order" do
    {:ok, learner} = Learners.create_learner()
    brief = SessionBrief.build(Scope.for_learner(learner))

    positions =
      for rule <- [
            "Coach, do not solve",
            "exercise with tests in a scratch folder under `/tmp/switchback/`, not in their project or home folder",
            "today's skill's own test tooling",
            "learner's home stack only when the skill has none",
            "Open the exercise and its test file in the editor window they are in, never a new one (VS Code: `code -r <file>`)",
            "hints before answers",
            "Run the tests",
            "call record_progress with a one-line note",
            "never source code"
          ] do
        {pos, _} = :binary.match(brief, rule)
        pos
      end

    assert positions == Enum.sort(positions)
  end

  test "without a GitHub import it names the stack the profile shows", %{scope: scope} do
    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: skill("C#", "csharp").id, level: 5})

    assert SessionBrief.build(scope) =~ "The learner: C# (.NET)."
  end

  test "says plainly that there is no goal" do
    {:ok, learner} = Learners.create_learner()
    brief = SessionBrief.build(Scope.for_learner(learner))

    assert brief =~ "no goal yet"
    assert brief =~ "no skills on their profile yet"
    refute brief =~ "Today's skill"
  end

  test "says plainly that no open step is left", %{scope: scope, ruby: ruby, rust: rust} do
    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: rust.id, level: 4})
    with_goal(scope, ruby, rust)

    brief = SessionBrief.build(scope)
    assert brief =~ "no open step is left"
    refute brief =~ "Today's skill"
  end

  test "says it is not a study day when today is outside the learner's weekdays", %{
    scope: scope,
    ruby: ruby,
    rust: rust
  } do
    with_goal(scope, ruby, rust)
    other_day = rem(Date.day_of_week(Clock.today()), 7) + 1
    {:ok, _} = Learners.set_time_budget(scope, %{minutes_per_day: 20, weekdays: [other_day]})

    assert SessionBrief.build(scope) =~
             "Today is not a study day, so only coach if the learner asks."
  end

  test "lists the strongest six skills and at most eight skips", %{scope: scope, ruby: ruby} do
    for n <- 1..7 do
      extra = skill("Known#{n}", "known#{n}")
      {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: extra.id, level: 1})
    end

    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: ruby.id, level: 4})

    targets =
      for n <- 1..10 do
        target = skill("Target#{n}", "target#{n}")
        Repo.insert!(%Transfer{from_id: ruby.id, to_id: target.id, percent: 30})
        %{skill_id: target.id, target_level: 3}
      end

    {:ok, _} = Learners.set_goal(scope, %{kind: :project, title: "Ship", skills: targets})
    brief = SessionBrief.build(scope)

    [strongest] = Regex.run(~r/Strongest skills: (.*)\./, brief, capture: :all_but_first)
    assert strongest =~ ~r/^Ruby \(/
    assert length(String.split(strongest, "), ")) == 6
    assert length(Regex.scan(~r/^- Skip about/m, brief)) == 8
  end
end
