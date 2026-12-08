defmodule Switchback.Skills.Prerequisite do
  @moduledoc "Skill `skill_id` needs skill `requires_id` first, either hard or recommended."

  use Ecto.Schema
  import Ecto.Changeset

  schema "prerequisites" do
    field :strength, Ecto.Enum, values: [:hard, :recommended]

    belongs_to :skill, Switchback.Skills.Skill
    belongs_to :requires, Switchback.Skills.Skill
  end

  @doc false
  def changeset(prerequisite, attrs) do
    prerequisite
    |> cast(attrs, [:skill_id, :requires_id, :strength])
    |> validate_required([:skill_id, :requires_id, :strength])
    |> validate_not_self()
    |> unique_constraint([:skill_id, :requires_id])
  end

  defp validate_not_self(changeset) do
    skill_id = get_field(changeset, :skill_id)

    if skill_id && skill_id == get_field(changeset, :requires_id) do
      add_error(changeset, :requires_id, "cannot be the skill itself")
    else
      changeset
    end
  end
end
