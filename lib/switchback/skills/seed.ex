defmodule Switchback.Skills.Seed do
  @moduledoc "Loads the kit's `skills.json` and the authored overlay into the skill graph, idempotently."

  alias Switchback.Repo
  alias Switchback.Skills.{Prerequisite, Skill, Transfer}

  @kit_path Path.expand("../../../skills.json", __DIR__)
  @external_resource @kit_path
  # Embedded at compile time so a release needs no file at the repo root.
  @kit_json File.read!(@kit_path)

  @doc "Reads the kit's skills from `skills.json`."
  def kit_skills!, do: Jason.decode!(@kit_json)

  @templates_path Path.expand("../../../priv/data/goal_templates.json", __DIR__)
  @external_resource @templates_path
  @templates @templates_path |> File.read!() |> Jason.decode!()

  @overlay_path Path.expand("../../../priv/data/skill_overlay.json", __DIR__)
  @external_resource @overlay_path
  @overlay_json File.read!(@overlay_path)

  @doc """
  Reads the goal templates from `priv/data/goal_templates.json`, roles then stacks. A role's
  `:stacks` lists the stack slugs that fit it, recommended first; a stack's is empty. A role's
  `:skills_by_stack` maps a stack slug to the base skills that replace `:skills` in that stack.
  """
  def goal_templates! do
    %{"roles" => roles, "stacks" => stacks} = @templates
    templates(roles, :role) ++ templates(stacks, :stack)
  end

  @doc "Template skill names that match no skill in the kit or the overlay."
  def unresolved_template_skills do
    known =
      MapSet.new(
        Enum.map(kit_skills!(), & &1["name"]) ++ Enum.map(overlay!()["added"], & &1["name"])
      )

    for t <- goal_templates!(),
        s <- Enum.concat([t.skills | Map.values(t.skills_by_stack)]),
        s.skill not in known,
        do: s.skill
  end

  defp templates(rows, kind) do
    for %{"slug" => slug, "name" => name, "skills" => skills} = row <- rows do
      %{
        slug: slug,
        name: name,
        kind: kind,
        stacks: Map.get(row, "stacks", []),
        skills: template_skills(skills),
        skills_by_stack:
          Map.new(Map.get(row, "skills_by_stack", %{}), fn {stack, rows} ->
            {stack, template_skills(rows)}
          end)
      }
    end
  end

  defp template_skills(rows), do: Enum.map(rows, &%{skill: &1["skill"], level: &1["level"]})

  @doc "Reads the authored overlay from `priv/data/skill_overlay.json`."
  def overlay!, do: Jason.decode!(@overlay_json)

  @doc "Upserts every skill, prerequisite and transfer. Running it again changes nothing."
  def run!(kit \\ kit_skills!(), overlay \\ overlay!()) do
    Repo.transact(fn ->
      by_name = upsert_skills(kit, overlay)
      link_parents(kit, overlay, by_name)
      Enum.each(overlay["prerequisites"], &upsert_prerequisite(&1, by_name))
      Enum.each(overlay["transfers"], &upsert_transfer(&1, by_name))
      {:ok, :done}
    end)

    :ok
  end

  defp upsert_skills(kit, overlay) do
    kit_rows =
      Enum.map(kit, fn %{"id" => id, "name" => name} ->
        %{"kind" => kind, "base_hours" => hours} = Map.fetch!(overlay["skills"], name)

        upsert(Repo.get_by(Skill, kit_id: id), %{
          name: name,
          kit_id: id,
          kind: kind,
          base_hours: hours,
          icon: overlay["icons"][name]
        })
      end)

    added_rows =
      Enum.map(overlay["added"], fn %{"name" => name, "kind" => kind, "base_hours" => hours} ->
        attrs = %{
          name: name,
          kind: kind,
          base_hours: hours,
          added_by_us: true,
          icon: overlay["icons"][name]
        }

        upsert(Repo.get_by(Skill, slug: slug(name)), attrs)
      end)

    Map.new(kit_rows ++ added_rows, &{&1.name, &1})
  end

  defp upsert(existing, attrs) do
    attrs = Map.put(attrs, :slug, slug(attrs.name))

    (existing || %Skill{})
    |> Skill.seed_changeset(attrs)
    |> Repo.insert_or_update!()
  end

  defp link_parents(kit, overlay, by_name) do
    by_kit_id = for {_, %Skill{kit_id: id} = s} <- by_name, id, into: %{}, do: {id, s}

    kit_links =
      for %{"id" => id, "parent_id" => parent_id} <- kit,
          parent_id,
          do: {by_kit_id[id], by_kit_id[parent_id]}

    added_links =
      for %{"name" => name, "parent" => parent} <- overlay["added"],
          parent,
          do: {by_name[name], by_name[parent]}

    Enum.each(kit_links ++ added_links, fn {skill, parent} ->
      skill |> Skill.seed_changeset(%{parent_id: parent.id}) |> Repo.update!()
    end)
  end

  defp upsert_prerequisite(
         %{"skill" => skill, "requires" => requires, "strength" => strength},
         by_name
       ) do
    keys = [skill_id: by_name[skill].id, requires_id: by_name[requires].id]
    attrs = Map.new(keys) |> Map.put(:strength, strength)

    (Repo.get_by(Prerequisite, keys) || %Prerequisite{})
    |> Prerequisite.changeset(attrs)
    |> Repo.insert_or_update!()
  end

  defp upsert_transfer(%{"from" => from, "to" => to, "percent" => percent} = row, by_name) do
    keys = [from_id: by_name[from].id, to_id: by_name[to].id]
    attrs = keys |> Map.new() |> Map.merge(%{percent: percent, note: row["note"]})

    (Repo.get_by(Transfer, keys) || %Transfer{})
    |> Transfer.changeset(attrs)
    |> Repo.insert_or_update!()
  end

  defp slug(name) do
    name
    |> String.downcase()
    |> String.replace("+", "-plus")
    |> String.replace("#", "-sharp")
    |> String.replace(~r/[^a-z0-9]+/, "-")
    |> String.trim("-")
  end
end
