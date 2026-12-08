defmodule Switchback.Learners.ProfileSkillsTest do
  use Switchback.DataCase, async: false

  alias Switchback.Learners
  alias Switchback.Learners.{ProfileSkill, Scope}
  alias Switchback.Repo
  alias Switchback.Skills.Skill

  setup do
    {:ok, a} = Learners.create_learner()
    {:ok, b} = Learners.create_learner()

    graph =
      Repo.insert!(%Skill{name: "Elixir", slug: "elixir", kind: :language, base_hours: 10.0})

    custom =
      Repo.insert!(%Skill{
        name: "Mine",
        slug: "mine",
        kind: :tool,
        base_hours: 2.0,
        learner_id: b.id
      })

    %{a: Scope.for_learner(a), b: Scope.for_learner(b), skill: graph, custom: custom}
  end

  test "changesets validate level, years and, on the program path, confidence and source" do
    base = %{skill_id: 1, level: 3}
    assert ProfileSkill.changeset(%ProfileSkill{}, base).valid?
    refute ProfileSkill.changeset(%ProfileSkill{}, %{base | level: 0}).valid?
    refute ProfileSkill.changeset(%ProfileSkill{}, %{base | level: 6}).valid?
    refute ProfileSkill.changeset(%ProfileSkill{}, Map.put(base, :years, -1)).valid?

    refute ProfileSkill.program_changeset(%ProfileSkill{}, Map.put(base, :confidence, 101)).valid?
    refute ProfileSkill.program_changeset(%ProfileSkill{}, Map.put(base, :source, :nope)).valid?
    assert ProfileSkill.program_changeset(%ProfileSkill{}, Map.put(base, :source, :cv)).valid?
  end

  test "the user changeset never casts source, confidence or evidence" do
    changeset =
      ProfileSkill.changeset(%ProfileSkill{}, %{
        skill_id: 1,
        level: 3,
        source: :github,
        confidence: 5,
        evidence: "forged"
      })

    assert changeset.valid?
    refute Map.has_key?(changeset.changes, :source)
    refute Map.has_key?(changeset.changes, :confidence)
    refute Map.has_key?(changeset.changes, :evidence)
  end

  test "a second row for the same learner and skill is a changeset error, not a raise", %{
    a: a,
    skill: skill
  } do
    {:ok, _} = Learners.put_profile_skill(a, %{skill_id: skill.id, level: 2})

    assert {:error, changeset} =
             %ProfileSkill{learner_id: a.learner.id}
             |> ProfileSkill.changeset(%{skill_id: skill.id, level: 3})
             |> Repo.insert()

    assert changeset.errors[:learner_id] || changeset.errors[:skill_id]
  end

  test "has_profile? is true only for a learner with a row", %{a: a, b: b, skill: skill} do
    refute Learners.has_profile?(a)
    {:ok, _} = Learners.put_profile_skill(a, %{skill_id: skill.id, level: 2})

    assert Learners.has_profile?(a)
    refute Learners.has_profile?(b)
  end

  test "manual entry is stored as manual whatever the caller sends", %{a: a, skill: skill} do
    assert {:ok, %ProfileSkill{source: :manual, confidence: 100, evidence: nil}} =
             Learners.put_profile_skill(a, %{
               skill_id: skill.id,
               level: 2,
               source: :github,
               confidence: 3,
               evidence: "forged"
             })
  end

  test "the program path sets source, confidence and evidence", %{a: a, skill: skill} do
    assert {:ok, %ProfileSkill{source: :github, confidence: 70, evidence: "6 repos"}} =
             Learners.record_profile_skill(a, %{
               skill_id: skill.id,
               level: 2,
               source: :github,
               confidence: 70,
               evidence: "6 repos"
             })

    assert {:error, :unknown_skill} =
             Learners.record_profile_skill(a, %{skill_id: 0, level: 2, source: :cv})
  end

  test "put with confirm: true writes the row already confirmed", %{a: a, skill: skill} do
    assert {:ok, %ProfileSkill{confirmed: true}} =
             Learners.put_profile_skill(a, %{skill_id: skill.id, level: 2}, confirm: true)
  end

  test "put with confirm: false turns a confirmed row back into an estimate, and no option leaves it",
       %{
         a: a,
         skill: skill
       } do
    {:ok, _} = Learners.put_profile_skill(a, %{skill_id: skill.id, level: 2}, confirm: true)

    assert {:ok, %ProfileSkill{level: 3, confirmed: true}} =
             Learners.put_profile_skill(a, %{skill_id: skill.id, level: 3})

    assert {:ok, %ProfileSkill{level: 4, confirmed: false}} =
             Learners.put_profile_skill(a, %{skill_id: skill.id, level: 4}, confirm: false)
  end

  test "learner_id is never cast" do
    changeset = ProfileSkill.changeset(%ProfileSkill{}, %{skill_id: 1, level: 3, learner_id: 99})
    assert Ecto.Changeset.get_field(changeset, :learner_id) == nil
  end

  test "put inserts then updates one row per skill", %{a: a, skill: skill} do
    assert {:ok, %ProfileSkill{level: 2, confirmed: false}} =
             Learners.put_profile_skill(a, %{skill_id: skill.id, level: 2})

    assert {:ok, %ProfileSkill{level: 4}} =
             Learners.put_profile_skill(a, %{skill_id: skill.id, level: 4})

    assert [%ProfileSkill{level: 4}] = Learners.list_profile(a)
  end

  test "put rejects invalid input and unknown skills", %{a: a, skill: skill} do
    assert {:error, %Ecto.Changeset{}} =
             Learners.put_profile_skill(a, %{skill_id: skill.id, level: 9})

    assert {:error, :unknown_skill} = Learners.put_profile_skill(a, %{skill_id: 0, level: 2})
    assert {:error, :unknown_skill} = Learners.put_profile_skill(a, %{level: 2})
  end

  test "another learner's custom skill is not accepted", %{a: a, b: b, custom: custom} do
    assert {:error, :unknown_skill} =
             Learners.put_profile_skill(a, %{skill_id: custom.id, level: 2})

    assert {:ok, _} = Learners.put_profile_skill(b, %{skill_id: custom.id, level: 2})
  end

  test "scope isolation: A cannot read or change B's rows", %{a: a, b: b, skill: skill} do
    {:ok, row} = Learners.put_profile_skill(b, %{skill_id: skill.id, level: 3})

    assert Learners.list_profile(a) == []
    assert {:error, :not_found} = Learners.remove_profile_skill(a, skill.id)
    assert {:error, :not_found} = Learners.confirm_profile_skill(a, skill.id)
    assert Learners.confirm_all(a) == 0
    assert [%ProfileSkill{confirmed: false}] = Learners.list_profile(b)
    assert Repo.get!(ProfileSkill, row.id).level == 3
  end

  test "fetch_profile_skill/2 returns the scope's own row with its skill, not another's", %{
    a: a,
    b: b,
    skill: skill
  } do
    {:ok, _} = Learners.put_profile_skill(b, %{skill_id: skill.id, level: 3})

    assert {:ok, %ProfileSkill{level: 3, skill: %Skill{name: "Elixir"}}} =
             Learners.fetch_profile_skill(b, skill.id)

    assert {:error, :not_found} = Learners.fetch_profile_skill(a, skill.id)
  end

  test "confirm one and confirm all clear the inferred mark", %{a: a, skill: skill} do
    other = Repo.insert!(%Skill{name: "Rust", slug: "rust", kind: :language, base_hours: 10.0})
    {:ok, _} = Learners.put_profile_skill(a, %{skill_id: skill.id, level: 2})
    {:ok, _} = Learners.put_profile_skill(a, %{skill_id: other.id, level: 2})

    assert {:ok, %ProfileSkill{confirmed: true}} = Learners.confirm_profile_skill(a, skill.id)
    assert Learners.confirm_all(a) == 1
    assert Enum.all?(Learners.list_profile(a), & &1.confirmed)
  end

  test "revert puts back every field of an earlier row, and only on the scope's own row", %{
    a: a,
    b: b,
    skill: skill
  } do
    {:ok, before} =
      Learners.record_profile_skill(a, %{
        skill_id: skill.id,
        level: 3,
        years: 2.0,
        last_used_on: ~D[2025-03-01],
        source: :github,
        confidence: 60,
        evidence: "6 repos use it"
      })

    {:ok, _} =
      Learners.put_profile_skill(
        a,
        %{skill_id: skill.id, level: 5, years: 9.0, last_used_on: ~D[2026-01-01]},
        confirm: true
      )

    {:ok, theirs} = Learners.put_profile_skill(b, %{skill_id: skill.id, level: 1})

    assert {:error, :not_found} = Learners.revert_profile_skill(b, before)
    assert {:error, :not_found} = Learners.revert_profile_skill(a, theirs)
    assert [%ProfileSkill{level: 1, confirmed: false}] = Learners.list_profile(b)

    assert {:ok, _} = Learners.revert_profile_skill(a, before)
    fields = [:level, :years, :last_used_on, :source, :confidence, :evidence, :confirmed]
    assert Map.take(Repo.get!(ProfileSkill, before.id), fields) == Map.take(before, fields)
  end

  test "remove deletes the row", %{a: a, skill: skill} do
    {:ok, _} = Learners.put_profile_skill(a, %{skill_id: skill.id, level: 2})
    assert {:ok, %ProfileSkill{}} = Learners.remove_profile_skill(a, skill.id)
    assert Learners.list_profile(a) == []
  end
end
