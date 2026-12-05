defmodule Switchback.LearnersTest do
  use Switchback.DataCase, async: false

  alias Switchback.Learners
  alias Switchback.Learners.{Learner, Scope}
  alias Switchback.Skills.Skill

  @secret String.duplicate("s", 64)
  @day 86_400

  setup do
    {:ok, learner} = Learners.create_learner()
    %{learner: learner, scope: Scope.for_learner(learner)}
  end

  test "a new learner has 20 minutes a day on Monday to Friday", %{learner: learner} do
    assert learner.minutes_per_day == 20
    assert learner.weekdays == [1, 2, 3, 4, 5]
    assert learner.order_preferences == []
    assert Learners.get_learner(learner.id).id == learner.id
    assert Learners.get_learner(0) == nil
    assert Learners.get_learner(nil) == nil
  end

  test "for_learner/1 wraps a learner and passes nil through", %{learner: learner} do
    assert %Scope{learner: ^learner} = Scope.for_learner(learner)
    assert Scope.for_learner(nil) == nil
  end

  test "touch_last_seen/2 stores the time", %{scope: scope} do
    at = ~U[2026-12-05 09:30:00Z]
    assert {:ok, %Learner{last_seen_at: ^at}} = Learners.touch_last_seen(scope, at)
  end

  test "the general changeset never casts the time budget or last_seen_at" do
    changeset =
      Learner.changeset(%Learner{}, %{
        minutes_per_day: 999,
        weekdays: [8],
        last_seen_at: ~U[2026-01-01 00:00:00Z],
        home_stack: "Elixir"
      })

    assert changeset.valid?
    assert changeset.changes == %{home_stack: "Elixir"}
  end

  test "the budget changeset accepts 10 and 240 minutes and rejects 9 and 241" do
    for {minutes, valid?} <- [{9, false}, {10, true}, {240, true}, {241, false}] do
      changeset = Learner.budget_changeset(%Learner{}, %{minutes_per_day: minutes, weekdays: [1]})
      assert changeset.valid? == valid?, "#{minutes} minutes"
    end
  end

  test "the budget changeset needs at least one weekday" do
    refute Learner.budget_changeset(%Learner{}, %{minutes_per_day: 30, weekdays: []}).valid?
  end

  test "a token round-trips to the same learner", %{scope: scope, learner: learner} do
    token = Learners.sign_resume_token(scope, @secret)
    assert {:ok, %Learner{id: id}} = Learners.verify_resume_token(@secret, token)
    assert id == learner.id
  end

  test "an expired token is rejected", %{learner: learner} do
    old = System.system_time(:second) - 181 * @day
    token = Phoenix.Token.sign(@secret, "switchback resume token", learner.id, signed_at: old)
    assert {:error, :expired} = Learners.verify_resume_token(@secret, token)
  end

  test "a token just inside 180 days is accepted", %{learner: learner} do
    recent = System.system_time(:second) - 179 * @day
    token = Phoenix.Token.sign(@secret, "switchback resume token", learner.id, signed_at: recent)
    assert {:ok, _} = Learners.verify_resume_token(@secret, token)
  end

  test "tampered, wrong-salt, wrong-secret and missing tokens are rejected", %{
    scope: scope,
    learner: learner
  } do
    token = Learners.sign_resume_token(scope, @secret)
    assert {:error, :invalid} = Learners.verify_resume_token(@secret, token <> "x")
    assert {:error, :invalid} = Learners.verify_resume_token(String.duplicate("t", 64), token)

    other_salt = Phoenix.Token.sign(@secret, "another salt", learner.id)
    assert {:error, :invalid} = Learners.verify_resume_token(@secret, other_salt)
    assert {:error, :missing} = Learners.verify_resume_token(@secret, nil)
  end

  test "a token for a deleted learner is rejected", %{scope: scope, learner: learner} do
    token = Learners.sign_resume_token(scope, @secret)
    Repo.delete!(learner)
    assert {:error, :not_found} = Learners.verify_resume_token(@secret, token)
  end

  test "skills.learner_id references learners", %{learner: learner} do
    attrs = %{name: "Mine", slug: "mine", kind: :tool, base_hours: 5.0}

    assert {:ok, _} =
             %Skill{learner_id: learner.id} |> Skill.changeset(attrs) |> Repo.insert()

    assert_raise Ecto.ConstraintError, fn ->
      %Skill{learner_id: 0}
      |> Skill.changeset(%{attrs | slug: "ghost"})
      |> Repo.insert()
    end
  end

  test "set_goal rolls back, keeping the previous goal, when a goal-skill insert fails", %{
    scope: scope
  } do
    [a, b] =
      for name <- ["Alpha", "Beta"] do
        Repo.insert!(%Skill{
          name: name,
          slug: String.downcase(name),
          kind: :tool,
          base_hours: 1.0
        })
      end

    {:ok, old} =
      Learners.set_goal(scope, %{
        kind: :project,
        title: "Old goal",
        skills: [%{skill_id: a.id, target_level: 2}]
      })

    Repo.query!("""
    CREATE TRIGGER fail_goal_skill BEFORE INSERT ON goal_skills
    WHEN NEW.skill_id = #{b.id}
    BEGIN SELECT RAISE(ABORT, 'insert refused'); END
    """)

    assert_raise Exqlite.Error, fn ->
      Learners.set_goal(scope, %{
        kind: :role,
        title: "New goal",
        skills: [%{skill_id: a.id, target_level: 3}, %{skill_id: b.id, target_level: 3}]
      })
    end

    assert %{id: id, title: "Old goal"} = Learners.get_goal(scope)
    assert id == old.id
    assert [%{skill_id: skill_id, target_level: 2}] = Learners.list_goal_skills(scope)
    assert skill_id == a.id
  end
end
