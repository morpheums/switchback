defmodule Switchback.Learners.SkipChecksTest do
  use Switchback.DataCase, async: false

  alias Switchback.Learners
  alias Switchback.Learners.{Scope, SkipCheck}
  alias Switchback.Repo
  alias Switchback.Skills.Skill

  setup do
    {:ok, a} = Learners.create_learner()
    {:ok, b} = Learners.create_learner()
    ecto = Repo.insert!(%Skill{name: "Ecto", slug: "ecto", kind: :framework, base_hours: 10.0})

    theirs =
      Repo.insert!(%Skill{
        name: "Theirs",
        slug: "theirs",
        kind: :tool,
        base_hours: 2.0,
        learner_id: b.id
      })

    %{a: Scope.for_learner(a), b: Scope.for_learner(b), ecto: ecto, theirs: theirs}
  end

  defp attrs(skill, extra \\ %{}) do
    Map.merge(
      %{
        skill_id: skill.id,
        source: :coach,
        verdict: :shown,
        question: "What if the email is taken?",
        answer: "it returns an error",
        reason: "Names the changeset error."
      },
      extra
    )
  end

  test "a check is recorded, listed and cleared for the scope's learner", %{a: a, ecto: ecto} do
    assert {:ok, %SkipCheck{verdict: :shown, source: :coach}} =
             Learners.record_skip_check(a, attrs(ecto))

    assert [%SkipCheck{skill_id: id}] = Learners.list_skip_checks(a)
    assert id == ecto.id

    assert {:ok, %SkipCheck{skill_id: ^id} = cleared} = Learners.clear_skip_check(a, ecto.id)
    assert Learners.list_skip_checks(a) == []
    assert {:error, :not_found} = Learners.clear_skip_check(a, ecto.id)

    assert {:ok, _} = Learners.restore_skip_check(a, cleared)

    assert [%SkipCheck{verdict: :shown, answer: "it returns an error"}] =
             Learners.list_skip_checks(a)
  end

  test "restoring a check whose skill was deleted fails with an error, not a raise", %{
    a: a,
    theirs: _
  } do
    gone =
      Repo.insert!(%Skill{
        name: "Gone",
        slug: "gone",
        kind: :tool,
        base_hours: 1.0,
        learner_id: a.learner.id
      })

    {:ok, _} = Learners.record_skip_check(a, attrs(gone))
    {:ok, cleared} = Learners.clear_skip_check(a, gone.id)
    Repo.delete!(gone)

    assert {:error, :unknown_skill} = Learners.restore_skip_check(a, cleared)
    assert Learners.list_skip_checks(a) == []
  end

  test "a second check for the same skill replaces the first", %{a: a, ecto: ecto} do
    {:ok, _} = Learners.record_skip_check(a, attrs(ecto))

    {:ok, _} =
      Learners.record_skip_check(a, attrs(ecto, %{verdict: :not_shown, source: :editor}))

    assert [%SkipCheck{verdict: :not_shown, source: :editor}] = Learners.list_skip_checks(a)
  end

  test "an unknown or invisible skill inserts nothing", %{a: a, theirs: theirs} do
    assert {:error, :unknown_skill} = Learners.record_skip_check(a, attrs(theirs))
    assert {:error, :unknown_skill} = Learners.record_skip_check(a, attrs(%{id: 999_999}))
    assert Learners.list_skip_checks(a) == []
  end

  test "an unknown source is its own error, not an unknown skill", %{a: a, ecto: ecto} do
    assert {:error, :unknown_source} =
             Learners.record_skip_check(a, attrs(ecto, %{source: :guess}))

    assert Learners.list_skip_checks(a) == []
  end

  test "another learner's scope cannot list or clear the row", %{a: a, b: b, ecto: ecto} do
    {:ok, _} = Learners.record_skip_check(a, attrs(ecto))
    assert Learners.list_skip_checks(b) == []
    assert {:error, :not_found} = Learners.clear_skip_check(b, ecto.id)
    assert [_] = Learners.list_skip_checks(a)
  end

  test "source and ids in string-keyed params are not cast", %{a: a, ecto: ecto} do
    params = %{
      "skill_id" => ecto.id,
      "source" => "editor",
      "learner_id" => 0,
      "verdict" => "partly",
      "question" => "q",
      "answer" => "a",
      "reason" => "r"
    }

    assert {:ok, %SkipCheck{source: :coach, verdict: :partly, learner_id: id}} =
             Learners.record_skip_check(a, Map.put(params, :skill_id, ecto.id))

    assert id == a.learner.id
  end

  test "the changeset validates verdict and lengths" do
    ok = %{verdict: :shown, question: "q", answer: "a", reason: "r"}
    assert SkipCheck.changeset(%SkipCheck{}, ok).valid?
    refute SkipCheck.changeset(%SkipCheck{}, %{ok | verdict: :maybe}).valid?
    refute SkipCheck.changeset(%SkipCheck{}, %{ok | question: String.duplicate("x", 501)}).valid?
    refute SkipCheck.changeset(%SkipCheck{}, %{ok | answer: String.duplicate("x", 501)}).valid?
    refute SkipCheck.changeset(%SkipCheck{}, %{ok | reason: String.duplicate("x", 301)}).valid?
    refute SkipCheck.changeset(%SkipCheck{}, Map.delete(ok, :answer)).valid?
  end
end
