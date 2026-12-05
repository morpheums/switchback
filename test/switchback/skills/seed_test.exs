defmodule Switchback.Skills.SeedTest do
  use Switchback.DataCase, async: false

  alias Switchback.Skills.{Prerequisite, Seed, Skill, Transfer}

  test "every name in the overlay resolves to a skill" do
    overlay = Seed.overlay!()

    known =
      MapSet.new(
        Enum.map(Seed.kit_skills!(), & &1["name"]) ++ Enum.map(overlay["added"], & &1["name"])
      )

    referenced =
      Map.keys(overlay["skills"]) ++
        Enum.flat_map(overlay["added"], &List.wrap(&1["parent"])) ++
        Enum.flat_map(overlay["prerequisites"], &[&1["skill"], &1["requires"]]) ++
        Enum.flat_map(overlay["transfers"], &[&1["from"], &1["to"]])

    assert Enum.reject(referenced, &(&1 in known)) == []

    assert Enum.sort(Map.keys(overlay["skills"])) ==
             Enum.sort(Enum.map(Seed.kit_skills!(), & &1["name"]))
  end

  test "seeding stores kit skills, added skills and the authored pairs" do
    Seed.run!()

    assert Repo.aggregate(Skill, :count) == 110
    assert Repo.aggregate(from(s in Skill, where: s.added_by_us), :count) == 10
    assert Repo.aggregate(from(s in Skill, where: not is_nil(s.kit_id)), :count) == 100
    overlay = Seed.overlay!()
    assert Repo.aggregate(Prerequisite, :count) == length(overlay["prerequisites"])
    assert length(overlay["prerequisites"]) == 53
    assert Repo.aggregate(Transfer, :count) == length(overlay["transfers"])
    assert length(overlay["transfers"]) == 41

    phoenix = Repo.get_by!(Skill, name: "Phoenix")
    assert Repo.get!(Skill, phoenix.parent_id).name == "Elixir"
    typescript = Repo.get_by!(Skill, name: "TypeScript")
    assert Repo.get!(Skill, typescript.parent_id).name == "JavaScript"
  end

  test "running the seed twice changes no row counts" do
    Seed.run!()
    counts = counts()
    Seed.run!()
    assert counts() == counts
  end

  test "the hard-prerequisite graph is acyclic" do
    Seed.run!()

    edges =
      Repo.all(
        from p in Prerequisite, where: p.strength == :hard, select: {p.skill_id, p.requires_id}
      )

    assert acyclic?(edges)
  end

  test "the acyclic check catches a cycle" do
    refute acyclic?([{1, 2}, {2, 3}, {3, 1}])
  end

  defp counts do
    Enum.map([Skill, Prerequisite, Transfer], &Repo.aggregate(&1, :count))
  end

  defp acyclic?(edges) do
    nodes = edges |> Enum.flat_map(&Tuple.to_list/1) |> Enum.uniq()
    peel(nodes, edges)
  end

  defp peel([], _edges), do: true

  defp peel(nodes, edges) do
    free = Enum.filter(nodes, fn n -> not Enum.any?(edges, fn {from, _} -> from == n end) end)

    if free == [] do
      false
    else
      peel(nodes -- free, Enum.reject(edges, fn {_, to} -> to in free end))
    end
  end
end
