defmodule Switchback.Coach.SkipCheckTest do
  use Switchback.DataCase, async: false

  alias Switchback.Coach.SkipCheck
  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Skills.{Skill, Transfer}

  defp skill(name, slug, hours) do
    Repo.insert!(%Skill{name: name, slug: slug, kind: :language, base_hours: hours})
  end

  defp learner_with_credits(targets) do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)
    source = skill("Ruby", "ruby", 10.0)
    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: source.id, level: 3})

    made =
      for {name, hours, percent} <- targets do
        target = skill(name, String.downcase(name), hours)

        if percent,
          do: Repo.insert!(%Transfer{from_id: source.id, to_id: target.id, percent: percent})

        target
      end

    rows = for t <- made, do: %{skill_id: t.id, target_level: 3}
    {:ok, _} = Learners.set_goal(scope, %{kind: :project, title: "Ship", skills: rows})
    {scope, made}
  end

  describe "starter" do
    test "lists at most three steps with a credit, largest first, and leaves out the rest" do
      {scope, [small, mid, big, huge, bare]} =
        learner_with_credits([
          {"Small", 4.0, 30},
          {"Mid", 10.0, 30},
          {"Big", 20.0, 30},
          {"Huge", 40.0, 30},
          {"Bare", 50.0, nil}
        ])

      assert {:ok, text} = SkipCheck.starter(scope)
      assert text =~ "Check what I can skip"
      assert text =~ "(skill_id #{big.id}): skip"
      assert text =~ "from Ruby"
      refute text =~ "skill_id #{small.id})"
      refute text =~ "skill_id #{bare.id})"
      assert text =~ "skill_id #{mid.id})"
      assert text =~ "record_skip_check"

      ids =
        Regex.scan(~r/skill_id (\d+)/, text) |> Enum.map(fn [_, id] -> String.to_integer(id) end)

      assert ids == [huge.id, big.id, mid.id]
    end

    test "leaves out a checked step, and is none when nothing is left" do
      {scope, [only]} = learner_with_credits([{"Only", 10.0, 30}])
      assert {:ok, _} = SkipCheck.starter(scope)

      {:ok, _} =
        Learners.record_skip_check(scope, %{
          skill_id: only.id,
          source: :coach,
          verdict: :shown,
          question: "q",
          answer: "a",
          reason: "r"
        })

      assert SkipCheck.starter(scope) == :none
      {:ok, _} = Learners.clear_skip_check(scope, only.id)
      assert {:ok, _} = SkipCheck.starter(scope)
    end

    test "is none without a goal" do
      {:ok, learner} = Learners.create_learner()
      assert SkipCheck.starter(Scope.for_learner(learner)) == :none
    end
  end

  test "a request reaches only a process subscribed on the same transport" do
    :ok = SkipCheck.subscribe(self())
    :ok = SkipCheck.request(self())
    assert_receive :check_skips

    :ok = SkipCheck.request(spawn(fn -> :ok end))
    refute_receive :check_skips, 20
  end
end
