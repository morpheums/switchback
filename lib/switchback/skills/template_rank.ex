defmodule Switchback.Skills.TemplateRank do
  @moduledoc "Orders role templates by how much of each the learner already holds. Pure: no Repo, no HTTP."

  @held_from 2

  @doc "How many of the role's skills `held` (skill name to level) has at level 2 or more."
  @spec overlap(map(), %{String.t() => pos_integer()}) :: non_neg_integer()
  def overlap(%{skills: skills}, held),
    do: Enum.count(skills, &(Map.get(held, &1.skill, 0) >= @held_from))

  @doc "The roles, most overlap first; ties and an empty profile keep the order given."
  @spec rank([map()], %{String.t() => pos_integer()}) :: [map()]
  def rank(roles, held), do: Enum.sort_by(roles, &overlap(&1, held), :desc)
end
