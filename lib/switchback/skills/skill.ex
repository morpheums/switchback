defmodule Switchback.Skills.Skill do
  @moduledoc "A skill in the graph: from the kit, added by us, or custom to one learner."

  use Ecto.Schema
  import Ecto.Changeset

  @kinds [:language, :framework, :tool, :practice, :platform]

  schema "skills" do
    field :name, :string
    field :slug, :string
    field :kit_id, :integer
    field :kind, Ecto.Enum, values: @kinds
    field :base_hours, :float
    field :added_by_us, :boolean, default: false
    field :category, :string
    field :learner_id, :integer

    belongs_to :parent, __MODULE__

    timestamps(type: :utc_datetime)
  end

  @doc "Skill kinds, in display order."
  def kinds, do: @kinds

  @doc false
  def changeset(skill, attrs) do
    skill
    |> cast(attrs, [
      :name,
      :slug,
      :kit_id,
      :parent_id,
      :kind,
      :base_hours,
      :added_by_us,
      :category,
      :learner_id
    ])
    |> validate_required([:name, :slug, :kind, :base_hours])
    |> update_change(:slug, &String.downcase/1)
    |> validate_length(:name, max: 120)
    |> validate_length(:category, max: 80)
    |> validate_format(:slug, ~r/\A[a-z0-9]+(-[a-z0-9]+)*\z/,
      message: "must be lowercase letters, digits and dashes"
    )
    |> validate_number(:base_hours, greater_than: 0, less_than_or_equal_to: 500)
    |> validate_number(:kit_id, greater_than: 0)
    |> unique_constraint(:slug)
    |> unique_constraint(:kit_id)
  end
end
