defmodule Switchback.Skills do
  @moduledoc "Public API for the skill graph, search and goal templates."

  import Ecto.Query

  alias Switchback.Learners.Scope
  alias Switchback.Repo
  alias Switchback.Skills.{Graph, Prerequisite, Rubric, Seed, Skill, Transfer}
  alias Switchback.Tiers

  @default_limit 20

  @doc "Fetches a kit or added skill by exact name, or nil."
  @spec get_by_name(String.t()) :: Skill.t() | nil
  def get_by_name(name),
    do: Repo.one(from s in Skill, where: s.name == ^name and is_nil(s.learner_id))

  @doc "Shared skills by exact name, as a map from name to skill."
  @spec by_names([String.t()]) :: %{String.t() => Skill.t()}
  def by_names(names) do
    Repo.all(from s in Skill, where: s.name in ^names and is_nil(s.learner_id))
    |> Map.new(&{&1.name, &1})
  end

  @doc """
  Case-insensitive substring search over the skill names the scope can see, at most `limit`
  results: the shared skills, plus the learner's own custom skills. A nil scope sees only shared.
  """
  @spec search(Scope.t() | nil, String.t(), pos_integer()) :: [Skill.t()]
  def search(scope, term, limit \\ @default_limit)
      when (is_nil(scope) or is_struct(scope, Scope)) and is_binary(term) and limit > 0 do
    case String.trim(term) do
      "" ->
        []

      trimmed ->
        pattern = "%" <> escape_like(String.downcase(trimmed)) <> "%"

        Repo.all(
          from s in visible_skills(scope),
            where: fragment("lower(?) LIKE ? ESCAPE '\\'", s.name, ^pattern),
            order_by: [asc: fragment("length(?)", s.name), asc: s.name],
            limit: ^limit
        )
    end
  end

  @doc """
  Loads the graph as a plain struct.

  With a learner scope it holds the shared skills plus that learner's custom skills; with nil
  only the shared ones. Edges that touch another learner's custom skill are left out.
  """
  @spec graph(Scope.t() | nil) :: Graph.t()
  def graph(scope) when is_nil(scope) or is_struct(scope, Scope) do
    skills = Repo.all(visible_skills(scope))
    ids = visible_skills(scope) |> select([s], s.id)

    prerequisites =
      Repo.all(
        from p in Prerequisite,
          where: p.skill_id in subquery(ids) and p.requires_id in subquery(ids)
      )

    transfers =
      Repo.all(from t in Transfer, where: t.from_id in subquery(ids) and t.to_id in subquery(ids))

    %Graph{
      skills: Map.new(skills, &{&1.id, &1}),
      hard: requires_by_skill(prerequisites, :hard),
      recommended: requires_by_skill(prerequisites, :recommended),
      transfers: transfers,
      parents: for(%Skill{parent_id: pid} = s <- skills, pid, into: %{}, do: {s.id, pid})
    }
  end

  @doc "Icon, kind and custom flag for the visible skills among `ids`, keyed by id."
  @spec icon_refs(Scope.t() | nil, [pos_integer()]) :: %{pos_integer() => map()}
  def icon_refs(scope, ids) do
    from(s in visible_skills(scope), where: s.id in ^ids)
    |> Repo.all()
    |> Map.new(&{&1.id, %{icon: &1.icon, kind: &1.kind, custom?: &1.learner_id != nil}})
  end

  @doc "The learner's own custom skills, oldest first."
  @spec list_custom_skills(Scope.t()) :: [struct()]
  def list_custom_skills(%Scope{learner: %{id: learner_id}}),
    do: Repo.all(from s in Skill, where: s.learner_id == ^learner_id, order_by: s.id)

  @doc "A skill the scope's learner can see: a shared one or their own custom skill."
  @spec fetch_skill(Scope.t(), term()) :: {:ok, struct()} | {:error, :not_found}
  def fetch_skill(%Scope{} = scope, id) when is_integer(id) do
    case Repo.one(from s in visible_skills(scope), where: s.id == ^id) do
      nil -> {:error, :not_found}
      skill -> {:ok, skill}
    end
  end

  def fetch_skill(%Scope{}, _id), do: {:error, :not_found}

  @doc "Whether the scope's learner can see the skill: a shared one or their own custom skill."
  @spec visible?(Scope.t(), term()) :: boolean()
  def visible?(%Scope{} = scope, id) when is_integer(id),
    do: Repo.exists?(from s in visible_skills(scope), where: s.id == ^id)

  def visible?(%Scope{}, _id), do: false

  @doc "The ids among `ids` that `visible?/2` accepts, in one query; anything not an integer is left out."
  @spec visible_ids(Scope.t(), [term()]) :: MapSet.t(pos_integer())
  def visible_ids(%Scope{} = scope, ids) when is_list(ids) do
    ids = Enum.filter(ids, &is_integer/1)

    from(s in visible_skills(scope), where: s.id in ^ids, select: s.id)
    |> Repo.all()
    |> MapSet.new()
  end

  @doc """
  Creates a custom skill for the scope's learner; ownership is set here, never cast.

  `:prerequisites` is a list of skill ids the learner can see, stored as hard prerequisites.
  """
  @spec create_custom_skill(Scope.t(), map()) ::
          {:ok, struct()} | {:error, Ecto.Changeset.t() | :unknown_prerequisite}
  def create_custom_skill(%Scope{} = scope, attrs) when is_map(attrs) do
    {required, attrs} = Map.pop(attrs, :prerequisites, [])
    changeset = change_custom_skill(scope, attrs)

    Repo.transact(fn ->
      with {:ok, skill} <- Repo.insert(changeset),
           :ok <- add_prerequisites(scope, skill, Enum.uniq(required)) do
        {:ok, skill}
      end
    end)
  end

  @doc "The changeset a custom-skill form validates against; nothing is written."
  @spec change_custom_skill(Scope.t(), map()) :: Ecto.Changeset.t()
  def change_custom_skill(%Scope{learner: %{id: learner_id}}, attrs) when is_map(attrs) do
    Skill.custom_changeset(%Skill{learner_id: learner_id}, attrs, custom_slug(learner_id, attrs))
  end

  defp custom_slug(learner_id, attrs) do
    name = Map.get(attrs, :name) || Map.get(attrs, "name") || ""
    "mine-#{learner_id}-#{slugify(to_string(name))}"
  end

  @doc "The 1 to 5 level rubric: name, years, depth and recency per level, lowest first."
  @spec level_rubric() :: [Rubric.level()]
  defdelegate level_rubric, to: Rubric, as: :levels

  @doc "The level names, lowest first."
  @spec level_names() :: [String.t()]
  defdelegate level_names, to: Rubric, as: :names

  @doc "The line under the rubric: years are one input, never the whole score."
  @spec level_rubric_note() :: String.t()
  defdelegate level_rubric_note, to: Rubric, as: :note

  defp add_prerequisites(scope, skill, required) do
    visible = visible_ids(scope, required)

    if Enum.all?(required, &MapSet.member?(visible, &1)) do
      Enum.each(required, fn id ->
        Repo.insert!(%Prerequisite{skill_id: skill.id, requires_id: id, strength: :hard})
      end)
    else
      {:error, :unknown_prerequisite}
    end
  end

  defp slugify(name) do
    name |> String.downcase() |> String.replace(~r/[^a-z0-9]+/, "-") |> String.trim("-")
  end

  defp visible_skills(%Scope{learner: %{id: learner_id}}),
    do: from(s in Skill, where: is_nil(s.learner_id) or s.learner_id == ^learner_id)

  defp visible_skills(nil), do: from(s in Skill, where: is_nil(s.learner_id))

  @doc "All goal templates: roles first, then one per stack."
  @spec list_templates() :: [map()]
  def list_templates, do: Seed.goal_templates!()

  @doc "A goal template by slug, or nil."
  @spec get_template(String.t()) :: map() | nil
  def get_template(slug), do: Enum.find(list_templates(), &(&1.slug == slug))

  @doc "The stack templates that fit a role, recommended first; empty for any other slug."
  @spec role_stacks(String.t()) :: [map()]
  def role_stacks(role_slug) do
    by_slug = Map.new(list_templates(), &{&1.slug, &1})

    case by_slug[role_slug] do
      %{kind: :role, stacks: slugs} ->
        slugs |> Enum.map(&by_slug[&1]) |> Enum.filter(&match?(%{kind: :stack}, &1))

      _ ->
        []
    end
  end

  @doc "Splits stack templates into `{languages, frameworks}`: a framework is a stack whose first skill is one."
  @spec stack_groups([map()]) :: {[map()], [map()]}
  def stack_groups(stacks) do
    overlay = Seed.overlay!()
    shared = Map.new(overlay["skills"], fn {name, row} -> {name, row["kind"]} end)
    kinds = Enum.into(overlay["added"], shared, &{&1["name"], &1["kind"]})

    Enum.split_with(stacks, fn %{skills: [%{skill: first} | _]} -> kinds[first] != "framework" end)
  end

  @doc """
  The template parts a goal was built from, the stack first: `%{key:, title:, names:}`.
  Empty for a goal with no template.
  """
  @spec goal_parts(String.t() | nil) :: [map()]
  def goal_parts(nil), do: []

  def goal_parts(template_key) do
    template_key
    |> String.split("+")
    |> Enum.map(&get_template/1)
    |> Enum.reject(&is_nil/1)
    |> in_stack()
    |> Enum.map(&goal_part/1)
    |> Enum.sort_by(&(&1.key != :stack))
  end

  defp in_stack([%{kind: :role} = role, %{kind: :stack} = stack]),
    do: [role_in_stack(role, stack.slug), stack]

  defp in_stack(templates), do: templates

  defp goal_part(%{kind: :stack} = template),
    do: %{
      key: :stack,
      title: "From the #{Tiers.target_name(template.name)} stack",
      names: names(template)
    }

  defp goal_part(template),
    do: %{key: :role, title: "From the #{template.name} role", names: names(template)}

  defp names(template), do: Enum.map(template.skills, & &1.skill)

  @doc "A role template combined with one of its own stacks, or nil for any other pair."
  @spec get_template(String.t(), String.t()) :: map() | nil
  def get_template(role_slug, stack_slug) do
    case Enum.find(role_stacks(role_slug), &(&1.slug == stack_slug)) do
      nil -> nil
      stack -> combine_templates(role_in_stack(get_template(role_slug), stack_slug), stack)
    end
  end

  @doc "A role template with the base skills it takes in a stack: its `:skills_by_stack` entry, else its own."
  @spec role_in_stack(map(), String.t()) :: map()
  def role_in_stack(%{kind: :role, skills_by_stack: by_stack} = role, stack_slug),
    do: %{role | skills: Map.get(by_stack, stack_slug, role.skills)}

  @doc """
  A role goal in a stack, such as "Backend engineer · Elixir": the role's skills plus the stack's,
  each once, at the higher of the two target levels.
  """
  @spec combine_templates(map(), map()) :: map()
  def combine_templates(%{kind: :role} = role, %{kind: :stack} = stack) do
    levels =
      Enum.reduce(role.skills ++ stack.skills, %{}, fn %{skill: name, level: level}, acc ->
        Map.update(acc, name, level, &max(&1, level))
      end)

    names = Enum.uniq(Enum.map(role.skills ++ stack.skills, & &1.skill))

    %{
      slug: role.slug <> "+" <> stack.slug,
      name: role.name <> " · " <> Tiers.target_name(stack.name),
      kind: :role,
      role: role.slug,
      stack: stack.slug,
      target_stack: stack.name,
      skills: Enum.map(names, &%{skill: &1, level: Map.fetch!(levels, &1)})
    }
  end

  defp requires_by_skill(prerequisites, strength) do
    for %Prerequisite{strength: ^strength} = p <- prerequisites,
        reduce: %{} do
      acc -> Map.update(acc, p.skill_id, [p.requires_id], &[p.requires_id | &1])
    end
  end

  defp escape_like(text), do: String.replace(text, ["\\", "%", "_"], &("\\" <> &1))
end
