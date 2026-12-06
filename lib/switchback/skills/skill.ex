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
    field :icon, :string
    field :learner_id, :integer

    belongs_to :parent, __MODULE__

    timestamps(type: :utc_datetime)
  end

  @type t :: %__MODULE__{}

  @doc "Skill kinds, in display order."
  def kinds, do: @kinds

  @doc "Changeset for user-supplied fields only; ownership and kit fields are never cast."
  def changeset(skill, attrs) do
    skill
    |> cast(attrs, [:name, :slug, :kind, :base_hours, :category])
    |> validate_changes()
  end

  defp validate_changes(changeset) do
    changeset
    |> validate_required([:name, :slug, :kind, :base_hours])
    |> update_change(:slug, &String.downcase/1)
    |> validate_length(:name, max: 120)
    |> validate_length(:category, max: 80)
    |> validate_format(:slug, ~r/\A[a-z0-9]+(-[a-z0-9]+)*\z/,
      message: "must be lowercase letters, digits and dashes"
    )
    |> validate_number(:base_hours, greater_than: 0, less_than_or_equal_to: 500)
    |> unique_constraint(:slug)
    |> unique_constraint(:kit_id)
    |> unique_constraint(:name)
  end

  @doc "Changeset for a learner's own skill: the slug is set by the caller, never cast."
  def custom_changeset(skill, attrs, slug) do
    skill
    |> cast(attrs, [:name, :kind, :base_hours, :category])
    |> put_change(:slug, slug)
    |> validate_changes()
  end

  @doc "Changeset for the seed: also sets kit_id, added_by_us, parent_id and icon from trusted attrs."
  def seed_changeset(skill, attrs) do
    cs = changeset(skill, attrs)

    attrs
    |> Map.take([:kit_id, :added_by_us, :parent_id, :icon])
    |> Enum.reduce(cs, fn {field, value}, acc -> put_change(acc, field, value) end)
    |> validate_number(:kit_id, greater_than: 0)
  end
end
