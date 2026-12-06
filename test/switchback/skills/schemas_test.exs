defmodule Switchback.Skills.SchemasTest do
  use Switchback.DataCase, async: false

  alias Switchback.Skills.{Prerequisite, Skill, Transfer}

  @skill %{name: "Elixir", slug: "elixir", kind: :language, base_hours: 40}

  defp skill!(attrs \\ %{}) do
    given = Map.new(attrs)
    attrs = Map.merge(@skill, given)
    attrs = if Map.has_key?(given, :name), do: attrs, else: %{attrs | name: attrs.slug}
    %Skill{} |> Skill.seed_changeset(attrs) |> Repo.insert!()
  end

  describe "Skill.changeset/2" do
    test "rejects bad kind, slug format and hours" do
      cs = Skill.changeset(%Skill{}, %{@skill | kind: :nope, slug: "has space", base_hours: 0})
      errors = errors_on(cs)
      assert errors.kind == ["is invalid"]
      assert errors.slug != []
      assert errors.base_hours != []
      refute Skill.changeset(%Skill{}, %{@skill | base_hours: 501}).valid?
    end

    test "a second shared skill with a taken name surfaces as a name error, not a raise" do
      skill!(name: "Elixir")

      assert {:error, cs} =
               %Skill{} |> Skill.changeset(%{@skill | slug: "elixir-two"}) |> Repo.insert()

      assert "has already been taken" in errors_on(cs).name
    end

    test "a taken slug, in any case, surfaces as a slug error" do
      skill!()
      cs = Skill.changeset(%Skill{}, %{@skill | slug: "ELIXIR", name: "Elixir Two"})
      assert {:error, cs} = Repo.insert(cs)
      assert "has already been taken" in errors_on(cs).slug
    end

    test "params cannot set learner_id, kit_id, added_by_us, parent_id or icon" do
      attrs =
        Map.merge(@skill, %{
          learner_id: 5,
          kit_id: 9,
          added_by_us: true,
          parent_id: 3,
          icon: "react"
        })

      cs = Skill.changeset(%Skill{}, attrs)
      assert cs.valid?

      for f <- [:learner_id, :kit_id, :added_by_us, :parent_id, :icon],
          do: refute(Map.has_key?(cs.changes, f))
    end

  end

  describe "Prerequisite.changeset/2" do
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
      assert "has already been taken" in errors_on(cs).skill_id
    end
  end

  describe "Transfer.changeset/2" do
    test "percent is 1 to 90" do
      a = skill!()
      b = skill!(slug: "erlang")
      c = skill!(slug: "rust")

      for {to, pct} <- [{b, 1}, {c, 90}] do
        cs =
          Transfer.changeset(%Transfer{}, %{from_id: a.id, to_id: to.id, percent: pct, note: "n"})

        assert {:ok, %{percent: ^pct}} = Repo.insert(cs)
      end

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
      assert "has already been taken" in errors_on(cs).from_id
    end
  end
end
