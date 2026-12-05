defmodule Switchback.Skills.SchemasTest do
  use Switchback.DataCase, async: false

  alias Switchback.Skills.{Prerequisite, Skill, Transfer}

  @skill %{name: "Elixir", slug: "elixir", kind: :language, base_hours: 40}

  defp skill!(attrs \\ %{}) do
    attrs = Map.merge(@skill, Map.new(attrs))
    %Skill{} |> Skill.changeset(attrs) |> Repo.insert!()
  end

  describe "Skill.changeset/2" do
    test "accepts valid input and lowercases the slug" do
      cs = Skill.changeset(%Skill{}, %{@skill | slug: "Elixir"})
      assert cs.valid?
      assert get_change(cs, :slug) == "elixir"
    end

    test "requires name, slug, kind and base_hours" do
      errors = errors_on(Skill.changeset(%Skill{}, %{}))
      for f <- [:name, :slug, :kind, :base_hours], do: assert("can't be blank" in errors[f])
    end

    test "rejects bad kind, slug format and hours" do
      cs = Skill.changeset(%Skill{}, %{@skill | kind: :nope, slug: "has space", base_hours: 0})
      errors = errors_on(cs)
      assert errors.kind == ["is invalid"]
      assert errors.slug != []
      assert errors.base_hours != []
      refute Skill.changeset(%Skill{}, %{@skill | base_hours: 501}).valid?
    end

    test "unique slug is enforced by the index and surfaces as an error" do
      skill!()

      assert {:error, cs} =
               %Skill{} |> Skill.changeset(%{@skill | name: "Other"}) |> Repo.insert()

      assert "has already been taken" in errors_on(cs).slug
    end

    test "slug uniqueness ignores case because the slug is lowercased" do
      skill!()
      cs = Skill.changeset(%Skill{}, %{@skill | slug: "ELIXIR"})
      assert {:error, cs} = Repo.insert(cs)
      assert errors_on(cs).slug != []
    end

    test "kit_id is unique but may be absent on many skills" do
      skill!(kit_id: 7)
      skill!(slug: "a")
      skill!(slug: "b")
      cs = Skill.changeset(%Skill{}, %{@skill | slug: "c"} |> Map.put(:kit_id, 7))
      assert {:error, cs} = Repo.insert(cs)
      assert "has already been taken" in errors_on(cs).kit_id
    end

    test "SQLite reports a missing parent as a raised constraint error, not a changeset error" do
      cs = Skill.changeset(%Skill{}, Map.put(@skill, :parent_id, 9_999))
      assert_raise Ecto.ConstraintError, fn -> Repo.insert(cs) end
    end
  end

  describe "Prerequisite.changeset/2" do
    test "accepts valid input" do
      a = skill!()
      b = skill!(slug: "phoenix", name: "Phoenix")

      cs =
        Prerequisite.changeset(%Prerequisite{}, %{
          skill_id: b.id,
          requires_id: a.id,
          strength: :hard
        })

      assert {:ok, %{strength: :hard}} = Repo.insert(cs)
    end

    test "requires every field and a known strength" do
      errors = errors_on(Prerequisite.changeset(%Prerequisite{}, %{}))
      for f <- [:skill_id, :requires_id, :strength], do: assert("can't be blank" in errors[f])

      cs =
        Prerequisite.changeset(%Prerequisite{}, %{skill_id: 1, requires_id: 2, strength: :soft})

      assert errors_on(cs).strength == ["is invalid"]
    end

    test "rejects a skill requiring itself" do
      cs =
        Prerequisite.changeset(%Prerequisite{}, %{skill_id: 1, requires_id: 1, strength: :hard})

      assert "cannot be the skill itself" in errors_on(cs).requires_id
    end

    test "rejects a duplicate pair" do
      a = skill!()
      b = skill!(slug: "phoenix")
      attrs = %{skill_id: b.id, requires_id: a.id, strength: :hard}
      Repo.insert!(Prerequisite.changeset(%Prerequisite{}, attrs))
      assert {:error, cs} = Repo.insert(Prerequisite.changeset(%Prerequisite{}, attrs))
      assert errors_on(cs) != %{}
    end
  end

  describe "Transfer.changeset/2" do
    test "accepts valid input at both bounds" do
      a = skill!()
      b = skill!(slug: "erlang")
      c = skill!(slug: "rust")

      for {to, pct} <- [{b, 1}, {c, 90}] do
        cs =
          Transfer.changeset(%Transfer{}, %{from_id: a.id, to_id: to.id, percent: pct, note: "n"})

        assert {:ok, %{percent: ^pct}} = Repo.insert(cs)
      end
    end

    test "requires from, to and percent" do
      errors = errors_on(Transfer.changeset(%Transfer{}, %{}))
      for f <- [:from_id, :to_id, :percent], do: assert("can't be blank" in errors[f])
    end

    test "percent must be within 1..90" do
      for pct <- [0, 91, -5] do
        cs = Transfer.changeset(%Transfer{}, %{from_id: 1, to_id: 2, percent: pct})
        assert errors_on(cs).percent != []
      end
    end

    test "rejects a transfer from a skill to itself" do
      cs = Transfer.changeset(%Transfer{}, %{from_id: 1, to_id: 1, percent: 50})
      assert "cannot be the skill itself" in errors_on(cs).to_id
    end

    test "rejects a duplicate pair" do
      a = skill!()
      b = skill!(slug: "erlang")
      attrs = %{from_id: a.id, to_id: b.id, percent: 40}
      Repo.insert!(Transfer.changeset(%Transfer{}, attrs))
      assert {:error, cs} = Repo.insert(Transfer.changeset(%Transfer{}, attrs))
      assert errors_on(cs) != %{}
    end
  end
end
