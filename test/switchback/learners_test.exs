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

  test "the changeset rejects bad minutes and weekdays" do
    changeset = Learner.changeset(%Learner{}, %{minutes_per_day: 0, weekdays: [8]})
    refute changeset.valid?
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
             %Skill{} |> Skill.changeset(Map.put(attrs, :learner_id, learner.id)) |> Repo.insert()

    assert_raise Ecto.ConstraintError, fn ->
      %Skill{}
      |> Skill.changeset(%{attrs | slug: "ghost"} |> Map.put(:learner_id, 0))
      |> Repo.insert()
    end
  end
end
