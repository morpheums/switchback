defmodule Switchback.Skills do
  @moduledoc "Public API for the skill graph, search and goal templates."

  import Ecto.Query

  alias Switchback.Repo
  alias Switchback.Skills.{Graph, Prerequisite, Seed, Skill, Transfer}

  @default_limit 20

  @doc "Fetches a skill by id, raising when it does not exist."
  def get_skill!(id), do: Repo.get!(Skill, id)

  @doc "Fetches a kit or added skill by exact name, or nil."
  def get_by_name(name),
    do: Repo.one(from s in Skill, where: s.name == ^name and is_nil(s.learner_id))

  @doc "Case-insensitive substring search over shared skill names, at most `limit` results."
  def search(term, limit \\ @default_limit) when is_binary(term) and limit > 0 do
    case String.trim(term) do
      "" ->
        []

      trimmed ->
        pattern = "%" <> escape_like(String.downcase(trimmed)) <> "%"

        Repo.all(
          from s in Skill,
            where: is_nil(s.learner_id),
            where: fragment("lower(?) LIKE ? ESCAPE '\\'", s.name, ^pattern),
            order_by: [asc: fragment("length(?)", s.name), asc: s.name],
            limit: ^limit
        )
    end
  end

  @doc """
  Loads the graph as a plain struct.

  The argument is a learner scope or nil. Until `%Scope{}` exists only nil is accepted
  and the graph holds the shared skills; a later task adds one learner's custom skills.
  """
  @spec graph(nil) :: Graph.t()
  def graph(nil) do
    skills = Repo.all(from s in Skill, where: is_nil(s.learner_id))
    prerequisites = Repo.all(Prerequisite)

    %Graph{
      skills: Map.new(skills, &{&1.id, &1}),
      hard: requires_by_skill(prerequisites, :hard),
      recommended: requires_by_skill(prerequisites, :recommended),
      transfers: Repo.all(Transfer),
      parents: for(%Skill{parent_id: pid} = s <- skills, pid, into: %{}, do: {s.id, pid})
    }
  end

  @doc "All goal templates: roles first, then one per stack."
  def list_templates, do: Seed.goal_templates!()

  @doc "A goal template by slug, or nil."
  def get_template(slug), do: Enum.find(list_templates(), &(&1.slug == slug))

  defp requires_by_skill(prerequisites, strength) do
    for %Prerequisite{strength: ^strength} = p <- prerequisites,
        reduce: %{} do
      acc -> Map.update(acc, p.skill_id, [p.requires_id], &[p.requires_id | &1])
    end
  end

  defp escape_like(text), do: String.replace(text, ["\\", "%", "_"], &("\\" <> &1))
end
