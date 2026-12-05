defmodule Switchback.Skills.Transfer do
  @moduledoc "Knowing `from` lets a learner skip `percent` of the effort for `to`."

  use Ecto.Schema
  import Ecto.Changeset

  schema "transfers" do
    field :percent, :integer
    field :note, :string

    belongs_to :from, Switchback.Skills.Skill
    belongs_to :to, Switchback.Skills.Skill
  end

  @doc false
  def changeset(transfer, attrs) do
    transfer
    |> cast(attrs, [:from_id, :to_id, :percent, :note])
    |> validate_required([:from_id, :to_id, :percent])
    |> validate_number(:percent, greater_than_or_equal_to: 1, less_than_or_equal_to: 90)
    |> validate_length(:note, max: 200)
    |> validate_not_self()
    |> unique_constraint([:from_id, :to_id])
  end

  defp validate_not_self(changeset) do
    from_id = get_field(changeset, :from_id)

    if from_id && from_id == get_field(changeset, :to_id) do
      add_error(changeset, :to_id, "cannot be the skill itself")
    else
      changeset
    end
  end
end
